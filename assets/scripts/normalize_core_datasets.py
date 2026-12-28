#!/usr/bin/env python3
"""
Normalize verified real datasets (GEM Global Active Faults, USGS Earthquakes,
UNR MIDAS Eurasia-fixed GNSS) into GMT-ready and schema-validated products
under $GMT_FARSI_DATA_DIR/processed/ and lightweight summaries in GMT-Farsi/.

Strict scientific integrity rules:
- Never fabricate missing fault kinematics, slip rates, dip directions, or GNSS covariances.
- Preserve original source tags, magnitude types, and uncertainty columns.
- Check line direction vs dip_direction before emitting GMT -Sf thrust/normal front files.
"""

from __future__ import annotations

import csv
import json
import math
import os
import re
from pathlib import Path
from typing import Optional

import numpy as np
import pandas as pd

DATA_ROOT = Path(os.environ.get("GMT_FARSI_DATA_DIR") or os.environ.get("GMT_FARSI_DATA") or str(Path.home() / "GMT-Farsi-Data"))
PROC = DATA_ROOT / "processed"
REPO = Path(__file__).resolve().parents[1]

# Known authoritative Persian names for major Iranian fault systems (only exact known mappings)
KNOWN_FAULT_FA = {
    "north tabriz": "گسل شمال تبریز",
    "tabriz": "گسل تبریز",
    "north tehran": "گسل شمال تهران",
    "mosha": "گسل مشا",
    "main recent": "گسل جوان اصلی زاگرس",
    "doruneh": "گسل درونه",
    "dasht-e bayaz": "گسل دشت بیاض",
    "dasht-e-bayaz": "گسل دشت بیاض",
    "abiz": "گسل آبیز",
    "nayband": "گسل نایبند",
    "gowk": "گسل گُوک",
    "bam": "گسل بم",
    "kazerun": "گسل کازرون",
    "minab": "گسل میناب–زندان",
    "zendan": "گسل زندان–میناب",
    "makran": "پهنه فرورانش مکران",
    "main zagros": "راندگی اصلی زاگرس",
    "mountain front": "گسل جبهه کوهستان زاگرس",
    "kopeh dagh": "گسل کپه‌داغ",
    "kopet dagh": "گسل کپه‌داغ",
    "nehbandan": "گسل نهبندان",
    "sabzevaran": "گسل سبزواران",
    "jiroft": "گسل جیرفت",
    "dehshir": "گسل دهشیر",
    "anar": "گسل انار",
    "shahin": "گسل شاهین‌دژ",
    "qom": "گسل قم",
    "khazar": "گسل خزر",
    "alborz": "گسل البرز",
    "lahijan": "گسل لاهیجان",
    "astara": "گسل آستارا",
    "ashgabat": "گسل عشق‌آباد",
    "chaman": "گسل چمن",
}

DIP_DIR_AZ = {
    "N": 0.0, "NNE": 22.5, "NE": 45.0, "ENE": 67.5,
    "E": 90.0, "ESE": 112.5, "SE": 135.0, "SSE": 157.5,
    "S": 180.0, "SSW": 202.5, "SW": 225.0, "WSW": 247.5,
    "W": 270.0, "WNW": 292.5, "NW": 315.0, "NNW": 337.5,
}


def parse_gem_tuple(val: Optional[str]) -> tuple[Optional[float], Optional[float], Optional[float]]:
    """Parse GEM string tuples like '(1.5,0.5,2.5)' -> (best, min, max)."""
    if not val or not isinstance(val, str):
        return (None, None, None)
    nums = re.findall(r"[-+]?\d*\.?\d+(?:[eE][-+]?\d+)?", val)
    if not nums:
        return (None, None, None)
    f = [float(x) for x in nums]
    if len(f) == 1:
        return (f[0], None, None)
    if len(f) == 2:
        return (0.5 * (f[0] + f[1]), min(f), max(f))
    return (f[0], f[1], f[2])


def match_persian_fault_name(name_en: str) -> str:
    low = (name_en or "").strip().lower()
    for k, v in KNOWN_FAULT_FA.items():
        if k in low:
            return v
    return ""


