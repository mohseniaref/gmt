#!/usr/bin/env bash
# Example 15: 3D Illuminated Perspective View of Mt. Damavand & Central Alborz (15-arcsec DEM)
# Pure Persian typography, high-resolution SRTM15 relief, no English clutter.
set -euo pipefail

GMT="${GMT_BIN:-gmt}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${GMT_FARSI_REPO:-$(cd "${SCRIPT_DIR}/../.." && pwd)}"
FA="${REPO}/scripts/gmt_persian.py"
OUT="${REPO}/docs/assets/figures"
mkdir -p "$OUT"
export GS_FONTPATH="${HOME}/.local/share/fonts/persian"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

REGION="50.8/53.2/35.3/36.9"
"$GMT" grdcut @earth_relief_15s -R${REGION} -Gdamavand_dem.nc

"$GMT" begin "${OUT}/fig15_damavand_3d_perspective" png,pdf E300
  "$GMT" set FONT_ANNOT_PRIMARY 7.8p,Helvetica,#334155 FONT_LABEL 8.5p,Helvetica,#1e293b FORMAT_GEO_MAP ddd.xF

  "$GMT" makecpt -Coleron -T-500/5600/250 -Z -H > alborz_3d.cpt
  "$GMT" grdview damavand_dem.nc -R${REGION}/-400/5800 -JM14.5c -JZ3.0c \
    -Calborz_3d.cpt -Qs -I+a310+nt0.85 -N-400+g#cbd5e1 -Wf0.5p,#475569 \
    -Bxa0.5f0.25 -Bya0.5f0.25 -Bza2000f1000 -BWSneZ -p198/27

  # Mark Mt. Damavand summit (5610 m) and Tehran (1200 m) in 3D space
  echo "52.109 35.952 5650" | "$GMT" plot3d -R${REGION}/-400/5800 -JM14.5c -JZ3.0c -St0.30c -G#dc2626 -W0.6p,white -p198/27
  echo "51.389 35.689 1350" | "$GMT" plot3d -R${REGION}/-400/5800 -JM14.5c -JZ3.0c -Ss0.24c -G#facc15 -W0.6p,#0f172a -p198/27

  "$GMT" colorbar -DJBC+w10.5c/0.30c+o0c/0.75c+h+e -Calborz_3d.cpt -Bxa1000f500

  "$FA" place "نمای سه‌بعدی رشته‌کوه البرز مرکزی، قله دماوند و ساحل دریای خزر" \
    --anchor TC --outside --justify BC --offset 0c/0.55c \
    --font "Estedad Bold 12.5" --color "#0f172a" --gmt "$GMT"
  "$FA" place "مدل ارتفاعی با تفکیک‌پذیری ۱۵ ثانیه قوسی (~۴۵۰ متر) — دید از جنوب‌غرب به شمال‌شرق" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.2" --color "#475569" --gmt "$GMT"
  "$FA" place "ارتفاع از سطح دریا (متر)" \
    --anchor BC --outside --justify TC --offset 0c/1.55c \
    --font "Vazirmatn Regular 8.8" --color "#0f172a" --gmt "$GMT"

  "$FA" place "قله دماوند (۵۶۱۰ متر)" --anchor TC --justify TC --offset 0.6c/2.0c \
    --font "Vazirmatn Bold 8" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 3 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "تهران" --anchor BL --justify BL --offset 2.2c/1.8c \
    --font "Vazirmatn Bold 8.2" --color "#0f172a" --bg "#ffffffdd" --border "#334155" --border-width 0.5 --pad-x 3 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "دریای خزر" --anchor TR --justify TR --offset 2.1c/1.5c \
    --font "Estedad Bold 8.8" --color "#0c4a6e" --halo-color "#e0f2fe" --halo-width 1.8 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig15_damavand_3d_perspective.png"
