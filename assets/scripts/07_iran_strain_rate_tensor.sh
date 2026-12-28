#!/usr/bin/env bash
# Example 07: Independently Computed Horizontal Crustal Strain-Rate Tensor (UNR MIDAS GNSS)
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

"$GMT" begin "${OUT}/fig07_iran_strain_rate_tensor" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE fancy MAP_FRAME_WIDTH 0.11c FONT_ANNOT_PRIMARY 8.5p,Helvetica,black FORMAT_GEO_MAP dddF

  # Background land/ocean basemap (masked regions with sparse GNSS remain neutral gray!)
  "$GMT" coast -R38.0/64.0/23.0/43.0 -JM16c -Bxa4f2 -Bya4f2 -BWSne -G#e2e8f0 -S#dbeafe -Dh

  # Crameri lajolla perceptually uniform sequential palette for second invariant (0 to 60 nanostrain/yr)
  "$GMT" makecpt -Clajolla -T0/60/5 -Z -H > strain.cpt
  "$GMT" grdimage "${PROC}/strain/second_invariant_nstrain.nc" -Cstrain.cpt -Q -t15

  # Re-overlay crisp coastlines, borders, and GEM active faults
  "$GMT" coast -Dh -W1/0.55p,#0369a1 -N1/0.65p,#334155,--
  "$GMT" plot "${PROC}/faults/iran_gem_reverse_thrust_unoriented.gmt" -W0.5p,#0f172a@50
  "$GMT" plot "${PROC}/faults/iran_gem_dextral.gmt" -W0.5p,#0f172a@50

  # Principal strain-rate axes (blue = extension +, red = shortening -) via GMT velo -Sx
  "$GMT" velo "${PROC}/strain/principal_strain_axes_gmt.txt" -Sx0.015c -A0.12c+p0.7p -G#1d4ed8 -W0.9p,#991b1b

  # Mark actual GNSS station positions used in estimation
  awk '!/^#/{print $1, $2}' "${PROC}/gnss/west_asia_unr_midas_eu.velo" | "$GMT" plot -Sc0.11c -Gwhite -W0.5p,#0f172a

  "$GMT" colorbar -DJBC+w12.5c/0.35c+o0c/0.85c+h+e -Cstrain.cpt -Bxa10f5

  "$FA" place "تانسور نرخ کرنش افقی پوسته و محورهای اصلی کرنش (برآورد مستقل از GNSS پیوسته UNR)" \
    --anchor TC --outside --justify BC --offset 0c/0.78c \
    --font "Vazirmatn Bold 12.2" --color "#0f172a" --gmt "$GMT"
  "$FA" place "روش کمترین مربعات وزن‌دار گوسی (شعاع ۱۸۰ کیلومتر، مختصات متریک کروی) — نواحی با چگالی ایستگاهی ناکافی (W<2.2) ماسک شده‌اند" \
    --anchor TC --outside --justify BC --offset 0c/0.22c \
    --font "Estedad Medium 7.6" --color "#475569" --gmt "$GMT"
  "$FA" place "نامتغیر دوم تانسور نرخ کرنش (نانوکرنش بر سال — nanostrain/yr) | قرمز: کوتاه‌شدگی، آبی: کشش" \
    --anchor BC --outside --justify TC --offset 0c/1.75c \
    --font "Vazirmatn Regular 8.8" --color "#0f172a" --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig07_iran_strain_rate_tensor.png"
