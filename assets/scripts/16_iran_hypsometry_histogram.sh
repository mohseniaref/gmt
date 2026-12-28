#!/usr/bin/env bash
# Example 16: Hypsometric Elevation Distribution of the Iranian Plateau (Map + Histogram)
# Clean-room adaptation of GMT statistical cartography — pure Persian labels, verified layout.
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

"$GMT" grdcut @earth_relief_02m -R44/63.5/25/40 -Giran_dem.nc
"$GMT" grd2xyz iran_dem.nc -o2 | awk '$1 >= 0 && $1 <= 5600' > iran_land_elev.txt

"$GMT" begin "${OUT}/fig16_iran_hypsometry_histogram" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE plain MAP_FRAME_PEN 0.7p,#1e293b FONT_ANNOT_PRIMARY 7.8p,Helvetica,#1e293b

  "$GMT" subplot begin 1x2 -Fs9.8c/7.8c,6.8c/7.8c -M0.9c/0.5c
    # Left Panel: Hypsometric relief map of Iran
    "$GMT" subplot set 0
    "$GMT" makecpt -Cdem2 -T0/4500/200 -Z -H > land.cpt
    "$GMT" grdimage iran_dem.nc -R44/63.5/25/40 -JM9.8c -Cland.cpt -I+d -Bxa5f2.5 -Bya5f2.5 -BWSne
    "$GMT" coast -Dh -S#dbeafe -W1/0.45p,#0369a1 -N1/0.65p,#334155,--
    "$FA" place "الف) پراکندگی ارتفاعی فلات ایران" --anchor TL --justify TL --offset 0.16c/0.16c \
      --font "Vazirmatn Bold 7.8" --color "#0f172a" --bg "#ffffffeb" --border "#334155" --border-width 0.45 --pad-x 3 --pad-y 1.5 --gmt "$GMT"

    # Right Panel: Real GMT elevation histogram
    "$GMT" subplot set 1
    "$GMT" histogram iran_land_elev.txt -R0/4200/0/15 -JX6.8c/7.8c -W150 -Z1 \
      -G#0f766e@20 -L0.45p,#134e4a -Bxa1000f500 -Bya2f1 -BWSne
    "$FA" place "ب) هیستوگرام ارتفاع (درصد مساحت)" --anchor TR --justify TR --offset 0.16c/0.16c \
      --font "Vazirmatn Bold 7.6" --color "#0f172a" --bg "#ffffffeb" --border "#334155" --border-width 0.45 --pad-x 2.8 --pad-y 1.4 --gmt "$GMT"
    "$FA" place "فراوانی نسبی (٪)" --anchor TL --outside --justify BL --offset 0c/0.12c \
      --font "Vazirmatn Medium 7.5" --color "#334155" --gmt "$GMT"
    "$FA" place "فلات مرتفع ایران (۱۲۰۰ تا ۱۶۰۰ متر)" --anchor MC --justify MC --offset 0.9c/0.5c \
      --font "Vazirmatn Medium 7.0" --color "#0f766e" --bg "#ffffffdd" --border "#0f766e" --border-width 0.4 --pad-x 2.5 --pad-y 1.2 --gmt "$GMT"
    "$FA" place "ارتفاع از سطح دریا (متر)" --anchor BC --outside --justify TC --offset 0c/0.62c \
      --font "Vazirmatn Regular 8.2" --color "#0f172a" --gmt "$GMT"
  "$GMT" subplot end

  "$FA" place "تحلیل هیپسومتری و توزیع ارتفاعی فلات ایران" \
    --paper-xy 8.6c/9.45c --justify BC \
    --font "Estedad Bold 12.2" --color "#0f172a" --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig16_iran_hypsometry_histogram.png"
