#!/usr/bin/env python3
"""
Acquire real focal mechanisms (Global CMT NDK and/or USGS ComCat moment-tensor API)
and parse real historical polity polygons for Iran & Western Asia from
Cliopatria v1.1 (Apache-2.0, UC Merced GIS Center / Seshat).
"""

from __future__ import annotations

import csv
import gzip
import json
import math
import os
import urllib.request
from pathlib import Path

DATA_ROOT = Path(os.environ.get("GMT_FARSI_DATA_DIR") or os.environ.get("GMT_FARSI_DATA") or str(Path.home() / "GMT-Farsi-Data"))
PROC = DATA_ROOT / "processed"
REPO = Path(__file__).resolve().parents[1]


def fetch_focal_mechanisms() -> dict:
    """
    Download Global CMT monthly/archive NDK if reachable, AND query USGS ComCat
    moment-tensor GeoJSON for M >= 5.2 in Iran & Western Asia (1976-2026) so we have
    verified real strike/dip/rake & moment tensors (GCMT / USGS Mww/Mwc solutions).
    """
    out_dir = PROC / "earthquakes"
    out_dir.mkdir(parents=True, exist_ok=True)

    # 1) Try Global CMT jan76_2017.ndk / jan76_2020.ndk (http and https)
    ndk_dest = DATA_ROOT / "earthquakes" / "gcmt_full.ndk"
    gcmt_urls = [
        "https://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/jan76_2020.ndk",
        "http://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/jan76_2020.ndk",
        "https://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/jan76_2017.ndk",
        "http://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/jan76_2017.ndk",
    ]
    ndk_source = None
    if ndk_dest.exists() and ndk_dest.stat().st_size > 1_000_000:
        ndk_source = "cached"
    else:
        for url in gcmt_urls:
            try:
                req = urllib.request.Request(url, headers={"User-Agent": "GMT-Farsi/1.0"})
                with urllib.request.urlopen(req, timeout=45) as resp:
                    data = resp.read()
                if len(data) > 1_000_000:
                    ndk_dest.write_bytes(data)
                    ndk_source = url
                    print(f"Downloaded Global CMT archive: {url} ({len(data):,} bytes)")
                    break
            except Exception as e:
                print(f"  GCMT try {url}: {e}")

    # Parse all available NDK files (full + qcmt)
    ndk_files = [p for p in [ndk_dest, DATA_ROOT / "earthquakes" / "gcmt_qcmt.ndk"] if p.exists() and p.stat().st_size > 500]
    meca_rows = []
    seen_ids = set()

    for npth in ndk_files:
        lines = npth.read_text(encoding="utf-8", errors="ignore").splitlines()
        for i in range(0, len(lines) - 4, 5):
            l1, l2, l3, l4, l5 = lines[i : i + 5]
            try:
                ev_id = l2.split()[0]
                if ev_id in seen_ids:
                    continue
                # Line 3: CENTROID: dt err lat err lon err dep err ...
                p3 = l3.split()
                lat = float(p3[3])
                lon = float(p3[5])
                dep = float(p3[7])
                if not (42.0 <= lon <= 66.0 and 23.0 <= lat <= 42.0):
                    continue
                # Line 4: exp mrr err mtt err mpp err mrt err mrp err mtp err
                p4 = l4.split()
                exp = int(p4[0])
                mrr, mtt, mpp, mrt, mrp, mtp = (
                    float(p4[1]), float(p4[3]), float(p4[5]),
                    float(p4[7]), float(p4[9]), float(p4[11]),
                )
                # Line 5: ... scalar_moment strike1 dip1 rake1 strike2 dip2 rake2
                p5 = l5.split()
                s1, d1, r1 = float(p5[-6]), float(p5[-5]), float(p5[-4])
                m0_mantissa = float(p5[-7])
                m0 = m0_mantissa * (10.0 ** exp)
                mw = (2.0 / 3.0) * (math.log10(max(m0, 1e15)) - 16.1)
                date_str = l1[5:15].strip()
                seen_ids.add(ev_id)
                meca_rows.append({
                    "event_id": ev_id,
                    "date": date_str,
                    "lon": lon,
                    "lat": lat,
                    "depth_km": dep,
                    "mw": round(mw, 2),
                    "strike1": s1,
                    "dip1": d1,
                    "rake1": r1,
                    "mrr": mrr, "mtt": mtt, "mpp": mpp,
                    "mrt": mrt, "mrp": mrp, "mtp": mtp,
                    "exp": exp,
                    "source": "Global CMT",
                })
            except Exception:
                continue

    # 2) Also query USGS ComCat moment-tensor events (M >= 5.3) if Global CMT full archive was unreachable
    if len(meca_rows) < 50:
        print("Global CMT full archive unavailable; querying USGS ComCat moment-tensor API (M >= 5.3)...")
        usgs_mt_url = (
            "https://earthquake.usgs.gov/fdsnws/event/1/query?format=geojson"
            "&starttime=1990-01-01&endtime=2026-12-31"
            "&minlatitude=23&maxlatitude=42&minlongitude=42&maxlongitude=66"
            "&minmagnitude=5.3&producttype=moment-tensor"
        )
        req = urllib.request.Request(usgs_mt_url, headers={"User-Agent": "GMT-Farsi/1.0"})
        gj = json.loads(urllib.request.urlopen(req, timeout=60).read().decode("utf-8"))
        feats = gj.get("features", [])
        print(f"USGS ComCat returned {len(feats)} events with moment-tensor products (fetching top 120 largest by mag)...")
        feats.sort(key=lambda f: f["properties"].get("mag") or 0.0, reverse=True)
        for feat in feats[:120]:
            detail_url = feat["properties"].get("detail")
            ev_id = feat["id"]
            if not detail_url or ev_id in seen_ids:
                continue
            try:
                d = json.loads(urllib.request.urlopen(urllib.request.Request(detail_url, headers={"User-Agent": "GMT-Farsi/1.0"}), timeout=15).read().decode("utf-8"))
                mts = d["properties"].get("products", {}).get("moment-tensor", [])
                if not mts:
                    continue
                mp = mts[0].get("properties", {})
                s1 = float(mp["nodal-plane-1-strike"])
                d1 = float(mp["nodal-plane-1-dip"])
                r1 = float(mp["nodal-plane-1-rake"])
                lon, lat, dep = feat["geometry"]["coordinates"][:3]
                if "derived-depth" in mp:
                    try:
                        dep = float(mp["derived-depth"]) / 1000.0 if float(mp["derived-depth"]) > 500 else float(mp["derived-depth"])
                    except Exception:
                        pass
                mw = float(mp.get("derived-magnitude") or feat["properties"]["mag"])
                seen_ids.add(ev_id)
                meca_rows.append({
                    "event_id": ev_id,
                    "date": str(feat["properties"].get("time")),
                    "lon": lon,
                    "lat": lat,
                    "depth_km": round(dep, 1),
                    "mw": round(mw, 2),
                    "strike1": s1,
                    "dip1": d1,
                    "rake1": r1,
                    "mrr": "", "mtt": "", "mpp": "", "mrt": "", "mrp": "", "mtp": "", "exp": "",
                    "source": f"USGS ComCat ({mp.get('derived-magnitude-type', 'Mww')})",
                })
            except Exception:
                continue

    # Write GMT meca -Sa format: lon lat depth strike dip rake mag newX newY title
    meca_rows.sort(key=lambda r: r["mw"])
    csv_out = out_dir / "iran_focal_mechanisms.csv"
    if meca_rows:
        with csv_out.open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(meca_rows[0].keys()))
            w.writeheader()
            w.writerows(meca_rows)

    gmt_meca_all = out_dir / "iran_meca_aki_m55.txt"
    gmt_meca_sarpol = out_dir / "sarpol_meca_aki.txt"
    n_m55 = 0
    n_sarpol = 0
    with gmt_meca_all.open("w", encoding="utf-8") as fa, gmt_meca_sarpol.open("w", encoding="utf-8") as fs:
        fa.write("# lon lat depth strike dip rake mag 0 0 event_id\n")
        fs.write("# lon lat depth strike dip rake mag 0 0 event_id\n")
        for r in meca_rows:
            line = f"{r['lon']:.4f} {r['lat']:.4f} {r['depth_km']:.1f} {r['strike1']:.1f} {r['dip1']:.1f} {r['rake1']:.1f} {r['mw']:.2f} 0 0 {r['event_id']}\n"
            if r["mw"] >= 5.5:
                fa.write(line)
                n_m55 += 1
            if 44.5 <= r["lon"] <= 47.2 and 33.2 <= r["lat"] <= 36.0:
                fs.write(line)
                n_sarpol += 1

    print(f"Focal mechanisms saved: total={len(meca_rows)}, Mw>=5.5={n_m55}, Sarpol-box={n_sarpol}, gcmt_archive={ndk_source}")
    return {"total": len(meca_rows), "mw_ge_55": n_m55, "sarpol_box": n_sarpol, "gcmt_archive": ndk_source}


