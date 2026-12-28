#!/usr/bin/env python3
"""
Example 13: PyGMT + GMT 6.8.0 Persian-Labeled Regional Relief & Seismicity Map of NW Iran.
Run with:
  GMT_LIBRARY_PATH=/raid-manaslu/maref/Software/gmt/lib \
  /raid-manaslu/maref/Software/anaconda3/envs/sp/bin/python \
  examples/cartography/13_pygmt_nw_iran.py
"""

from __future__ import annotations

import os
import subprocess
import tempfile
from pathlib import Path

import pandas as pd
import pygmt

REPO = Path("/raid2-gpu2/maref/Thesis_final_project/GMT-Farsi")
PROC = Path(os.environ.get("GMT_FARSI_DATA", "/raid2-gpu2/maref/GMT-Farsi-Data")) / "processed"
FA = REPO / "scripts" / "gmt_persian.py"
OUT = REPO / "docs" / "assets" / "figures" / "fig13_pygmt_nw_iran.png"


def make_eps(text: str, out_eps: Path, font: str = "Vazirmatn Bold 11", color: str = "#0f172a", halo: str | None = None) -> float:
    cmd = ["/usr/bin/python3", str(FA), "render", text, "-o", str(out_eps), "--font", font, "--color", color]
    if halo:
        cmd += ["--halo-color", halo, "--halo-width", "2.4"]
    res = subprocess.run(cmd, check=True, capture_output=True, text=True)
    for tok in res.stdout.split():
        if tok.startswith("width="):
            return float(tok.split("=")[1].replace("cm", ""))
    return 4.0


def main() -> int:
    region = [43.5, 49.5, 36.0, 40.0]
    fig = pygmt.Figure()
    pygmt.config(MAP_FRAME_TYPE="fancy", FONT_ANNOT_PRIMARY="8.5p,Helvetica,black", FORMAT_GEO_MAP="dddF")

    fig.grdimage("@earth_relief_01m", region=region, projection="M15c", cmap="oleron", shading=True, frame=["WSne", "xa1f0.5", "ya1f0.5"])
    fig.coast(resolution="h", water="204/232/248@35", shorelines="1/0.6p,#0369a1", borders="1/0.9p,#334155,--")
    fig.plot(data=str(PROC / "faults" / "iran_gem_dextral.gmt"), pen="1.4p,#1d4ed8")
    fig.plot(data=str(PROC / "faults" / "iran_gem_reverse_thrust_unoriented.gmt"), pen="1.3p,#b91c1c")

    # Overlay USGS M >= 4.5 earthquakes inside NW Iran
    eq_df = pd.read_csv(
        PROC / "earthquakes" / "usgs_iran_m4_depth_mag.txt",
        sep=r"\s+", comment="#", names=["lon", "lat", "depth", "mag", "magType", "time", "id"],
    )
    sub = eq_df[(eq_df["lon"].between(43.5, 49.5)) & (eq_df["lat"].between(36.0, 40.0)) & (eq_df["mag"] >= 4.5)]
    fig.plot(x=sub["lon"], y=sub["lat"], style="c", size=0.08 * (1.45 ** (sub["mag"] - 4.5)), fill="#facc15", pen="0.4p,#0f172a")

    with tempfile.TemporaryDirectory() as tmp:
        tdir = Path(tmp)
        w_t = make_eps("آذربایجان و شمال‌غرب ایران — تولید شده با PyGMT v0.16 + GMT 6.8", tdir / "title.eps", "Vazirmatn Bold 11.5")
        fig.image(imagefile=str(tdir / "title.eps"), position=f"JTC+jBC+w{w_t:.3f}c+o0c/0.35c")

        for lbl, lon, lat in [("تبریز", 46.29, 38.28), ("دریاچه ارومیه", 45.42, 37.68), ("خوی", 44.95, 38.72), ("اردبیل", 48.29, 38.45), ("گسل شمال تبریز", 46.85, 38.05)]:
            w = make_eps(lbl, tdir / f"{lon}.eps", "Vazirmatn Bold 8.5", "#0f172a", halo="white")
            fig.image(imagefile=str(tdir / f"{lon}.eps"), position=f"g{lon}/{lat}+jMC+w{w:.3f}c")

    fig.colorbar(position="JBC+w11c/0.32c+o0c/0.75c+h+e", frame=["xa1000f500", "x+lElevation (m)"])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(str(OUT), dpi=300)
    print(f"Generated {OUT} (NW Iran M>=4.5 events plotted: {len(sub)})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
