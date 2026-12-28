#!/usr/bin/env bash
# Example 19: High-Resolution Lake Urmia Basin & North Tabriz Fault Map with National Inset (gmt inset)
# Pure Persian cartography — 15-arcsec DEM, GEM faults, and locator inset box.
set -euo pipefail

GMT="${GMT_BIN:-gmt}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${GMT_FARSI_REPO:-$(cd "${SCRIPT_DIR}/../.." && pwd)}"
PROC="${GMT_FARSI_DATA_DIR:-${HOME}/GMT-Farsi-Data}/processed"
FA="${REPO}/scripts/gmt_persian.py"
OUT="${REPO}/docs/assets/figures"
mkdir -p "$OUT"
export GS_FONTPATH="${HOME}/.local/share/fonts/persian"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

REGION="44.3/48.6/36.7/39.3"
"$GMT" grdcut @earth_relief_15s -R${REGION} -Gurmia_dem.nc

"$GMT" begin "${OUT}/fig19_urmia_basin_inset" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.10c FONT_ANNOT_PRIMARY 8p,Helvetica,#1e293b FORMAT_GEO_MAP ddd.xF

  "$GMT" makecpt -Cdem2 -T800/4800/200 -Z -H > urmia.cpt
  "$GMT" grdimage urmia_dem.nc -R${REGION} -JM15.5c -Curmia.cpt -I+a315+nt0.85 -Bxa1f0.5 -Bya0.5f0.25 -BWSne
  "$GMT" coast -Df -S#93c5fd -W1/0.6p,#0284c7 -W2/0.6p,#0284c7 -N1/0.85p,#334155,--

  # GEM active faults
  "$GMT" plot "${PROC}/faults/iran_gem_dextral.gmt" -W1.5p,#1d4ed8
  "$GMT" plot "${PROC}/faults/iran_gem_reverse_thrust_unoriented.gmt" -W1.3p,#b91c1c

  # Key peaks (Sabalan 4811m, Sahand 3707m) and cities (Tabriz, Urmia, Ardabil, Khoy)
  printf "47.836 38.267\n46.500 37.731\n" | "$GMT" plot -St0.30c -G#7c3aed -W0.6p,white
  printf "46.292 38.080\n45.076 37.552\n48.293 38.250\n44.952 38.550\n" | "$GMT" plot -Sc0.20c -G#facc15 -W0.6p,#0f172a

  "$GMT" basemap -LjBL+c38+w100k+f+o0.4c/0.4c+l"km" --FONT_ANNOT_PRIMARY=7.5p,Helvetica,#0f172a --FONT_LABEL=7.5p,Helvetica,#0f172a

  # National Iran Locator Inset in Top-Right corner!
  "$GMT" inset begin -DjTR+w4.2c/3.3c+o0.22c/0.22c -F+g#f8fafc@10+p0.8p,#1e293b
    "$GMT" coast -R43.5/64/24.5/40.5 -JM? -G#e2e8f0 -S#dbeafe -N1/0.35p,#64748b -W0.3p,#0284c7 -Dl
    printf "44.3 36.7\n48.6 36.7\n48.6 39.3\n44.3 39.3\n44.3 36.7\n" | "$GMT" plot -W1.2p,#dc2626 -G#dc2626@75
  "$GMT" inset end

  "$GMT" colorbar -DJBC+w11.5c/0.32c+o0c/0.78c+h+e -Curmia.cpt -Bxa500f250

  # Pure Persian Labels
  "$FA" place "حوضه دریاچه ارومیه، گسل شمال تبریز و آتشفشان‌های سبلان و سهند" \
    --anchor TC --outside --justify BC --offset 0c/0.55c \
    --font "Estedad Bold 12.2" --color "#0f172a" --gmt "$GMT"
  "$FA" place "مدل ارتفاعی ۱۵ ثانیه قوسی، گسل‌های فعال و نقشه راهنمای موقعیت در ایران" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8" --color "#475569" --gmt "$GMT"
  "$FA" place "ارتفاع از سطح دریا (متر)" \
    --anchor BC --outside --justify TC --offset 0c/1.60c \
    --font "Vazirmatn Regular 8.8" --color "#0f172a" --gmt "$GMT"

  "$FA" place "دریاچه ارومیه" --lon 45.45 --lat 37.68 --font "Estedad Bold 8.2" --color "#0c4a6e" --halo-color "#e0f2fe" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "تبریز" --lon 46.29 --lat 38.28 --font "Vazirmatn Bold 8.5" --color "#991b1b" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "ارومیه" --lon 44.78 --lat 37.42 --font "Vazirmatn Bold 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "اردبیل" --lon 48.29 --lat 38.05 --font "Vazirmatn Bold 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "خوی" --lon 44.95 --lat 38.75 --font "Vazirmatn Bold 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "سبلان (۴۸۱۱ متر)" --lon 47.75 --lat 38.52 --font "Estedad Bold 7.6" --color "#5b21b6" --bg "#ffffffdd" --border "#7c3aed" --border-width 0.45 --pad-x 2.5 --pad-y 1.2 --gmt "$GMT"
  "$FA" place "سهند (۳۷۰۷ متر)" --lon 46.55 --lat 37.50 --font "Estedad Bold 7.6" --color "#5b21b6" --bg "#ffffffdd" --border "#7c3aed" --border-width 0.45 --pad-x 2.5 --pad-y 1.2 --gmt "$GMT"
  "$FA" place "گسل شمال تبریز" --lon 46.65 --lat 38.02 --angle -28 --font "Vazirmatn Bold 7.8" --color "#1e3a8a" --halo-color white --halo-width 2.0 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig19_urmia_basin_inset.png"
