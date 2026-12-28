#!/usr/bin/env bash
# Example 06: Continuous GNSS Velocity Field (UNR MIDAS Eurasia-Fixed) & Arabia-Eurasia Euler Pole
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

cat > legend_gnss.json <<'EOF'
[
  {"label": "سرعت ایستگاه GNSS (چارچوب ثابت اوراسیا، UNR MIDAS)", "type": "line", "color": "#dc2626", "width": 1.8},
  {"label": "مدل حرکت صلب صفحه عربستان (قطب اویلر مستقل)", "type": "line", "color": "#0284c7", "width": 1.6},
  {"label": "گسل‌های فعال اصلی (پایگاه GEM)", "type": "line", "color": "#475569", "width": 0.9}
]
EOF

"$GMT" begin "${OUT}/fig06_iran_gnss_velocities_unr" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.11c FONT_ANNOT_PRIMARY 8.5p,Helvetica,black FORMAT_GEO_MAP dddF

  "$GMT" grdimage @earth_relief_02m -R37.5/64.5/22.5/43.0 -JM16c -Cgray -I+d+nt0.5 -Bxa4f2 -Bya4f2 -BWSne
  "$GMT" coast -Dh -S#e0f2fe -W1/0.45p,#0369a1 -N1/0.6p,#64748b,--

  # Subtle GEM faults
  "$GMT" plot "${PROC}/faults/iran_gem_reverse_thrust_unoriented.gmt" -W0.45p,#64748b@45
  "$GMT" plot "${PROC}/faults/iran_gem_dextral.gmt" -W0.45p,#64748b@45
  "$GMT" plot "${PROC}/faults/iran_gem_sinistral.gmt" -W0.45p,#64748b@45

  # Predicted rigid Arabia-Eurasia plate motion vectors (blue, subtle)
  "$GMT" velo "${PROC}/strain/arabia_euler_predicted.velo" -Se0.075c/0.95/0 -A0.14c+e+p0.6p,#0284c7@35 -G#0284c7@35 -W0.6p,#0284c7@35

  # Real observed UNR MIDAS Eurasia-fixed GNSS velocities + 95% confidence ellipses
  "$GMT" velo "${PROC}/gnss/west_asia_unr_midas_eu.velo" -Se0.075c/0.95/0 -A0.16c+e+p0.7p,#b91c1c -G#dc2626 -W0.75p,#991b1b -E#fca5a5@45

  # Scale vector inside bottom-right box (20 mm/yr with 1 mm/yr 95% ellipse)
  printf "59.8 24.1 20.0 0.0 1.0 1.0 0.0\n" | "$GMT" velo -Se0.075c/0.95/0 -A0.18c+e+p0.8p,#0f172a -G#dc2626 -W0.9p,#0f172a -E#fca5a5@30
  "$FA" place "مقیاس: ۲۰ mm/yr (بیضی ۹۵٪)" --lon 60.8 --lat 23.4 --font "Vazirmatn Bold 7.8" --color "#0f172a" --bg "#ffffffdd" --border "#334155" --border-width 0.5 --pad-x 3 --pad-y 1.5 --gmt "$GMT"

  "$FA" place "میدان سرعت پیوسته GNSS در فلات ایران و غرب آسیا (UNR MIDAS — چارچوب ثابت اوراسیا)" \
    --anchor TC --outside --justify BC --offset 0c/0.78c \
    --font "Vazirmatn Bold 12.5" --color "#0f172a" --gmt "$GMT"
  "$FA" place "۱۴۲ ایستگاه پیوسته (بازه ≥۲.۵ سال، بیضی اطمینان ۹۵٪) | قطب اویلر مستقل عربستان–اوراسیا: عرض 26.97°N، طول 9.33°E (ω = 0.345°/Myr)" \
    --anchor TC --outside --justify BC --offset 0c/0.22c \
    --font "Estedad Medium 7.6" --color "#475569" --gmt "$GMT"

  "$FA" place "همگرایی صفحه عربستان (~۲۲ mm/yr)" --lon 49.0 --lat 25.0 --font "Vazirmatn Bold 8.5" --color "#0369a1" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "خروج غرب‌سوی آناتولی" --lon 39.8 --lat 39.2 --font "Vazirmatn Bold 8" --color "#991b1b" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "قفقاز" --lon 44.8 --lat 41.8 --font "Vazirmatn Bold 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"

  "$FA" legend --spec legend_gnss.json --title "راهنمای بردارهای ژئودتیکی" \
    --font "Estedad Regular 7.3" --title-font "Vazirmatn Bold 8.2" \
    --place --anchor BL --justify BL --offset 0.2c/0.2c --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig06_iran_gnss_velocities_unr.png"