def parse_cliopatria() -> dict:
    gz_path = DATA_ROOT / "historical" / "Aligned_Cliopatria_v1.1_WGS84.geojson.gz"
    out_dir = PROC / "historical"
    out_dir.mkdir(parents=True, exist_ok=True)

    with gzip.open(gz_path, "rt", encoding="utf-8") as f:
        gj = json.load(f)

    feats = gj.get("features", [])
    print(f"Cliopatria v1.1 loaded: {len(feats)} total features. Sample props:", feats[0]["properties"] if feats else {})

    # Discover all polities matching major Iranian & neighboring historical periods
    keywords = [
        "achaemenid", "median", "medes", "parthian", "arsacid", "sasanian", "sassanian", "sassanid",
        "seleucid", "safavid", "qajar", "afsharid", "zand", "samanid", "buyid", "saffarid",
        "tahirid", "ghaznavid", "seljuk", "seljuq", "khwarazm", "ilkhan", "timurid", "elam",
        "iran", "persia", "pahlavi", "roman", "byzantine", "ottoman", "abbasid", "umayyad"
    ]
    matched = []
    for feat in feats:
        props = feat.get("properties") or {}
        name = str(props.get("Name") or props.get("name") or "")
        low = name.lower()
        if any(k in low for k in keywords):
            matched.append((name, props.get("FromYear"), props.get("ToYear"), props.get("Type"), feat))

    unique_polities = sorted(set((m[0], m[1], m[2]) for m in matched), key=lambda x: (x[1] if x[1] is not None else 9999, x[0]))
    print(f"Matched {len(matched)} Iranian/neighboring Cliopatria slices ({len(unique_polities)} unique polity-year entries). Sample:")
    for u in unique_polities[:35]:
        print("  ", u)

    # Export key documented time slices for GMT plotting:
    # 500 BCE (Achaemenid), 100 BCE (Parthian), 550 CE (Sasanian), 1620 CE (Safavid)
    target_slices = {
        "achaemenid_500bce": (-500, ["achaemenid"]),
        "parthian_100bce": (-100, ["parthian", "arsacid"]),
        "sasanian_550ce": (550, ["sasanian", "sassanian", "sassanid"]),
        "safavid_1620ce": (1620, ["safavid"]),
    }

    def write_geom_gmt(geom: dict, fh, header: str) -> int:
        n = 0
        gtype = geom.get("type")
        polys = [geom["coordinates"]] if gtype == "Polygon" else (geom["coordinates"] if gtype == "MultiPolygon" else [])
        for poly in polys:
            if not poly:
                continue
            outer = poly[0]
            if len(outer) < 3:
                continue
            fh.write(header + "\n")
            for pt in outer:
                fh.write(f"{pt[0]:.4f} {pt[1]:.4f}\n")
            n += 1
        return n

    slice_stats = {}
    schema_rows = []
    for key, (yr, kws) in target_slices.items():
        gmt_p = out_dir / f"{key}.gmt"
        cnt = 0
        with gmt_p.open("w", encoding="utf-8") as fh:
            for name, fy, ty, ptype, feat in matched:
                if fy is None or ty is None:
                    continue
                if fy <= yr <= ty and any(k in name.lower() for k in kws):
                    npoly = write_geom_gmt(feat["geometry"], fh, f"> -L\"{name} ({fy} to {ty})\"")
                    cnt += npoly
                    schema_rows.append({
                        "polity_id": f"CLIOPATRIA_{key}",
                        "polity_name_en": name,
                        "start_year": fy,
                        "end_year": ty,
                        "slice_year": yr,
                        "geometry_type": feat["geometry"].get("type"),
                        "political_control_type": ptype or "documented_polity_extent",
                        "source": "Cliopatria v1.1 (UC Merced GIS Center / Seshat Global History Databank)",
                        "citation": "Bennett et al., Cliopatria v1.1 WGS84 (Zenodo 10.5281/zenodo.13907346)",
                        "reconstruction_method": "Historical GIS polygon digitization from academic historical atlases",
                        "confidence": "approximate_frontier_zone",
                        "license": "Apache-2.0",
                    })
        slice_stats[key] = cnt

    csv_out = REPO / "historical_atlas" / "iran_cliopatria_slices.csv"
    csv_out.parent.mkdir(parents=True, exist_ok=True)
    if schema_rows:
        with csv_out.open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(schema_rows[0].keys()))
            w.writeheader()
            w.writerows(schema_rows)

    print("Cliopatria exported slices (polygon counts):", slice_stats)
    return {"total_features": len(feats), "matched_slices": len(matched), "exported_slices": slice_stats}


def main() -> int:
    res = {
        "focal_mechanisms": fetch_focal_mechanisms(),
        "cliopatria": parse_cliopatria(),
    }
    (PROC / "extras_summary.json").write_text(json.dumps(res, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
