#!/usr/bin/env bash
# Example 11 (Upgraded): Museum-Grade Conic Historical GIS Atlas of Iran
# Achaemenid (500 BCE), Parthian (91 BCE), and Sasanian (546 CE) Empires
# Sourced from Cliopatria v1.1 (Apache-2.0) — pure Persian cartography, Lambert Conformal Conic,
# rivers, Royal Road, historical cities, satrapies/regions, subtle halos, zero clutter.
set -euo pipefail

GMT="${GMT_BIN:-gmt}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${GMT_FARSI_REPO:-$(cd "${SCRIPT_DIR}/../.." && pwd)}"
PROC="${GMT_FARSI_DATA_DIR:-${HOME}/GMT-Farsi-Data}/processed/historical"
FA="${REPO}/scripts/gmt_persian.py"
OUT="${REPO}/docs/assets/figures"
mkdir -p "$OUT"
export GS_FONTPATH="${HOME}/.local/share/fonts/persian"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

# Warm parchment-to-mountain custom hypsometric CPT for classical historical atlas aesthetic
cat > parchment.cpt <<'EOF'
-6000  175/208/228  -1000  202/226/240
-1000  202/226/240      0  222/238/247
    0  236/232/214    400  230/221/193
  400  230/221/193   1200  218/203/168
 1200  218/203/168   2500  198/178/140
 2500  198/178/140   4500  176/154/122
 4500  176/154/122   7000  235/232/228
B 165/198/220
F 245/243/240
N 220/220/220
EOF

# Approximate historical Royal Road (Susa -> Arbela -> Nineveh -> Pteria -> Sardis)
cat > royal_road.xy <<'EOF'
48.25 32.19
45.40 34.30
44.01 36.19
43.15 36.36
40.23 37.91
38.30 38.35
35.50 38.72
33.20 39.85
30.52 39.20
28.04 38.49
EOF

# Major Achaemenid cities: lon lat kind(1=royal capital, 2=satrapy city)
cat > ach_capitals.xy <<'EOF'
52.89 29.93
53.18 30.20
48.25 32.19
48.51 34.80
44.42 32.54
EOF

cat > ach_cities.xy <<'EOF'
28.04 38.49
31.25 29.85
35.20 33.27
36.30 33.51
66.90 36.76
62.19 37.66
66.96 39.65
72.83 33.75
51.43 35.59
EOF

cat > legend_ach.json <<'EOF'
[
  {"label": "گستره قلمرو هخامنشی (حدود ۵۰۰ پ.م.)", "type": "box", "color": "#b4530966", "stroke": "#7c2d12"},
  {"label": "پهنه مرزی تقریبی تاریخی", "type": "dashed", "color": "#7c2d12", "width": 1.3},
  {"label": "راه شاهی هخامنشی (شوش تا سارد)", "type": "line", "color": "#991b1b", "width": 1.4},
  {"label": "پایتخت‌های دوران هخامنشی", "type": "square", "color": "#dc2626", "stroke": "#111827"},
  {"label": "شهرهای مهم ساتراپی‌ها", "type": "circle", "color": "#f59e0b", "stroke": "#111827", "size": 3.0}
]
EOF