def orient_line_for_left_hanging_wall(coords: list[list[float]], dip_dir: Optional[str]) -> tuple[list[list[float]], bool]:
    """
    In GMT `plot -Sf+l+t`, triangles (thrust teeth) are placed on the LEFT side
    of the line as traversed from first vertex to last vertex.
    Given a documented dip_direction (where the hanging wall lies for a thrust/reverse fault),
    return (oriented_coords, verified_bool). If dip_direction is unknown, return original coords
    with verified=False so we NEVER fake hanging-wall orientation!
    """
    if not dip_dir or dip_dir.strip().upper() not in DIP_DIR_AZ or len(coords) < 2:
        return coords, False
    dip_az = math.radians(DIP_DIR_AZ[dip_dir.strip().upper()])
    dip_vx, dip_vy = math.sin(dip_az), math.cos(dip_az)

    # Tangent vector from start to end (cosine-corrected for latitude)
    x0, y0 = coords[0][0], coords[0][1]
    x1, y1 = coords[-1][0], coords[-1][1]
    cos_lat = math.cos(math.radians(0.5 * (y0 + y1)))
    tx = (x1 - x0) * cos_lat
    ty = y1 - y0
    # Left normal of (tx, ty) in (East, North) plane is (-ty, tx)
    lx, ly = -ty, tx
    dot = lx * dip_vx + ly * dip_vy
    if dot < 0:
        return list(reversed(coords)), True
    return coords, True


