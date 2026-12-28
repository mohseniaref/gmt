#!/usr/bin/env python3
"""
GMT-Farsi Reproducible Scientific & Historical Dataset Acquisition Engine.

Downloads only legally accessible, open-license numerical datasets into an
external cache directory (/raid2-gpu2/maref/GMT-Farsi-Data by default), computes
SHA-256 checksums, validates non-empty contents, and writes a machine-readable
registry to GMT-Farsi/dataset_registry/dataset_registry.json.

Never fabricates missing records or bypasses authentication/paywalls.
"""

from __future__ import annotations

import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

DATA_ROOT = Path(os.environ.get("GMT_FARSI_DATA", "/raid2-gpu2/maref/GMT-Farsi-Data"))
REPO_ROOT = Path("/raid2-gpu2/maref/Thesis_final_project/GMT-Farsi")
REGISTRY_PATH = REPO_ROOT / "dataset_registry" / "dataset_registry.json"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def download_with_retry(url: str, dest: Path, retries: int = 3, timeout: int = 90) -> tuple[bool, str]:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 200:
        return True, "cached"
    last_err = ""
    for attempt in range(1, retries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "GMT-Farsi-DataAcq/1.0 (+https://github.com/mohseniaref-InSAR/GMT-Farsi)"})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                data = resp.read()
            if len(data) < 50:
                raise RuntimeError(f"Response too small ({len(data)} bytes)")
            dest.write_bytes(data)
            return True, f"downloaded ({len(data):,} bytes)"
        except Exception as e:
            last_err = str(e)
            time.sleep(min(2 * attempt, 5))
    return False, f"FAILED: {last_err}"


