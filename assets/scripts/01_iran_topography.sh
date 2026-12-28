#!/usr/bin/env bash
# End-to-end validation of GMT 6.8.0 + Pango/HarfBuzz/Cairo Persian vector cartography
set -euo pipefail

source /raid2-gpu2/maref/Thesis_final_project/gmt-persian/activate_gmt_persian.sh
OUTDIR="/raid2-gpu2/maref/Thesis_final_project/gmt-persian/examples"
mkdir -p "$OUTDIR"
cd "$OUTDIR"

GMT="$GMT_BIN"
FA="/raid2-gpu2/maref/Thesis_final_project/gmt-persian/scripts/gmt_persian.py"

# 1) Render a publication-quality Persian Topographic Map of Iran (PNG + Vector PDF)
cat > cities_iran.txt <<'EOF'
51.3890 35.6892
46.2919 38.0962
59.6062 36.2972
51.6660 32.6539
52.5311 29.5918
49.5832 37.2808
57.0834 30.2839
56.2666 27.1832
48.6706 31.3183
EOF

cat > damavand.txt <<'EOF'
52.1094 35.9519
EOF

cat > legend_iran.json <<'EOF'
[
  {"label": "پایتخت (تهران)", "type": "square", "color": "#dc2626", "stroke": "#111827"},
  {"label": "مراکز استان‌ها", "type": "circle", "color": "#f59e0b", "stroke": "#111827", "size": 3.8},
  {"label": "قله دماوند (۵۶۱۰ متر)", "type": "triangle", "color": "#7c3aed", "stroke": "#ffffff", "size": 4.8},
  {"label": "مرزهای بین‌المللی", "type": "dashed", "color": "#334155", "width": 1.4},
  {"label": "خط ساحلی و دریاچه‌ها", "type": "line", "color": "#0369a1", "width": 1.3}
]
EOF

"$GMT" begin iran_persian_demo png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy
  "$GMT" set MAP_FRAME_WIDTH 0.12c
  "$GMT" set FONT_ANNOT_PRIMARY 8.5p,Helvetica,black
  "$GMT" set FORMAT_GEO_MAP dddF

  # Topographic & bathymetric base map with illumination (2 arc-min for crisp relief)
  "$GMT" grdimage @earth_relief_02m -R43.5/64.0/24.5/40.5 -JM16c -Coleron -I+d -Bxa4f2 -Bya4f2 -BWSne

  # Coastlines, lakes, and international borders
  "$GMT" coast -Dh -W1/0.6p,3/105/161 -W2/0.5p,3/105/161 -N1/0.9p,51/65/85,-- -S204/232/248@35

  # Cities & Tehran square & Damavand triangle
  "$GMT" plot cities_iran.txt -Sc0.20c -G#f59e0b -W0.6p,#111827
  echo "51.3890 35.6892" | "$GMT" plot -Ss0.28c -G#dc2626 -W0.8p,#111827
  "$GMT" plot damavand.txt -St0.34c -G#7c3aed -W0.7p,white

  # Colorbar (numeric scale in GMT, Persian title via Pango-Cairo vector EPS)
  "$GMT" colorbar -DJBC+w12.5c/0.35c+o0c/0.85c+h+e -Bxa1000f500

  # Persian Title & Subtitle above map
  "$FA" place "نقشه توپوگرافی فلات ایران — استاندارد نگارش فارسی در GMT 6.8" \
    --anchor TC --outside --justify BC --offset 0c/0.85c \
    --font "Vazirmatn Bold 13" --color "#0f172a" --align center --gmt "$GMT"

  "$FA" place "پروژه‌های پایاسار (PayaSAR)، طنین و ژرفا  |  تولید خودکار برداری با Pango + HarfBuzz + Cairo" \
    --anchor TC --outside --justify BC --offset 0c/0.25c \
    --font "Estedad Medium 8.5" --color "#475569" --align center --gmt "$GMT"

  # Colorbar Persian label
  "$FA" place "ارتفاع توپوگرافی و ژرفای بستر دریا (متر)" \
    --anchor BC --outside --justify TC --offset 0c/1.75c \
    --font "Vazirmatn Regular 9.5" --color "#0f172a" --align center --gmt "$GMT"

  # Persian city labels with crisp white halo (deconflicted placements)
  "$FA" place "تهران" --lon 51.25 --lat 35.12 --font "Vazirmatn Bold 9.5" --color "#991b1b" --halo-color white --halo-width 2.6 --gmt "$GMT"
  "$FA" place "تبریز" --lon 46.29 --lat 38.58 --font "Vazirmatn Medium 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "مشهد" --lon 59.61 --lat 36.80 --font "Vazirmatn Medium 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "اصفهان" --lon 52.35 --lat 32.72 --font "Vazirmatn Medium 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "شیراز" --lon 52.53 --lat 29.05 --font "Vazirmatn Medium 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "رشت" --lon 49.00 --lat 37.65 --font "Vazirmatn Medium 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "کرمان" --lon 57.08 --lat 30.80 --font "Vazirmatn Medium 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "بندرعباس" --lon 56.27 --lat 27.72 --font "Vazirmatn Medium 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "اهواز" --lon 48.67 --lat 31.82 --font "Vazirmatn Medium 8" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"

  # Major physical features (with ZWNJ نیم‌فاصله & rotation)
  "$FA" place "قله دماوند (۵۶۱۰ متر)" --lon 54.65 --lat 36.28 --font "Estedad Bold 7.5" --color "#5b21b6" --bg "#ffffffd8" --border "#7c3aed" --border-width 0.55 --pad-x 3 --pad-y 2 --gmt "$GMT"
  "$FA" place "رشته‌کوه زاگرس" --lon 49.05 --lat 33.45 --angle -42 --font "Estedad Bold 8.5" --color "#3f2e1d" --halo-color "#ffffffdc" --halo-width 2.2 --gmt "$GMT"
  "$FA" place "دریای خزر" --lon 51.5 --lat 38.6 --font "Vazirmatn Bold 10.5" --color "#0c4a6e" --halo-color "#ffffffcc" --halo-width 2.2 --gmt "$GMT"
  "$FA" place "خلیج فارس" --lon 52.55 --lat 26.55 --angle -25 --font "Vazirmatn Bold 9.5" --color "#0c4a6e" --halo-color "#ffffffcc" --halo-width 2.2 --gmt "$GMT"
  "$FA" place "دریای عمان" --lon 59.5 --lat 25.05 --font "Vazirmatn Bold 9.5" --color "#0c4a6e" --halo-color "#ffffffcc" --halo-width 2.2 --gmt "$GMT"
  "$FA" place "دریاچه ارومیه" --lon 45.2 --lat 37.1 --font "Estedad Medium 7.5" --color "#0369a1" --halo-color white --halo-width 1.8 --gmt "$GMT"

  # Compact RTL Persian Legend Box
  "$FA" legend --spec legend_iran.json --title "راهنمای نقشه" \
    --font "Estedad Regular 7.5" --title-font "Vazirmatn Bold 8.5" \
    --place --anchor BL --justify BL --offset 0.22c/0.22c --gmt "$GMT"