# ==============================================================================
# 1) ACHAEMENID EMPIRE (500 BCE — Lambert Conformal Conic, Museum-Grade Atlas)
# ==============================================================================
"$GMT" begin "${OUT}/hist_achaemenid_500bce" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.10c FONT_ANNOT_PRIMARY 7.5p,Helvetica,#334155 FORMAT_GEO_MAP dddF

  # Lambert Conformal Conic centered on Iranian Plateau & Western Asia
  "$GMT" grdimage @earth_relief_02m -R22/76/19/45 -JL48/33/25/40/18c -Cparchment.cpt -I+a315+nt0.85 -Bxa10f5 -Bya5f2.5 -BWSne
  "$GMT" coast -Di -S#cde4f2@25 -W1/0.45p,#3b7ea1 -I1/0.55p,#2b6cb0 -I2/0.35p,#4299e1

  # Translucent warm amber fill + crisp dashed historical frontier
  "$GMT" plot "${PROC}/achaemenid_500bce.gmt" -G#b45309@65 -W1.35p,#7c2d12,5p_2.5p

  # Royal Road (double-styled subtle casing + crimson road)
  "$GMT" plot royal_road.xy -W2.2p,#fef3c7@35
  "$GMT" plot royal_road.xy -W1.1p,#991b1b

  # Cities
  "$GMT" plot ach_cities.xy -Sc0.15c -G#f59e0b -W0.5p,#1e293b
  "$GMT" plot ach_capitals.xy -Ss0.22c -G#dc2626 -W0.65p,#111827

  # Scale bar placed cleanly INSIDE the southern open ocean (Arabian Sea), clear of curved conic border and all labels
  "$GMT" basemap -Lg63.5/20.5+c32+w1000k+f+l"km" --FONT_ANNOT_PRIMARY=6.5p,Helvetica,#1e293b --FONT_LABEL=6.5p,Helvetica,#1e293b

  # Pure Persian Title & Subtitle (refined sizing, zero English clutter)
  "$FA" place "دوران هخامنشی در عصر داریوش بزرگ (حدود ۵۰۰ پیش از میلاد)" \
    --anchor TC --outside --justify BC --offset 0c/0.58c \
    --font "Estedad Bold 13" --color "#1e293b" --gmt "$GMT"
  "$FA" place "پایتخت‌ها، ساتراپی‌های اصلی و مسیر راه شاهی از شوش تا سارد" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.5" --color "#475569" --gmt "$GMT"

  # Royal Capitals (refined, delicate atlas typography)
  "$FA" place "تخت جمشید" --lon 52.20 --lat 29.10 --font "Vazirmatn Bold 5.3" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "پاسارگاد" --lon 54.65 --lat 30.65 --font "Vazirmatn Medium 5.0" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "شوش" --lon 48.20 --lat 31.45 --font "Vazirmatn Bold 5.4" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "هگمتانه" --lon 48.75 --lat 35.45 --font "Vazirmatn Bold 5.3" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "بابل" --lon 43.45 --lat 32.15 --font "Vazirmatn Bold 5.4" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 1.3 --gmt "$GMT"

  # Major Satrapy Cities
  "$FA" place "سارد" --lon 27.45 --lat 39.25 --font "Vazirmatn Medium 5.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "ممفیس" --lon 31.35 --lat 29.05 --font "Vazirmatn Medium 5.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "دمشق" --lon 37.35 --lat 33.45 --font "Vazirmatn Medium 5.1" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "ری" --lon 52.05 --lat 35.85 --font "Vazirmatn Medium 5.1" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "بلخ" --lon 66.90 --lat 36.15 --font "Vazirmatn Medium 5.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "مرو" --lon 62.20 --lat 38.30 --font "Vazirmatn Medium 5.1" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "سمرقند" --lon 67.80 --lat 39.20 --font "Vazirmatn Medium 5.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "تاکسیلا" --lon 72.80 --lat 32.95 --font "Vazirmatn Medium 5.1" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"

  # Satrapies & Historical Regions (deconflicted & refined)
  "$FA" place "پارس" --lon 55.6 --lat 28.1 --font "Estedad Bold 6.5" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "ماد" --lon 47.0 --lat 37.1 --font "Estedad Bold 6.5" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "پارت" --lon 57.5 --lat 36.4 --font "Estedad Bold 6.4" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "باختر" --lon 65.5 --lat 34.2 --font "Estedad Bold 6.4" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "سغد" --lon 64.9 --lat 41.3 --font "Estedad Bold 6.2" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "خوارزم" --lon 59.1 --lat 41.5 --font "Estedad Bold 6.1" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "مکران" --lon 61.5 --lat 27.2 --font "Estedad Bold 6.1" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "ارمنستان" --lon 43.8 --lat 40.2 --font "Estedad Bold 6.1" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "آسیای صغیر" --lon 33.2 --lat 37.3 --font "Estedad Bold 6.1" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "مصر" --lon 30.2 --lat 26.8 --font "Estedad Bold 6.5" --color "#5c2d0c" --halo-color "#fffdf7cc" --halo-width 1.3 --gmt "$GMT"
  "$FA" place "راه شاهی" --lon 36.8 --lat 39.4 --angle -10 --font "Vazirmatn Bold 5.2" --color "#991b1b" --halo-color "#fffdf7" --halo-width 1.2 --gmt "$GMT"

  # Seas (soft deep blue, refined scale)
  "$FA" place "دریای خزر" --lon 51.0 --lat 41.2 --font "Estedad Bold 6.3" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "خلیج فارس" --lon 51.8 --lat 26.4 --angle -25 --font "Estedad Bold 5.9" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "دریای عمان" --lon 61.5 --lat 23.2 --font "Estedad Bold 6.0" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "دریای مدیترانه" --lon 27.0 --lat 33.8 --font "Estedad Bold 6.1" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "دریای سیاه" --lon 34.5 --lat 43.2 --font "Estedad Bold 6.0" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"
  "$FA" place "دریای سرخ" --lon 37.8 --lat 23.0 --angle -55 --font "Estedad Bold 5.8" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.2 --gmt "$GMT"

  # Legend placed cleanly OUTSIDE bottom-center below frame so 100% of map is unobstructed
  "$FA" legend --spec legend_ach.json --title "راهنمای نقشه" \
    --font "Vazirmatn Regular 5.6" --title-font "Estedad Bold 6.6" \
    --pad 5.5 --row-gap 3.0 --swatch-w 16 \
    --bg "#fffdf7" --border "#78716c" \
    --place --anchor BC --outside --justify TC --offset 0c/0.65c --gmt "$GMT"
