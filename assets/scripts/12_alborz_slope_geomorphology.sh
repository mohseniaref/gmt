#!/usr/bin/env bash
# Example 12: Central Alborz & Mt. Damavand Topographic Slope Map (Geomorphology)
# Clean-room adaptation of gmt-examples/slope using real SRTM15 15-arcsec (@earth_relief_15s)
# over Central Alborz & Caspian Coast (49.5E-54.5E, 35.0N-37.3N).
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

REGION="49.5/54.5/35.0/37.3"
"$GMT" grdcut @earth_relief_15s -R${REGION} -Galborz_dem.nc
# Compute exact geographic slope magnitude (dz/dr) on WGS84 ellipsoid and convert to degrees
"$GMT" grdgradient alborz_dem.nc -D -Sgrad.nc -fg
"$GMT" grdmath grad.nc ATAND = alborz_slope.nc

"$GMT" begin "${OUT}/fig12_alborz_slope_geomorphology" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.11c FONT_ANNOT_PRIMARY 8.5p,Helvetica,black FORMAT_GEO_MAP ddd.xF

  "$GMT" makecpt -Clajolla -T0/35/1 -Z -H > slope.cpt
  "$GMT" grdimage alborz_slope.nc -R${REGION} -JM16c -Cslope.cpt -Bxa1f0.5 -Bya0.5f0.25 -BWSne
  "$GMT" coast -Df -S#bae6fd -W1/0.6p,#0369a1

  # Mark Tehran and Mt. Damavand (5610 m)
  echo "51.389 35.689" | "$GMT" plot -Ss0.26c -G#dc2626 -W0.7p,white
  echo "52.109 35.952" | "$GMT" plot -St0.32c -G#7c3aed -W0.7p,white

  "$GMT" colorbar -DJBC+w12.5c/0.35c+o0c/0.82c+h+e -Cslope.cpt -Bxa5f2.5

  "$FA" place "نقشه ژئومورفولوژی شیب توپوگرافی البرز مرکزی و قله دماوند (SRTM15 — تفکیک‌پذیری ۱۵ ثانیه قوسی)" \
    --anchor TC --outside --justify BC --offset 0c/0.75c \
    --font "Vazirmatn Bold 11.8" --color "#0f172a" --gmt "$GMT"
  "$FA" place "محاسبه اندازه گرادیان کروی با grdgradient -D -S -fg و تبدیل به درجه شیب با grdmath ATAND (طیف Crameri lajolla)" \
    --anchor TC --outside --justify BC --offset 0c/0.20c \
    --font "Estedad Medium 7.6" --color "#475569" --gmt "$GMT"
  "$FA" place "زاویه شیب توپوگرافی (درجه)" \
    --anchor BC --outside --justify TC --offset 0c/1.68c \
    --font "Vazirmatn Regular 9" --color "#0f172a" --gmt "$GMT"

  "$FA" place "تهران" --lon 51.39 --lat 35.42 --font "Vazirmatn Bold 9" --color "#991b1b" --halo-color white --halo-width 2.4 --gmt "$GMT"
  "$FA" place "قله دماوند (۵۶۱۰ متر)" --lon 52.85 --lat 36.12 --font "Estedad Bold 8" --color "#5b21b6" --bg "#ffffffdd" --border "#7c3aed" --border-width 0.5 --pad-x 3 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "دریای خزر" --lon 51.4 --lat 37.05 --font "Vazirmatn Bold 10" --color "#0c4a6e" --halo-color white --halo-width 2.2 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig12_alborz_slope_geomorphology.png"
