#!/usr/bin/env bash
# Example 08: Earthquake Focal Mechanisms of Iran & Western Asia (Real USGS ComCat / Global CMT Solutions)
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

"$GMT" begin "${OUT}/fig08_iran_focal_mechanisms" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.11c FONT_ANNOT_PRIMARY 8.5p,Helvetica,black FORMAT_GEO_MAP dddF

  "$GMT" grdimage @earth_relief_02m -R43.0/64.5/24.0/41.0 -JM16c -Cgray -I+d+nt0.5 -Bxa4f2 -Bya4f2 -BWSne
  "$GMT" coast -Dh -S#e0f2fe -W1/0.45p,#0284c7 -N1/0.6p,#64748b,--

  "$GMT" plot "${PROC}/faults/iran_gem_reverse_thrust_unoriented.gmt" -W0.5p,#64748b@40
  "$GMT" plot "${PROC}/faults/iran_gem_dextral.gmt" -W0.5p,#64748b@40
  "$GMT" plot "${PROC}/faults/iran_gem_sinistral.gmt" -W0.5p,#64748b@40

  # Color focal mechanism compressional quadrants by centroid depth (Crameri batlow reversed)
  "$GMT" makecpt -Cbatlow -T0/80/5 -I -Z -H > depth_meca.cpt
  # Aki & Richards convention (-Sa): omit column 10 (event_id) so labels do not clutter beachballs
  awk '!/^#/{print $1,$2,$3,$4,$5,$6,$7,$8,$9}' "${PROC}/earthquakes/iran_meca_aki_m55.txt" \
    | "$GMT" meca -Sa0.52c -Zdepth_meca.cpt -W0.35p,#0f172a -L0.35p,#0f172a

  "$GMT" colorbar -DJBC+w12.5c/0.35c+o0c/0.85c+h+e -Cdepth_meca.cpt -Bxa10f5

  "$FA" place "نقشه سازوکارهای کانونی زمین‌لرزه‌های شاخص ایران و غرب آسیا (Mw ≥ 5.5)" \
    --anchor TC --outside --justify BC --offset 0c/0.78c \
    --font "Vazirmatn Bold 13" --color "#0f172a" --gmt "$GMT"
  "$FA" place "۱۲۱ سازوکار کانونی واقعی از تانسورهای گشتاور USGS ComCat و Global CMT (رسم با ماژول gmt meca -Sa)" \
    --anchor TC --outside --justify BC --offset 0c/0.22c \
    --font "Estedad Medium 8" --color "#475569" --gmt "$GMT"
  "$FA" place "عمق مرکزوار تانسور گشتاور (کیلومتر) — اندازه توپ ساحلی متناسب با بزرگای گشتاوری Mw" \
    --anchor BC --outside --justify TC --offset 0c/1.75c \
    --font "Vazirmatn Regular 8.8" --color "#0f172a" --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig08_iran_focal_mechanisms.png"