"$GMT" end

# 2) Render 3 real GMT 6.8 example figures for the Persian gmt-examples website
"$GMT" grdmath -R-15/15/-15/15 -I0.3 X Y HYPOT DUP 2 MUL PI MUL 8 DIV COS EXCH NEG 10 DIV EXP MUL 0.001 SUB = surface_demo.nc
"$GMT" begin ex_grdview_surface png E220
  "$GMT" grdview surface_demo.nc -Ba5f1 -Bza5f1 -JX10c -JZ2.4c -Qs -Croma -p135/30 -I+a45
  "$FA" place "نمایش سه‌بعدی سطح با ماژول grdview" --anchor TC --outside --justify BC --offset 0c/0.35c --font "Vazirmatn Bold 11" --color "#0f172a" --gmt "$GMT"
"$GMT" end

"$GMT" begin ex_coastlines_iran png E220
  "$GMT" coast -R43.5/64/24.5/40.5 -JM12c -Bafg -G#e2e8f0 -S#bae6fd -W1/0.6p,#0369a1 -N1/0.8p,#475569,-- -Dh
  "$FA" place "خطوط ساحلی و مرزهای ایران (ماژول coast)" --anchor TC --outside --justify BC --offset 0c/0.30c --font "Vazirmatn Bold 11" --color "#0f172a" --gmt "$GMT"
"$GMT" end

"$GMT" begin ex_pen_styles png E220
  "$GMT" basemap -R0/10/0/4.2 -JX11c/4.6c -B0 --MAP_FRAME_PEN=1p,#334155
  printf "0.8 3.6\n9.2 3.6\n" > line_tmp.txt
  "$GMT" plot line_tmp.txt -W1.5p,#0f172a
  "$GMT" plot line_tmp.txt -Y-0.75c -W1.5p,#dc2626,-
  "$GMT" plot line_tmp.txt -Y-0.75c -W1.5p,#2563eb,.
  "$GMT" plot line_tmp.txt -Y-0.75c -W1.8p,#059669,-.
  "$GMT" plot line_tmp.txt -Y-0.75c -W2.2p,#d97706,6_3_2_3:0p
  "$GMT" plot line_tmp.txt -Y-0.75c -W4.5p,#1e293b
  "$GMT" plot line_tmp.txt -W1.8p,#f8fafc,-
"$GMT" end

rm -f surface_demo.nc line_tmp.txt cities_iran.txt damavand.txt legend_iran.json
ls -lh "$OUTDIR"