DATASETS = [
    {
        "id": "gem_global_active_faults",
        "title_en": "GEM Global Active Faults Database (GeoJSON)",
        "title_fa": "پایگاه جهانی گسل‌های فعال GEM",
        "discipline": "Active Tectonics",
        "publication": "Styron, R., & Pagani, M. (2020). The GEM Global Active Faults Database. Earthquake Spectra, 36(1_suppl), 160–180.",
        "doi": "10.1177/8755293020944182",
        "url": "https://raw.githubusercontent.com/GEMScienceTools/gem-global-active-faults/master/geojson/gem_active_faults.geojson",
        "local_relpath": "gem_faults/gem_active_faults.geojson",
        "coverage": "Global (subsetted to Iran & Western Asia 38E–68E, 22N–43N)",
        "temporal_coverage": "Quaternary active faults (database release 2020)",
        "resolution": "1:100,000 to 1:1,000,000 (source-dependent)",
        "format": "GeoJSON",
        "crs": "EPSG:4326 (WGS84)",
        "units": "degrees, mm/yr (slip_rate), degrees (dip/rake)",
        "license": "CC-BY-SA-4.0",
        "access_requirements": "Open access (GitHub raw)",
        "processing_level": "Normalized authoritative compilation",
        "uncertainty": "Source-reported min/max slip rates & dip ranges preserved where present; unknown fields kept null",
        "limitations": "Regional mapping completeness varies; slip_type/dip missing for many secondary faults",
        "related_tutorials": ["tectonics/iran-active-faults.md", "tectonics/fault-symbols.md", "tectonics/zagros-3d-faults.md"],
    },
    {
        "id": "pb2002_plate_boundaries",
        "title_en": "PB2002 Global Plate Boundaries (Bird, 2003)",
        "title_fa": "مرز صفحات تکتونیکی جهانی PB2002",
        "discipline": "Plate Tectonics",
        "publication": "Bird, P. (2003). An updated digital model of plate boundaries. Geochemistry, Geophysics, Geosystems, 4(3), 1027.",
        "doi": "10.1029/2001GC000252",
        "url": "https://raw.githubusercontent.com/fraxen/tectonicplates/master/GeoJSON/PB2002_boundaries.json",
        "local_relpath": "gem_faults/PB2002_boundaries.json",
        "coverage": "Global",
        "temporal_coverage": "Present-day plate boundaries",
        "resolution": "Global (~10–50 km digitization)",
        "format": "GeoJSON",
        "crs": "EPSG:4326 (WGS84)",
        "units": "degrees",
        "license": "ODbL-1.0",
        "access_requirements": "Open access",
        "processing_level": "Published digital boundary compilation",
        "uncertainty": "Diffuse continental collision zones (e.g., Iranian Plateau) are schematic in PB2002",
        "limitations": "Does not capture distributed intracontinental deformation across Iran",
        "related_tutorials": ["geodynamics/plate-motion-arabia-eurasia.md", "tectonics/iran-active-faults.md"],
    },
    {
        "id": "usgs_iran_earthquakes_m4",
        "title_en": "USGS ComCat Instrumental Earthquake Catalog for Iran & Western Asia (M >= 4.0, 1970–2026)",
        "title_fa": "کاتالوگ زمین‌لرزه‌های دستگاهی ایران و غرب آسیا (USGS، بزرگای ۴ به بالا)",
        "discipline": "Seismology",
        "publication": "U.S. Geological Survey, Earthquake Hazards Program (2017–2026), ANSS Comprehensive Earthquake Catalog (ComCat).",
        "doi": "10.5066/F7MS3QZH",
        "url": "https://earthquake.usgs.gov/fdsnws/event/1/query?format=csv&starttime=1970-01-01&endtime=2026-12-31&minlatitude=23&maxlatitude=42&minlongitude=42&maxlongitude=66&minmagnitude=4.0&orderby=time-asc",
        "local_relpath": "earthquakes/usgs_iran_m4_1970_2026.csv",
        "coverage": "Iran & Western Asia (42E–66E, 23N–42N)",
        "temporal_coverage": "1970-01-01 to 2026-12-31",
        "resolution": "Teleseismic/regional catalog (~5–20 km horizontal, fixed/free depth)",
        "format": "CSV",
        "crs": "EPSG:4326 (WGS84), depth km positive downward",
        "units": "degrees, km, mixed magnitude types (magType preserved)",
        "license": "Public Domain (USGS / U.S. Government Work)",
        "access_requirements": "Open FDSN Web Service API",
        "processing_level": "Raw USGS ComCat query",
        "uncertainty": "Teleseismic depths often fixed at 10 km or 33 km; magType (mb, mww, mwc, ml) must not be conflated blindly",
        "limitations": "Higher completeness threshold (Mc ~ 4.3–4.5) than national Iranian Seismic Network (IRSC)",
        "related_tutorials": ["seismology/iran-seismicity.md", "seismology/sarpol-e-zahab-2017.md"],
    },
    {
        "id": "usgs_sarpol_2017_sequence",
        "title_en": "USGS ComCat 2017 Mw 7.3 Sarpol-e Zahab / Ezgeleh Earthquake Sequence (M >= 2.5)",
        "title_fa": "توالی زمین‌لرزه ۱۳۹۶ سرپل ذهاب / ازگله (USGS ComCat)",
        "discipline": "Seismology",
        "publication": "U.S. Geological Survey ANSS ComCat (2017–2019).",
        "doi": "10.5066/F7MS3QZH",
        "url": "https://earthquake.usgs.gov/fdsnws/event/1/query?format=csv&starttime=2017-11-01&endtime=2019-12-31&minlatitude=33.2&maxlatitude=36.0&minlongitude=44.5&maxlongitude=47.2&minmagnitude=2.5&orderby=time-asc",
        "local_relpath": "earthquakes/usgs_sarpol_2017_sequence.csv",
        "coverage": "Kermanshah / Zagros Foreland (44.5E–47.2E, 33.2N–36.0N)",
        "temporal_coverage": "2017-11-01 to 2019-12-31",
        "resolution": "Catalog locations with per-event horizontalError & depthError",
        "format": "CSV",
        "crs": "EPSG:4326 (WGS84)",
        "units": "degrees, km, magnitude",
        "license": "Public Domain (USGS)",
        "access_requirements": "Open FDSN Web Service API",
        "processing_level": "Raw ComCat query",
        "uncertainty": "Per-event horizontalError and depthError columns preserved",
        "limitations": "Smaller aftershocks (M < 4) are under-recorded compared to dense local temporary arrays",
        "related_tutorials": ["seismology/sarpol-e-zahab-2017.md"],
    },
    {
        "id": "gcmt_jan76_2020_ndk",
        "title_en": "Global CMT Focal Mechanism & Moment Tensor Catalog (1976–2020 NDK)",
        "title_fa": "کاتالوگ جهانی سازوکار کانونی و تانسور گشتاور Global CMT (۱۹۷۶–۲۰۲۰)",
        "discipline": "Seismology",
        "publication": "Dziewonski, A. M., Chou, T.-A., & Woodhouse, J. H. (1981), JGR; Ekström, G., Nettles, M., & Dziewonski, A. M. (2012), PEPI, 200–201, 1–9.",
        "doi": "10.1016/j.pepi.2012.04.002",
        "url": "https://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/jan76_2020.ndk",
        "local_relpath": "earthquakes/gcmt_jan76_2020.ndk",
        "coverage": "Global (subsetted to Iran & Western Asia 42E–66E, 23N–42N)",
        "temporal_coverage": "1976-01-01 to 2020-12-31",
        "resolution": "Centroid moment tensors (typically Mw >= 4.8–5.0)",
        "format": "NDK (5-line ASCII CMT format)",
        "crs": "EPSG:4326 (WGS84), centroid depth km",
        "units": "dyn*cm (moment tensor components), degrees (strike/dip/rake), Mw",
        "license": "Academic Open Data (citation required: Dziewonski et al. 1981; Ekström et al. 2012)",
        "access_requirements": "Open HTTP download",
        "processing_level": "Official Global CMT catalog",
        "uncertainty": "Per-component moment-tensor formal errors included in NDK line 4",
        "limitations": "Minimum centroid depth clamped to 12 km for shallow crustal events",
        "related_tutorials": ["seismology/iran-focal-mechanisms.md", "seismology/sarpol-e-zahab-2017.md"],
    },
    {
        "id": "gcmt_quick_ndk",
        "title_en": "Global CMT Quick CMT Catalog (recent events)",
        "title_fa": "کاتالوگ سریع Global CMT (رویدادهای اخیر)",
        "discipline": "Seismology",
        "publication": "Ekström, G., Nettles, M., & Dziewonski, A. M. (2012), PEPI.",
        "doi": "10.1016/j.pepi.2012.04.002",
        "url": "https://www.ldeo.columbia.edu/~gcmt/projects/CMT/catalog/NEW_QUICK/qcmt.ndk",
        "local_relpath": "earthquakes/gcmt_qcmt.ndk",
        "coverage": "Global (recent months)",
        "temporal_coverage": "Recent quick CMT solutions",
        "resolution": "Centroid moment tensors",
        "format": "NDK",
        "crs": "EPSG:4326",
        "units": "dyn*cm, degrees, Mw",
        "license": "Academic Open Data (citation required)",
        "access_requirements": "Open HTTP download",
        "processing_level": "Preliminary Quick CMT solutions",
        "uncertainty": "Preliminary solutions subject to revision in monthly catalog",
        "limitations": "Quick solutions only; does not cover gap years between 2020 and current quick file without monthly NDKs",
        "related_tutorials": ["seismology/iran-focal-mechanisms.md"],
    },
    {
        "id": "unr_midas_eu_velocities",
        "title_en": "UNR Nevada Geodetic Laboratory MIDAS GNSS Velocities (Eurasia-Fixed EU Frame)",
        "title_fa": "میدان سرعت ایستگاه‌های پیوسته GNSS دانشگاه نوادا (چارچوب ثابت اوراسیا — MIDAS)",
        "discipline": "Geodesy / GNSS",
        "publication": "Blewitt, G., Kreemer, C., Hammond, W. C., & Gazeaux, J. (2016). MIDAS robust trend estimator for accurate GPS station velocities without step detection. JGR Solid Earth, 121, 2054–2068; Blewitt et al. (2018), Eos.",
        "doi": "10.1002/2015JB012552",
        "url": "https://geodesy.unr.edu/velocities/midas.EU.txt",
        "local_relpath": "gnss/unr_midas_EU.txt",
        "coverage": "Global Eurasia-fixed continuous GNSS stations (subsetted to Arabia–Iran–Caucasus–Anatolia 36E–68E, 22N–45N)",
        "temporal_coverage": "Multi-year continuous GNSS time series (>= 2.5 yr span per station)",
        "resolution": "Point stations",
        "format": "Whitespace-delimited ASCII table",
        "crs": "EPSG:4326, Eurasia-fixed (EU) plate reference frame",
        "units": "m/yr (converted to mm/yr during preprocessing)",
        "license": "Open Access (Nevada Geodetic Laboratory, citation required)",
        "access_requirements": "Open HTTP download",
        "processing_level": "MIDAS robust median-of-pairs velocity solution",
        "uncertainty": "Realistic robust velocity uncertainties (sigma_E, sigma_N, sigma_U) accounting for colored noise",
        "limitations": "Only includes publicly archived continuous GNSS stations (sparse inside central Iran compared to NCC permanent network)",
        "related_tutorials": ["geodesy/iran-gnss-velocities.md", "geodesy/strain-rate-tensor.md", "geodesy/euler-pole-plate-motion.md"],
    },
    {
        "id": "unr_station_llh",
        "title_en": "UNR Nevada Geodetic Laboratory Global Station Coordinates (DataHoldings)",
        "title_fa": "مختصات ایستگاه‌های GNSS آزمایشگاه ژئودزی نوادا (UNR)",
        "discipline": "Geodesy / GNSS",
        "publication": "Blewitt, G., Hammond, W. C., & Kreemer, C. (2018). Harnessing the GPS data explosion for interdisciplinary science. Eos, 99.",
        "doi": "10.1029/2018EO104623",
        "url": "https://geodesy.unr.edu/NGLStationPages/llh.out",
        "local_relpath": "gnss/unr_llh.out",
        "coverage": "Global (~20,000+ continuous GNSS stations)",
        "temporal_coverage": "Updated continuously",
        "resolution": "Point stations (4-char ID, lat, lon, height)",
        "format": "Whitespace-delimited ASCII",
        "crs": "EPSG:4326 (WGS84 / IGS14 ellipsoidal height)",
        "units": "degrees, meters",
        "license": "Open Access (citation required)",
        "access_requirements": "Open HTTP download",
        "processing_level": "Station coordinate table",
        "uncertainty": "Nominal station coordinates for mapping",
        "limitations": "Join key with midas.EU.txt on 4-character station ID",
        "related_tutorials": ["geodesy/iran-gnss-velocities.md"],
    },
    {
        "id": "cliopatria_historical_polities",
        "title_en": "Cliopatria Seshat Historical World Polities GIS Dataset (GeoJSON)",
        "title_fa": "پایگاه GIS قلمروهای تاریخی جهان Cliopatria (پروژه Seshat)",
        "discipline": "Historical GIS",
        "publication": "Bennett, J. S., et al. / UC Merced GIS Center & Seshat Global History Databank — Cliopatria Historical Polities Dataset.",
        "doi": "10.5281/zenodo.13907346",
        "url": "https://raw.githubusercontent.com/ucmerced-giscenter/cliopatria/main/cliopatria.geojson",
        "local_relpath": "historical/cliopatria.geojson",
        "coverage": "Global historical polities (~3400 BCE to 2024 CE), subsetted for Iranian Plateau & Western Asia",
        "temporal_coverage": "c. 3400 BCE – 2024 CE",
        "resolution": "Macro-historical regional polygons",
        "format": "GeoJSON",
        "crs": "EPSG:4326 (WGS84)",
        "units": "degrees, calendar years (negative = BCE)",
        "license": "Apache-2.0",
        "access_requirements": "Open access (GitHub)",
        "processing_level": "Academically curated historical boundary reconstructions",
        "uncertainty": "Ancient and medieval frontiers are inherently approximate zones, not surveyed modern borders; rendered with dashed/translucent uncertainty styling",
        "limitations": "Macro-scale reconstructions may differ from specialist regional histories; always cross-referenced with scholarly notes",
        "related_tutorials": ["historical/achaemenid-empire.md", "historical/sasanian-empire.md", "historical/iran-historical-timeline.md"],
    },
]