def normalize_gem_faults() -> dict:
    src = DATA_ROOT / "gem_faults" / "gem_active_faults.geojson"
    out_dir = PROC / "faults"
    out_dir.mkdir(parents=True, exist_ok=True)
    gj = json.loads(src.read_text(encoding="utf-8"))

    # Regional bounding box covering Iran & immediate Western Asia neighbors
    MIN_LON, MAX_LON, MIN_LAT, MAX_LAT = 38.0, 68.0, 22.0, 43.0

    rows = []
    buckets = {
        "reverse_thrust_oriented": [],
        "reverse_thrust_unoriented": [],
        "dextral": [],
        "sinistral": [],
        "normal": [],
        "oblique": [],
        "unclassified": [],
    }
    zagros_buckets = {k: [] for k in buckets}

    for idx, feat in enumerate(gj.get("features", [])):
        geom = feat.get("geometry") or {}
        gtype = geom.get("type")
        if gtype == "LineString":
            lines = [geom["coordinates"]]
        elif gtype == "MultiLineString":
            lines = geom["coordinates"]
        else:
            continue

        # Bounding-box filter
        all_pts = [pt for ln in lines for pt in ln]
        if not all_pts:
            continue
        lons = [p[0] for p in all_pts]
        lats = [p[1] for p in all_pts]
        if max(lons) < MIN_LON or min(lons) > MAX_LON or max(lats) < MIN_LAT or min(lats) > MAX_LAT:
            continue

        props = feat.get("properties") or {}
        name_en = (props.get("name") or "").strip()
        name_fa = match_persian_fault_name(name_en)
        slip_type = (props.get("slip_type") or "").strip()
        dip_dir = (props.get("dip_dir") or props.get("average_dip_direction") or "").strip()
        dip_best, _, _ = parse_gem_tuple(props.get("average_dip"))
        rake_best, _, _ = parse_gem_tuple(props.get("average_rake"))
        sr_best, sr_min, sr_max = parse_gem_tuple(props.get("net_slip_rate"))
        sr_unc = round(0.5 * (sr_max - sr_min), 3) if (sr_min is not None and sr_max is not None) else None

        low_st = slip_type.lower()
        if "reverse" in low_st or "thrust" in low_st or "subduction" in low_st:
            kin_class = "reverse_thrust"
        elif "dextral" in low_st:
            kin_class = "dextral"
        elif "sinistral" in low_st:
            kin_class = "sinistral"
        elif "normal" in low_st:
            kin_class = "normal"
        elif "strike-slip" in low_st or "oblique" in low_st:
            kin_class = "oblique"
        else:
            kin_class = "unclassified"

        in_zagros = not (max(lons) < 44.0 or min(lons) > 57.5 or max(lats) < 26.0 or min(lats) > 36.5)

        for seg_i, ln in enumerate(lines):
            if len(ln) < 2:
                continue
            hw_verified = False
            oriented_ln = ln
            if kin_class == "reverse_thrust":
                oriented_ln, hw_verified = orient_line_for_left_hanging_wall(ln, dip_dir)
                bkey = "reverse_thrust_oriented" if hw_verified else "reverse_thrust_unoriented"
            else:
                bkey = kin_class

            header = f"> -L\"{name_en or 'Unnamed'} | {slip_type or 'Unknown'} | dip_dir={dip_dir or 'Unknown'}\""
            buckets[bkey].append((header, oriented_ln))
            if in_zagros:
                zagros_buckets[bkey].append((header, oriented_ln))

        rows.append({
            "fault_id": props.get("catalog_id") or f"GEM_{idx}",
            "fault_name_fa": name_fa,
            "fault_name_en": name_en,
            "kinematics": slip_type or "",
            "slip_sense": kin_class,
            "dip": "" if dip_best is None else f"{dip_best:.1f}",
            "dip_direction": dip_dir,
            "rake": "" if rake_best is None else f"{rake_best:.1f}",
            "hanging_wall_side": dip_dir if (kin_class == "reverse_thrust" and dip_dir) else "",
            "slip_rate_mm_yr": "" if sr_best is None else f"{sr_best:.3f}",
            "slip_rate_uncertainty": "" if sr_unc is None else f"{sr_unc:.3f}",
            "activity": props.get("activity_confidence") or "",
            "source": props.get("catalog_name") or "GEM Global Active Faults",
            "source_year": "2020",
            "mapping_scale": props.get("scale") or "",
            "confidence": props.get("exposure_quality") or "",
            "license": "CC-BY-SA-4.0",
        })

    # Write GMT multisegment files
    for bkey, segs in buckets.items():
        p = out_dir / f"iran_gem_{bkey}.gmt"
        with p.open("w", encoding="utf-8") as f:
            for hdr, pts in segs:
                f.write(hdr + "\n")
                for pt in pts:
                    f.write(f"{pt[0]:.5f} {pt[1]:.5f}\n")

    for bkey, segs in zagros_buckets.items():
        p = out_dir / f"zagros_gem_{bkey}.gmt"
        with p.open("w", encoding="utf-8") as f:
            for hdr, pts in segs:
                f.write(hdr + "\n")
                for pt in pts:
                    f.write(f"{pt[0]:.5f} {pt[1]:.5f}\n")

    # Write normalized fault CSV into repo fault_atlas/
    csv_out = REPO / "fault_atlas" / "iran_active_faults_gem_normalized.csv"
    csv_out.parent.mkdir(parents=True, exist_ok=True)
    if rows:
        with csv_out.open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
            w.writeheader()
            w.writerows(rows)

    summary = {
        "total_fault_records_iran_west_asia": len(rows),
        "segments_by_class": {k: len(v) for k, v in buckets.items()},
        "zagros_segments_by_class": {k: len(v) for k, v in zagros_buckets.items()},
    }
    print("GEM Faults normalized:", json.dumps(summary, indent=2))
    return summary