"$GMT" end
echo "Generated museum-grade ${OUT}/hist_achaemenid_500bce.png"

# ==============================================================================
# 2) PARTHIAN EMPIRE (91 BCE — Conic Atlas Quality)
# ==============================================================================
cat > parth_cities.xy <<'EOF'
44.58 33.09
58.20 37.97
54.35 35.95
48.51 34.80
51.43 35.59
62.19 37.66
52.89 29.93
EOF

cat > legend_parth.json <<'EOF'
[
  {"label": "قلمرو دوران اشکانی (۹۱ پ.م.)", "type": "box", "color": "#0f766e66", "stroke": "#134e4a"},
  {"label": "پهنه مرزی تقریبی تاریخی", "type": "dashed", "color": "#134e4a", "width": 1.3},
  {"label": "پایتخت (تیسفون)", "type": "square", "color": "#dc2626", "stroke": "#111827"},
  {"label": "مراکز و شهرهای کلیدی", "type": "circle", "color": "#f59e0b", "stroke": "#111827", "size": 3.0}
]
EOF

"$GMT" begin "${OUT}/hist_parthian_100bce" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.10c FONT_ANNOT_PRIMARY 7.5p,Helvetica,#334155 FORMAT_GEO_MAP dddF
  "$GMT" grdimage @earth_relief_02m -R34/72/22/44 -JL53/33/26/40/17c -Cparchment.cpt -I+a315+nt0.85 -Bxa8f4 -Bya4f2 -BWSne
  "$GMT" coast -Di -S#cde4f2@25 -W1/0.45p,#3b7ea1 -I1/0.55p,#2b6cb0 -I2/0.35p,#4299e1
  "$GMT" plot "${PROC}/parthian_100bce.gmt" -G#0f766e@65 -W1.35p,#134e4a,5p_2.5p
  "$GMT" plot parth_cities.xy -Sc0.16c -G#f59e0b -W0.5p,#1e293b
  echo "44.58 33.09" | "$GMT" plot -Ss0.23c -G#dc2626 -W0.65p,#111827
  "$GMT" basemap -LjBR+c32+w800k+f+o0.45c/0.45c+l"km" --FONT_ANNOT_PRIMARY=7p,Helvetica,#1e293b --FONT_LABEL=7p,Helvetica,#1e293b

  "$FA" place "دوران اشکانی (پارت‌ها — برش مستند ۹۱ پیش از میلاد)" \
    --anchor TC --outside --justify BC --offset 0c/0.56c \
    --font "Estedad Bold 13" --color "#1e293b" --gmt "$GMT"
  "$FA" place "گستره قلمرو اشکانیان در دوران مهرداد دوم، پایتخت‌ها و شهرهای مسیر جاده ابریشم" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.4" --color "#475569" --gmt "$GMT"

  "$FA" place "تیسفون" --lon 44.58 --lat 32.35 --font "Vazirmatn Bold 7.8" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 2.0 --gmt "$GMT"
  "$FA" place "نسا" --lon 58.20 --lat 38.65 --font "Vazirmatn Bold 7.4" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "صددروازه" --lon 54.35 --lat 36.60 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "هگمتانه" --lon 48.51 --lat 35.45 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "ری" --lon 51.43 --lat 35.05 --font "Vazirmatn Medium 7.0" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "مرو" --lon 62.19 --lat 38.30 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "استخر" --lon 52.89 --lat 29.25 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "پارت" --lon 57.5 --lat 35.4 --font "Estedad Bold 8.8" --color "#134e4a" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "پارس" --lon 54.0 --lat 28.2 --font "Estedad Bold 8.8" --color "#134e4a" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "دریای خزر" --lon 51.0 --lat 40.5 --font "Estedad Bold 8.5" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "خلیج فارس" --lon 51.8 --lat 26.5 --angle -25 --font "Estedad Bold 8" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "دریای عمان" --lon 60.5 --lat 23.6 --font "Estedad Bold 8" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"

  "$FA" legend --spec legend_parth.json --title "راهنمای نقشه" \
    --font "Vazirmatn Regular 6.8" --title-font "Estedad Bold 7.8" \
    --bg "#fffdf7eb" --border "#78716c" \
    --place --anchor BL --justify BL --offset 0.22c/0.22c --gmt "$GMT"
"$GMT" end
echo "Generated museum-grade ${OUT}/hist_parthian_100bce.png"

