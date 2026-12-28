#!/usr/bin/env bash
# Example 04: 3D Zagros Terrain & Draped Real GEM Active Faults
# Inspired by GMT-China ex029 concept, independently implemented for the Zagros
# Fold-and-Thrust Belt using @earth_relief_01m, grdtrack, grdview, and plot3d.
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

REGION="45.0/54.5/28.0/35.5"

# 1) Cut regional 1-arcmin relief grid for Zagros
"$GMT" grdcut @earth_relief_01m -R${REGION} -Gzagros_dem.nc

# 2) Drape real GEM reverse & dextral fault traces onto the 3D DEM (+35 m vertical offset so lines sit cleanly on terrain)
"$GMT" grdtrack "${PROC}/faults/zagros_gem_reverse_thrust_unoriented.gmt" -Gzagros_dem.nc -sa \
  | awk '/^>/{print; next} NF>=3{print $1, $2, $3+45}' > zagros_rev_3d.txt
"$GMT" grdtrack "${PROC}/faults/zagros_gem_dextral.gmt" -Gzagros_dem.nc -sa \
  | awk '/^>/{print; next} NF>=3{print $1, $2, $3+55}' > zagros_dex_3d.txt

cat > legend_z3d.json <<'EOF'
[
  {"label": "گسل‌های راندگی زاگرس (GEM روی DEM)", "type": "line", "color": "#dc2626", "width": 1.8},
  {"label": "گسل‌های امتدادلغز راست‌بر (جوان اصلی و کازرون)", "type": "line", "color": "#1d4ed8", "width": 1.8}
]
EOF

"$GMT" begin "${OUT}/fig04_zagros_3d_terrain_faults" png,pdf E300
  "$GMT" set FONT_ANNOT_PRIMARY 8p,Helvetica,black FONT_LABEL 9p,Helvetica,black

  "$GMT" makecpt -Coleron -T-1000/4500/250 -Z -H > zagros_oleron.cpt
  # 3D illuminated topography with explicit Crameri oleron CPT
  "$GMT" grdview zagros_dem.nc -R${REGION}/-500/4600 -JM14c -JZ2.6c \
    -Czagros_oleron.cpt -Qs -I+a315+nt0.8 -N-500+g#cbd5e1 -Wf0.5p,#475569 \
    -Bxa2f1 -Bya2f1 -Bza2000f1000+l"Elevation (m)" -BWSneZ -p152/28

  # Overlay 3D-draped real GEM faults
  "$GMT" plot3d zagros_rev_3d.txt -R${REGION}/-500/4600 -JM14c -JZ2.6c -W1.2p,#dc2626 -p152/28
  "$GMT" plot3d zagros_dex_3d.txt -R${REGION}/-500/4600 -JM14c -JZ2.6c -W1.5p,#1d4ed8 -p152/28

  "$GMT" colorbar -DJBC+w10c/0.32c+o0c/0.75c+h+e -Czagros_oleron.cpt -Bxa1000f500

  "$FA" place "نمای سه‌بعدی توپوگرافی و گسل‌های فعال کمربند زاگرس (grdview + grdtrack + plot3d)" \
    --anchor TC --outside --justify BC --offset 0c/0.72c \
    --font "Vazirmatn Bold 12" --color "#0f172a" --gmt "$GMT"
  "$FA" place "مدل ارتفاعی SRTM15 (@earth_relief_01m) همراه با گسل‌های راندگی و راست‌بر پایگاه GEM — زاویه دید ۱۵۲° / ارتفاع ۲۸°" \
    --anchor TC --outside --justify BC --offset 0c/0.22c \
    --font "Estedad Medium 8" --color "#475569" --gmt "$GMT"
  "$FA" place "ارتفاع توپوگرافی (متر)" \
    --anchor BC --outside --justify TC --offset 0c/1.55c \
    --font "Vazirmatn Regular 9" --color "#0f172a" --gmt "$GMT"

  "$FA" legend --spec legend_z3d.json --title "لایه‌های گسلی سه‌بعدی" \
    --font "Estedad Regular 7.5" --title-font "Vazirmatn Bold 8.5" \
    --place --anchor TR --justify TR --offset 0.15c/0.15c --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig04_zagros_3d_terrain_faults.png"
