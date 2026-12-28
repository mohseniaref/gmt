#!/usr/bin/env bash
# Example 17: N-S Topographic Swath Profile Across Iran (Persian Gulf -> Zagros -> Central Iran -> Alborz -> Caspian)
# Computes exact along-track mean, +-1sigma, min, and max across a 120-km corridor (50.85E..52.15E).
set -euo pipefail

GMT="${GMT_BIN:-/raid-manaslu/maref/Software/gmt/bin/gmt}"
REPO="/raid2-gpu2/maref/Thesis_final_project/GMT-Farsi"
FA="${REPO}/scripts/gmt_persian.py"
OUT="${REPO}/docs/assets/figures"
mkdir -p "$OUT"
export GS_FONTPATH="${HOME}/.local/share/fonts/persian"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

"$GMT" grdcut @earth_relief_02m -R44/64/24.5/40.5 -Giran_dem.nc

# Compute exact along-track N-S swath statistics (26.5N -> 38.0N across 50.85E..52.15E)
/raid-manaslu/maref/Software/anaconda3/envs/sp/bin/python - <<'PY'
import numpy as np, xarray as xr
ds = xr.open_dataset("iran_dem.nc")
zvar = [v for v in ds.data_vars][0]
sub = ds[zvar].sel(lat=slice(26.5, 38.0), lon=slice(50.85, 52.15))
lats = sub["lat"].to_numpy()
vals = sub.to_numpy()  # (nlat, nlon)
dist_km = (lats - 26.5) * 111.195
mean_z = np.nanmean(vals, axis=1)
std_z = np.nanstd(vals, axis=1)
min_z = np.nanmin(vals, axis=1)
max_z = np.nanmax(vals, axis=1)

with open("mean_z.xy", "w") as f:
    for d, m in zip(dist_km, mean_z): f.write(f"{d:.2f} {m:.1f}\n")
with open("minmax_env.xy", "w") as f:
    for d, lo in zip(dist_km, min_z): f.write(f"{d:.2f} {lo:.1f}\n")
    for d, hi in zip(dist_km[::-1], max_z[::-1]): f.write(f"{d:.2f} {hi:.1f}\n")
with open("std_env.xy", "w") as f:
    for d, m, s in zip(dist_km, mean_z, std_z): f.write(f"{d:.2f} {m-s:.1f}\n")
    for d, m, s in zip(dist_km[::-1], mean_z[::-1], std_z[::-1]): f.write(f"{d:.2f} {m+s:.1f}\n")
PY

cat > legend_swath.json <<'EOF'
[
  {"label": "ارتفاع میانگین در پهنای ۱۲۰ کیلومتر", "type": "line", "color": "#0f766e", "width": 1.8},
  {"label": "بازه انحراف معیار (±۱ سیگما)", "type": "box", "color": "#14b8a666", "stroke": "#0f766e"},
  {"label": "پوش کمینه تا بیشینه توپوگرافی", "type": "box", "color": "#94a3b844", "stroke": "#64748b"}
]
EOF

"$GMT" begin "${OUT}/fig17_iran_swath_profile" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE plain MAP_FRAME_PEN 0.7p,#1e293b FONT_ANNOT_PRIMARY 7.8p,Helvetica,#1e293b

  "$GMT" subplot begin 2x1 -Fs15c/7.8c,5.2c -M0.5c/1.0c
    # Panel A: Map showing the 120-km swath corridor from Persian Gulf to Caspian Sea
    "$GMT" subplot set 0
    "$GMT" grdimage iran_dem.nc -R44.5/61.5/25.0/40.0 -JM15c -Coleron -I+d -Bxa4f2 -Bya4f2 -BWSne
    "$GMT" coast -Dh -S#dbeafe@30 -W1/0.45p,#0369a1 -N1/0.6p,#475569,--
    printf "50.85 26.5\n52.15 26.5\n52.15 38.0\n50.85 38.0\n50.85 26.5\n" | "$GMT" plot -G#facc15@70 -W0.9p,#b45309
    printf "51.5 26.5\n51.5 38.0\n" | "$GMT" plot -W1.5p,#dc2626,--
    "$FA" place "الف) موقعیت نوار نیمرخ شمالی–جنوبی به پهنای ۱۲۰ کیلومتر (طول ۵۱٫۵° شرقی)" --anchor TL --justify TL --offset 0.16c/0.16c \
      --font "Vazirmatn Bold 7.8" --color "#0f172a" --bg "#ffffffeb" --border "#334155" --border-width 0.45 --pad-x 3 --pad-y 1.5 --gmt "$GMT"
    "$FA" place "نیمرخ توپوگرافی نواری ایران: از خلیج فارس تا دریای خزر" \
      --anchor TC --outside --justify BC --offset 0c/0.35c \
      --font "Estedad Bold 12.5" --color "#0f172a" --gmt "$GMT"

    # Panel B: Full 0..1280 km swath elevation profile
    "$GMT" subplot set 1
    "$GMT" basemap -R0/1280/-500/5600 -JX15c/5.2c -Bxa200f50 -Bya1000f500 -BWSne
    "$GMT" plot minmax_env.xy -G#94a3b8@65 -W0.45p,#64748b
    "$GMT" plot std_env.xy -G#14b8a6@52
    "$GMT" plot mean_z.xy -W1.6p,#0f766e
    printf "0 0\n1280 0\n" | "$GMT" plot -W0.6p,#475569,--

    "$FA" place "خلیج فارس" --lon 82 --lat 550 --font "Vazirmatn Bold 6.8" --color "#0369a1" --gmt "$GMT"
    "$FA" place "رشته‌کوه زاگرس" --lon 585 --lat 4350 --font "Estedad Bold 7.4" --color "#7f1d1d" --halo-color white --halo-width 1.5 --gmt "$GMT"
    "$FA" place "فلات مرکزی ایران" --lon 740 --lat 3250 --font "Estedad Bold 7.2" --color "#475569" --halo-color white --halo-width 1.5 --gmt "$GMT"
    "$FA" place "رشته‌کوه البرز (دماوند)" --lon 1055 --lat 5250 --font "Estedad Bold 7.4" --color "#7f1d1d" --halo-color white --halo-width 1.5 --gmt "$GMT"
    "$FA" place "دریای خزر" --lon 1205 --lat 650 --font "Vazirmatn Bold 6.8" --color "#0369a1" --gmt "$GMT"

    "$FA" place "ارتفاع (متر)" --anchor TL --outside --justify BL --offset 0c/0.12c \
      --font "Vazirmatn Medium 7.6" --color "#334155" --gmt "$GMT"
    "$FA" place "فاصله از جنوب به شمال (کیلومتر)" --anchor BC --outside --justify TC --offset 0c/0.62c \
      --font "Vazirmatn Regular 8.5" --color "#0f172a" --gmt "$GMT"
    "$FA" legend --spec legend_swath.json --font "Vazirmatn Regular 5.1" --pad 4.0 --row-gap 2.2 --swatch-w 13 \
      --bg "#ffffffeb" --border "#64748b" \
      --place --anchor TL --justify TL --offset 0.14c/0.14c --gmt "$GMT"
  "$GMT" subplot end
"$GMT" end
echo "Generated ${OUT}/fig17_iran_swath_profile.png"
