#!/usr/bin/env bash
# Example 10: Free-Air Gravity Anomaly of Iran & Makran Subduction Geophysical Profile
# Uses real global Sandwell/Smith satellite gravity (@earth_faa_02m) and @earth_relief_02m.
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

# Cut regional subsets first so GMT downloads only local tiles (fast!)
"$GMT" grdcut @earth_relief_02m -R44.0/65.0/21.0/40.5 -Giran_rel.nc
"$GMT" grdcut @earth_faa_02m -R44.0/65.0/21.0/40.5 -Giran_faa.nc
# Extract N-S geophysical profile across Makran subduction zone along 60.0°E (22.0°N -> 30.0°N)
"$GMT" project -C60.0/22.0 -E60.0/30.0 -G5 -Q > makran_line.xy
"$GMT" grdtrack makran_line.xy -Giran_rel.nc -Giran_faa.nc > makran_profile.txt

"$GMT" begin "${OUT}/fig10_gravity_makran_profile" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE plain MAP_FRAME_PEN 0.7p,#0f172a FONT_ANNOT_PRIMARY 8p,Helvetica,black

  "$GMT" subplot begin 2x1 -Fs15c/9.2c,4.2c -M0.5c/1.1c
    # Panel A: Free-air gravity anomaly map over Iran & Makran
    "$GMT" subplot set 0
    "$GMT" makecpt -Cvik -T-160/160/10 -Z -H > faa.cpt
    "$GMT" grdimage iran_faa.nc -R44.0/65.0/22.0/40.5 -JM15c -Cfaa.cpt -I+d -Bxa4f2 -Bya4f2 -BWSne
    "$GMT" coast -Dh -W1/0.6p,#0f172a -N1/0.6p,#334155,--
    printf "60.0 22.0\n60.0 30.0\n" | "$GMT" plot -W2.0p,#facc15
    printf "60.0 22.0\n60.0 30.0\n" | "$GMT" plot -W1.0p,#0f172a,--
    "$FA" place "M" --ltr --lon 60.0 --lat 22.4 --font "Vazirmatn Bold 8.5" --color "#0f172a" --bg "#facc15ee" --border "#0f172a" --pad-x 2 --pad-y 1 --gmt "$GMT"
    "$FA" place "M'" --ltr --lon 60.0 --lat 30.4 --font "Vazirmatn Bold 8.5" --color "#0f172a" --bg "#facc15ee" --border "#0f172a" --pad-x 2 --pad-y 1 --gmt "$GMT"
    "$FA" place "الف) آنومالی گرانی هوای آزاد ایران و دریای عمان (Sandwell & Smith @earth_faa_02m)" --anchor TL --justify TL --offset 0.18c/0.18c --font "Vazirmatn Bold 8.2" --color "#0f172a" --bg "#ffffffe6" --border "#334155" --border-width 0.5 --pad-x 3.5 --pad-y 1.8 --gmt "$GMT"
    "$FA" place "آنومالی گرانی هوای آزاد ایران و نیمرخ ژئوفیزیکی پهنه فرورانش مکران" \
      --anchor TC --outside --justify BC --offset 0c/0.35c \
      --font "Vazirmatn Bold 12.2" --color "#0f172a" --gmt "$GMT"
    "$GMT" colorbar -DJRM+w8.5c/0.3c+o0.45c/0c+e -Cfaa.cpt -Bxa40f20+l"Free-Air Gravity (mGal)"

    # Panel B: Dual-axis geophysical profile across Makran (Topography/Bathymetry + Free-Air Gravity)
    "$GMT" subplot set 1
    # Left Y-axis: Elevation (m)
    "$GMT" basemap -R0/890/-3800/2400 -JX15c/4.2c -Bxa200f50+l"Distance along 60E Makran profile M-M' (km)" -Bya1500f500+l"Elevation (m)" -BWSn
    awk '{print $3, $4}' makran_profile.txt | "$GMT" plot -W1.5p,#0f766e -L+yb -G#99f6e4@65
    printf "0 0\n890 0\n" | "$GMT" plot -W0.6p,#64748b,--
    # Right Y-axis: Free-Air Gravity (mGal)
    "$GMT" basemap -R0/890/-150/150 -JX15c/4.2c -Bya50f25+l"Free-Air Anomaly (mGal)" -BE --FONT_ANNOT_PRIMARY=8p,Helvetica,#b91c1c --FONT_LABEL=8.5p,Helvetica-Bold,#b91c1c
    awk '{print $3, $5}' makran_profile.txt | "$GMT" plot -W1.6p,#b91c1c
    "$FA" place "ب) نیمرخ ژئوفیزیکی فرورانش مکران (سبز: توپوگرافی/ژرفا، قرمز: گرانی هوای آزاد)" --anchor TL --justify TL --offset 0.18c/0.18c --font "Vazirmatn Bold 8" --color "#0f172a" --bg "#ffffffe6" --border "#334155" --border-width 0.5 --pad-x 3.5 --pad-y 1.8 --gmt "$GMT"
  "$GMT" subplot end
"$GMT" end
echo "Generated ${OUT}/fig10_gravity_makran_profile.png"
