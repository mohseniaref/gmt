#!/usr/bin/env bash
# Example 05: National Instrumental Seismicity Atlas of Iran (USGS ComCat 1970-2026, M >= 4.0)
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

# Prepare magnitude-scaled circle sizes in cm: 0.04 * 1.45^(M - 4)
awk '!/^#/{s=0.045 * exp(0.39*($4-4.0)); if(s>0.42) s=0.42; print $1, $2, $3, s}' \
  "${PROC}/earthquakes/usgs_iran_m4_depth_mag.txt" > eq_m4.xyzc

# Major historical/instrumental Iranian earthquakes (verified USGS coordinates & magnitudes)
cat > major_eqs.txt <<'EOF'
62.053 28.107 2013
45.959 34.911 2017
49.409 36.957 1990
57.434 33.386 1978
58.311 29.004 2003
59.809 33.825 1997
EOF

"$GMT" begin "${OUT}/fig05_iran_seismicity_usgs" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.11c FONT_ANNOT_PRIMARY 8.5p,Helvetica,black FORMAT_GEO_MAP dddF

  "$GMT" grdimage @earth_relief_02m -R43.0/64.5/24.0/41.0 -JM16c -Cgray -I+d+nt0.5 -Bxa4f2 -Bya4f2 -BWSne
  "$GMT" coast -Dh -S#e0f2fe -W1/0.45p,#0284c7 -N1/0.6p,#64748b,--

  # Subtle GEM fault traces beneath seismicity
  "$GMT" plot "${PROC}/faults/iran_gem_reverse_thrust_unoriented.gmt" -W0.45p,#334155@40
  "$GMT" plot "${PROC}/faults/iran_gem_dextral.gmt" -W0.45p,#334155@40
  "$GMT" plot "${PROC}/faults/iran_gem_sinistral.gmt" -W0.45p,#334155@40

  # Perceptually uniform depth CPT (Crameri batlow reversed: shallow warm -> deep dark)
  "$GMT" makecpt -Cbatlow -T0/100/5 -I -Z -H > depth.cpt
  "$GMT" plot eq_m4.xyzc -Sc -Cdepth.cpt -W0.15p,#0f172a@50 -t12

  # Highlight 6 landmark destructive earthquakes with gold stars
  "$GMT" plot major_eqs.txt -Sa0.42c -G#facc15 -W0.7p,#0f172a

  "$GMT" colorbar -DJBC+w12.5c/0.35c+o0c/0.85c+h+e -Cdepth.cpt -Bxa20f10

  "$FA" place "اطلس لرزه‌خیزی دستگاهی ایران و غرب آسیا (۱۹۷۰ تا ۲۰۲۶ — کاتالوگ USGS)" \
    --anchor TC --outside --justify BC --offset 0c/0.78c \
    --font "Vazirmatn Bold 13" --color "#0f172a" --gmt "$GMT"
  "$FA" place "تعداد ۹٬۲۷۰ زمین‌لرزه با بزرگای ۴ به بالا (۹۳ رویداد M≥6) | شیب گوتنبرگ–ریشتر: b = 1.13 (برای Mc = 4.5)" \
    --anchor TC --outside --justify BC --offset 0c/0.22c \
    --font "Estedad Medium 8" --color "#475569" --gmt "$GMT"
  "$FA" place "عمق کانونی زمین‌لرزه (کیلومتر — یادآوری: عمق ۱۰ و ۳۳ کیلومتر در برخی رویدادهای دوردست ثابت شده است)" \
    --anchor BC --outside --justify TC --offset 0c/1.75c \
    --font "Vazirmatn Regular 8.8" --color "#0f172a" --gmt "$GMT"

  # Landmark event labels
  "$FA" place "سرپل ذهاب ۱۳۹۶ (M7.3)" --lon 45.2 --lat 33.8 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "منجیل–رودبار ۱۳۶۹ (M7.4)" --lon 50.8 --lat 37.8 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "طبس ۱۳۵۷ (M7.4)" --lon 55.6 --lat 33.6 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "بم ۱۳۸۲ (M6.6)" --lon 57.6 --lat 28.1 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "زیرکوه ۱۳۷۶ (M7.3)" --lon 61.5 --lat 34.4 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
  "$FA" place "سراوان ۱۳۹۲ (M7.7، عمق ۸۰km)" --lon 61.6 --lat 26.8 --font "Vazirmatn Bold 7.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig05_iran_seismicity_usgs.png"