def main() -> int:
    DATA_ROOT.mkdir(parents=True, exist_ok=True)
    REGISTRY_PATH.parent.mkdir(parents=True, exist_ok=True)

    results = []
    ok_count = 0
    for ds in DATASETS:
        dest = DATA_ROOT / ds["local_relpath"]
        print(f"==> [{ds['id']}] {ds['url']}")
        ok, msg = download_with_retry(ds["url"], dest)
        entry = dict(ds)
        entry["local_path"] = str(dest)
        entry["download_status"] = "verified" if ok else "failed"
        entry["status_note"] = msg
        entry["checked_utc"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        if ok:
            entry["size_bytes"] = dest.stat().st_size
            entry["sha256"] = sha256_file(dest)
            ok_count += 1
            print(f"    OK: {msg} | sha256={entry['sha256'][:16]}...")
        else:
            entry["size_bytes"] = 0
            entry["sha256"] = None
            print(f"    ERR: {msg}")
        results.append(entry)

    # Also probe Cliopatria repo tree if raw cliopatria.geojson path differs
    clio = next(r for r in results if r["id"] == "cliopatria_historical_polities")
    if clio["download_status"] != "verified":
        print("==> Probing ucmerced-giscenter/cliopatria tree for actual GeoJSON/GPKG path...")
        try:
            req = urllib.request.Request(
                "https://api.github.com/repos/ucmerced-giscenter/cliopatria/git/trees/main?recursive=1",
                headers={"User-Agent": "GMT-Farsi-DataAcq/1.0"},
            )
            tree = json.loads(urllib.request.urlopen(req, timeout=20).read().decode()).get("tree", [])
            candidates = [t["path"] for t in tree if t["path"].lower().endswith((".geojson", ".geojson.zip", ".gpkg", ".zip"))]
            print("    Cliopatria files found:", candidates[:15])
            clio["discovered_files"] = candidates[:15]
        except Exception as e:
            print("    Cliopatria probe error:", e)

    REGISTRY_PATH.write_text(
        json.dumps(
            {
                "schema_version": "1.0",
                "generated_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                "data_root": str(DATA_ROOT),
                "datasets": results,
            },
            indent=2,
            ensure_ascii=False,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"\nSummary: {ok_count}/{len(DATASETS)} datasets verified. Registry written to {REGISTRY_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