# ==============================================================================
# 3) SASANIAN EMPIRE (546 CE — Conic Atlas Quality)
# ==============================================================================
cat > sas_cities.xy <<'EOF'
44.58 33.09
52.91 29.98
51.57 29.78
48.52 32.28
58.80 36.21
62.19 37.66
51.43 35.59
46.29 38.08
EOF

cat > legend_sas.json <<'EOF'
[
  {"label": "قلمرو دوران ساسانی (۵۴۶ میلادی)", "type": "box", "color": "#6d28d966", "stroke": "#4c1d95"},
  {"label": "پهنه مرزی تقریبی تاریخی", "type": "dashed", "color": "#4c1d95", "width": 1.3},
  {"label": "پایتخت (تیسفون)", "type": "square", "color": "#dc2626", "stroke": "#111827"},
  {"label": "شهرهای مهم ایران‌شهر", "type": "circle", "color": "#f59e0b", "stroke": "#111827", "size": 3.0}
]
EOF

"$GMT" begin "${OUT}/hist_sasanian_550ce" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.10c FONT_ANNOT_PRIMARY 7.5p,Helvetica,#334155 FORMAT_GEO_MAP dddF
  "$GMT" grdimage @earth_relief_02m -R32/72/21/45 -JL52/33/26/40/17c -Cparchment.cpt -I+a315+nt0.85 -Bxa8f4 -Bya4f2 -BWSne
  "$GMT" coast -Di -S#cde4f2@25 -W1/0.45p,#3b7ea1 -I1/0.55p,#2b6cb0 -I2/0.35p,#4299e1
  "$GMT" plot "${PROC}/sasanian_550ce.gmt" -G#6d28d9@68 -W1.35p,#4c1d95,5p_2.5p
  "$GMT" plot sas_cities.xy -Sc0.16c -G#f59e0b -W0.5p,#1e293b
  echo "44.58 33.09" | "$GMT" plot -Ss0.23c -G#dc2626 -W0.65p,#111827
  "$GMT" basemap -LjBR+c32+w800k+f+o0.45c/0.45c+l"km" --FONT_ANNOT_PRIMARY=7p,Helvetica,#1e293b --FONT_LABEL=7p,Helvetica,#1e293b

  "$FA" place "دوران ساسانی (ایران‌شهر — عصر خسرو انوشیروان، ۵۴۶ میلادی)" \
    --anchor TC --outside --justify BC --offset 0c/0.56c \
    --font "Estedad Bold 13" --color "#1e293b" --gmt "$GMT"
  "$FA" place "گستره ایران‌شهر، پایتخت تیسفون و شهرهای شاخص پارس، خوزستان و خراسان" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.4" --color "#475569" --gmt "$GMT"

  "$FA" place "تیسفون" --lon 44.58 --lat 32.30 --font "Vazirmatn Bold 7.8" --color "#7f1d1d" --halo-color "#fffdf7" --halo-width 2.0 --gmt "$GMT"
  "$FA" place "گندی‌شاپور" --lon 48.52 --lat 31.65 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "بیشاپور" --lon 50.80 --lat 29.50 --font "Vazirmatn Medium 7.0" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "استخر" --lon 53.65 --lat 30.25 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "ری" --lon 51.43 --lat 35.10 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "نیشابور" --lon 58.80 --lat 35.60 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "مرو" --lon 62.19 --lat 38.30 --font "Vazirmatn Medium 7.2" --color "#1e293b" --halo-color "#fffdf7" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "آذربایجان" --lon 46.2 --lat 38.7 --font "Estedad Bold 8.2" --color "#4c1d95" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "خراسان" --lon 59.5 --lat 33.8 --font "Estedad Bold 8.8" --color "#4c1d95" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "پارس" --lon 53.8 --lat 28.1 --font "Estedad Bold 8.8" --color "#4c1d95" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "امپراتوری بیزانس" --lon 35.5 --lat 39.2 --font "Estedad Bold 8.2" --color "#64748b" --halo-color "#fffdf7cc" --halo-width 1.8 --gmt "$GMT"
  "$FA" place "دریای خزر" --lon 51.0 --lat 40.8 --font "Estedad Bold 8.5" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "خلیج فارس" --lon 51.8 --lat 26.4 --angle -25 --font "Estedad Bold 8" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "دریای عمان" --lon 60.5 --lat 23.4 --font "Estedad Bold 8" --color "#1e4e79" --halo-color "#e6f2fa" --halo-width 1.6 --gmt "$GMT"

  "$FA" legend --spec legend_sas.json --title "راهنمای نقشه" \
    --font "Vazirmatn Regular 6.8" --title-font "Estedad Bold 7.8" \
    --bg "#fffdf7eb" --border "#78716c" \
    --place --anchor BL --justify BL --offset 0.22c/0.22c --gmt "$GMT"
"$GMT" end
echo "Generated museum-grade ${OUT}/hist_sasanian_550ce.png"