def normalize_unr_gnss() -> dict:
    llh_path = DATA_ROOT / "gnss" / "unr_llh.out"
    midas_path = DATA_ROOT / "gnss" / "unr_midas_EU.txt"
    out_dir = PROC / "gnss"
    out_dir.mkdir(parents=True, exist_ok=True)

    # Parse llh.out: STA LAT LON HGT
    coords = {}
    for line in llh_path.read_text(encoding="utf-8", errors="ignore").splitlines():
        parts = line.split()
        if len(parts) < 4:
            continue
        sta = parts[0].strip()
        try:
            lat, lon, hgt = float(parts[1]), float(parts[2]), float(parts[3])
            if lon < -180.0:
                lon += 360.0
            elif lon > 180.0:
                lon -= 360.0
            coords[sta] = (lon, lat, hgt)
        except ValueError:
            continue

    # Parse midas.EU.txt (UNR standard 26-column MIDAS format)
    # Cols: 0=sta, 1=label, 2=t_start, 3=t_end, 4=span_yr, 5=n_ep, 6=n_good, 7=n_pairs,
    #       8=Ve(m/yr), 9=Vn(m/yr), 10=Vu(m/yr), 11=Se(m/yr), 12=Sn(m/yr), 13=Su(m/yr)
    MIN_LON, MAX_LON, MIN_LAT, MAX_LAT = 36.0, 68.0, 22.0, 45.0
    rows = []
    for line in midas_path.read_text(encoding="utf-8", errors="ignore").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        p = line.split()
        if len(p) < 14:
            continue
        sta = p[0].strip()
        if sta not in coords:
            continue
        lon, lat, elev = coords[sta]
        if not (MIN_LON <= lon <= MAX_LON and MIN_LAT <= lat <= MAX_LAT):
            continue
        try:
            t_start, t_end, span = float(p[2]), float(p[3]), float(p[4])
            ve, vn, vu = float(p[8]) * 1000.0, float(p[9]) * 1000.0, float(p[10]) * 1000.0
            se, sn, su = float(p[11]) * 1000.0, float(p[12]) * 1000.0, float(p[13]) * 1000.0
        except ValueError:
            continue

        # Quality filter: >= 2.5 yr span, realistic uncertainty, no crazy outliers (> 80 mm/yr horizontal)
        if span < 2.5 or se <= 0 or sn <= 0 or se > 3.0 or sn > 3.0:
            continue
        if math.hypot(ve, vn) > 80.0:
            continue

        rows.append({
            "station_id": sta,
            "longitude": round(lon, 5),
            "latitude": round(lat, 5),
            "elevation": round(elev, 2),
            "east_velocity_mm_yr": round(ve, 3),
            "north_velocity_mm_yr": round(vn, 3),
            "up_velocity_mm_yr": round(vu, 3),
            "sigma_east": round(se, 3),
            "sigma_north": round(sn, 3),
            "sigma_up": round(su, 3),
            "correlation_en": "",  # UNR MIDAS publishes diagonal sigmas only; do NOT invent correlation
            "correlation_eu": "",
            "correlation_nu": "",
            "reference_frame": "IGS14-EU (Eurasia-fixed, UNR MIDAS)",
            "observation_start": f"{t_start:.3f}",
            "observation_end": f"{t_end:.3f}",
            "processing_method": "MIDAS robust median-of-pairs (Blewitt et al. 2016)",
            "campaign_or_continuous": "continuous",
            "publication": "Blewitt et al. (2016, JGR); Blewitt et al. (2018, Eos)",
            "DOI": "10.1002/2015JB012552",
            "license": "Open Access (Nevada Geodetic Laboratory, citation required)",
        })

    df = pd.DataFrame(rows).sort_values(["longitude", "latitude"]).reset_index(drop=True)
    csv_out = out_dir / "west_asia_unr_midas_eu.csv"
    df.to_csv(csv_out, index=False)

    # Also write GMT velo file (lon lat ve vn se sn corr sta; corr=0.0 explicitly noted as diagonal)
    velo_out = out_dir / "west_asia_unr_midas_eu.velo"
    with velo_out.open("w", encoding="utf-8") as f:
        f.write("# lon lat Ve(mm/yr) Vn(mm/yr) Se(mm/yr) Sn(mm/yr) corr_EN(0=unreported_diagonal) station\n")
        for _, r in df.iterrows():
            f.write(
                f"{r['longitude']:.5f} {r['latitude']:.5f} "
                f"{r['east_velocity_mm_yr']:.3f} {r['north_velocity_mm_yr']:.3f} "
                f"{r['sigma_east']:.3f} {r['sigma_north']:.3f} 0.000 {r['station_id']}\n"
            )

    in_iran_box = df[(df["longitude"] >= 43.5) & (df["longitude"] <= 64.0) & (df["latitude"] >= 24.5) & (df["latitude"] <= 40.5)]
    summary = {
        "total_west_asia_stations": int(len(df)),
        "iran_box_stations": int(len(in_iran_box)),
        "median_sigma_e_mm_yr": round(float(df["sigma_east"].median()), 3) if len(df) else None,
        "median_sigma_n_mm_yr": round(float(df["sigma_north"].median()), 3) if len(df) else None,
        "sample_iran_stations": list(in_iran_box["station_id"].head(15)),
    }
    print("UNR MIDAS GNSS normalized:", json.dumps(summary, indent=2))
    return summary


