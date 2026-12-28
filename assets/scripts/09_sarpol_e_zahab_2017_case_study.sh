#!/usr/bin/env bash
# Example 09: 2017 Mw 7.3 Sarpol-e Zahab / Ezgeleh Earthquake Case Study (USGS + GEM + Moment Tensors)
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

REGION="44.7/47.0/33.5/35.7"
awk '!/^#/{s=0.07 * exp(0.42*($4-3.0)); if(s>0.42) s=0.42; print $1, $2, $3, s}' \
  "${PROC}/earthquakes/usgs_sarpol_2017_clean.txt" > sp_eq.xyzc

# Cross-section profile A-A' perpendicular to Zagros strike (SW -> NE across mainshock)
printf "45.0 34.0\n46.7 35.3\n" > profile_aa.xy
awk '!/^#/{print $1, $2, $3, $4}' "${PROC}/earthquakes/usgs_sarpol_2017_clean.txt" \
  | "$GMT" project -C45.0/34.0 -E46.7/35.3 -W-55/55 -Fpz -Q > sp_section_proj.txt

"$GMT" begin "${OUT}/fig09_sarpol_e_zahab_2017" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE plain MAP_FRAME_PEN 0.7p,#0f172a FONT_ANNOT_PRIMARY 8p,Helvetica,black

  "$GMT" subplot begin 2x1 -Fs14.5c/9.5c,4.0c -M0.5c/0.9c
    # Panel A: Map view of mainshock, 202 aftershocks, GEM faults, and real moment tensors
    "$GMT" subplot set 0
    "$GMT" grdimage @earth_relief_01m -R${REGION} -JM14.5c -Coleron -I+d -Bxa0.5f0.25 -Bya0.5f0.25 -BWSne
    "$GMT" coast -Dh -N1/1.0p,#1e293b,--
    "$GMT" plot "${PROC}/faults/zagros_gem_reverse_thrust_unoriented.gmt" -W1.3p,#991b1b
    "$GMT" plot "${PROC}/faults/zagros_gem_dextral.gmt" -W1.3p,#1d4ed8
    "$GMT" plot profile_aa.xy -W1.8p,#facc15
    "$GMT" plot profile_aa.xy -W0.9p,#0f172a,--

    "$GMT" makecpt -Cbatlow -T0/40/2 -I -Z -H > sp_dep.cpt
    "$GMT" plot sp_eq.xyzc -Sc -Csp_dep.cpt -W0.3p,#0f172a
    awk '!/^#/{print $1,$2,$3,$4,$5,$6,$7,$8,$9}' "${PROC}/earthquakes/sarpol_meca_aki.txt" \
      | "$GMT" meca -Sa0.68c -Zsp_dep.cpt -W0.45p,#0f172a -L0.45p,#0f172a

    echo "45.86 34.46" | "$GMT" plot -Ss0.22c -Gwhite -W0.7p,#0f172a
    "$FA" place "سرپل ذهاب" --lon 45.86 --lat 34.26 --font "Vazirmatn Bold 8.5" --color "#0f172a" --halo-color white --halo-width 2.2 --gmt "$GMT"
    "$FA" place "ازگله (رومرکز Mw 7.3)" --lon 46.30 --lat 35.14 --font "Vazirmatn Bold 8" --color "#7f1d1d" --bg "#ffffffdd" --border "#dc2626" --border-width 0.5 --pad-x 2.5 --pad-y 1.5 --gmt "$GMT"
    "$FA" place "A" --ltr --lon 44.92 --lat 33.92 --font "Vazirmatn Bold 9" --color "#0f172a" --bg "#facc15ee" --border "#0f172a" --pad-x 2.5 --pad-y 1 --gmt "$GMT"
    "$FA" place "A'" --ltr --lon 46.78 --lat 35.38 --font "Vazirmatn Bold 9" --color "#0f172a" --bg "#facc15ee" --border "#0f172a" --pad-x 2.5 --pad-y 1 --gmt "$GMT"
    "$FA" place "الف) توالی پسلرزه‌ها، گسل‌های GEM و سازوکارهای کانونی" --anchor TL --justify TL --offset 0.18c/0.18c --font "Vazirmatn Bold 8.5" --color "#0f172a" --bg "#ffffffe6" --border "#334155" --border-width 0.5 --pad-x 4 --pad-y 2 --gmt "$GMT"
    "$FA" place "مطالعه موردی زمین‌لرزه ۲۱ آبان ۱۳۹۶ سرپل ذهاب–ازگله (Mw 7.3 — کاتالوگ USGS و تانسورهای گشتاور)" \
      --anchor TC --outside --justify BC --offset 0c/0.35c \
      --font "Vazirmatn Bold 11.8" --color "#0f172a" --gmt "$GMT"

    "$GMT" colorbar -DJRM+w8.5c/0.3c+o0.45c/0c+e -Csp_dep.cpt -Bxa10f5+l"Depth (km)"

    # Panel B: Fault-normal cross-section A-A' (Distance km vs Depth km)
    "$GMT" subplot set 1
    "$GMT" basemap -R0/215/0/45 -JX14.5c/-4.0c -Bxa50f10+l"Distance along profile A-A' (km)" -Bya10f5+l"Depth (km)" -BWSne
    awk '{m=($3+0>0)?$3:4.0; s=0.07*exp(0.42*(m-3.0)); if(s>0.38) s=0.38; print $1, $2, $2, s}' sp_section_proj.txt \
      | "$GMT" plot -Sc -Csp_dep.cpt -W0.35p,#0f172a
    "$FA" place "ب) نیمرخ عمقی A–A' (عمود بر امتداد زاگرس؛ عرض پنجره ±۵۵ کیلومتر)" --anchor TL --justify TL --offset 0.18c/0.18c --font "Vazirmatn Bold 8" --color "#0f172a" --bg "#ffffffe6" --border "#334155" --border-width 0.5 --pad-x 3.5 --pad-y 1.8 --gmt "$GMT"
  "$GMT" subplot end
"$GMT" end
echo "Generated ${OUT}/fig09_sarpol_e_zahab_2017.png"