def normalize_usgs_earthquakes() -> dict:
    eq_path = DATA_ROOT / "earthquakes" / "usgs_iran_m4_1970_2026.csv"
    sp_path = DATA_ROOT / "earthquakes" / "usgs_sarpol_2017_sequence.csv"
    out_dir = PROC / "earthquakes"
    out_dir.mkdir(parents=True, exist_ok=True)

    df = pd.read_csv(eq_path)
    df = df.dropna(subset=["longitude", "latitude", "mag", "depth"]).drop_duplicates(subset=["id"])
    df = df.sort_values("time")

    # GMT plotting table: lon lat depth mag (size scaled cleanly in script)
    gmt_all = out_dir / "usgs_iran_m4_depth_mag.txt"
    with gmt_all.open("w", encoding="utf-8") as f:
        f.write("# lon lat depth_km mag magType time id\n")
        for _, r in df.iterrows():
            f.write(f"{r['longitude']:.4f} {r['latitude']:.4f} {r['depth']:.2f} {r['mag']:.2f} {r.get('magType','')} {r['time']} {r['id']}\n")

    # Sarpol-e Zahab 2017 sequence
    sp = pd.read_csv(sp_path).dropna(subset=["longitude", "latitude", "mag", "depth"]).drop_duplicates(subset=["id"])
    sp = sp.sort_values("time")
    sp_out = out_dir / "usgs_sarpol_2017_clean.txt"
    with sp_out.open("w", encoding="utf-8") as f:
        f.write("# lon lat depth_km mag magType time id\n")
        for _, r in sp.iterrows():
            f.write(f"{r['longitude']:.4f} {r['latitude']:.4f} {r['depth']:.2f} {r['mag']:.2f} {r.get('magType','')} {r['time']} {r['id']}\n")

    # Gutenberg-Richter MLE b-value (Aki 1965 / Utsu 1965) for M >= 4.5 (conservative completeness)
    mc = 4.5
    m_above = df.loc[df["mag"] >= mc, "mag"].to_numpy()
    b_val = float(math.log10(math.e) / (float(np.mean(m_above)) - (mc - 0.05))) if len(m_above) > 50 else None
    b_err = float(2.30 * (b_val ** 2) * np.std(m_above, ddof=1) / math.sqrt(len(m_above) * (len(m_above) - 1))) if b_val else None

    summary = {
        "total_iran_m4_events": int(len(df)),
        "m6_plus_events": int((df["mag"] >= 6.0).sum()),
        "max_magnitude": float(df["mag"].max()),
        "sarpol_2017_events": int(len(sp)),
        "sarpol_max_mag": float(sp["mag"].max()) if len(sp) else None,
        "gutenberg_richter_mc45_n": int(len(m_above)),
        "gutenberg_richter_b_value": round(b_val, 3) if b_val else None,
        "gutenberg_richter_b_sigma": round(b_err, 3) if b_err else None,
    }
    print("USGS Earthquakes normalized:", json.dumps(summary, indent=2))
    return summary


def main() -> int:
    PROC.mkdir(parents=True, exist_ok=True)
    report = {
        "gem_faults": normalize_gem_faults(),
        "unr_gnss": normalize_unr_gnss(),
        "usgs_earthquakes": normalize_usgs_earthquakes(),
    }
    (PROC / "normalization_summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
