#!/usr/bin/env bash
# Example 14: Azimuthal Equidistant Teleseismic Distance Map Centered on Tehran
# Clean-room Iranian adaptation — pure Persian typography, 30°/60°/90° distance rings & PB2002 plates.
set -euo pipefail

GMT="${GMT_BIN:-gmt}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${GMT_FARSI_REPO:-$(cd "${SCRIPT_DIR}/../.." && pwd)}"
DATA="${GMT_FARSI_DATA_DIR:-${HOME}/GMT-Farsi-Data}"
FA="${REPO}/scripts/gmt_persian.py"
OUT="${REPO}/docs/assets/figures"
mkdir -p "$OUT"
export GS_FONTPATH="${HOME}/.local/share/fonts/persian"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

# Convert PB2002 GeoJSON plate boundaries to GMT multisegment once
python3 - <<'PY'
import json
gj = json.load(open(__import__("os").path.expanduser(__import__("os").environ.get("GMT_FARSI_DATA_DIR", "~/GMT-Farsi-Data")) + "/gem_faults/PB2002_boundaries.json"))
with open("pb2002.gmt", "w") as f:
    for ft in gj["features"]:
        g = ft["geometry"]
        lines = [g["coordinates"]] if g["type"] == "LineString" else g["coordinates"]
        for ln in lines:
            f.write(">\n")
            for x, y in ln:
                f.write(f"{x:.3f} {y:.3f}\n")
PY

"$GMT" begin "${OUT}/fig14_tehran_azimuthal_equidistant" png,pdf E300
  "$GMT" set MAP_FRAME_TYPE plain MAP_FRAME_PEN 0.8p,#1e293b

  # Global Azimuthal Equidistant projection centered on Tehran (51.39E, 35.69N) out to 105 deg
  "$GMT" coast -Rg -JE51.39/35.69/105/15c -G#e2e8f0 -S#dbeafe -W0.35p,#64748b -N1/0.25p,#94a3b8 -B0 -Di

  # Global plate boundaries (PB2002)
  "$GMT" plot pb2002.gmt -W0.9p,#b91c1c@25

  # Concentric teleseismic distance rings from Tehran: 30°, 60°, 90° (3335, 6671, 10007 km)
  for deg_km in "3335.8" "6671.7" "10007.5"; do
    printf "51.39 35.69 %sk\n" "$(awk -v d="$deg_km" 'BEGIN{printf "%.1f", d*2}')" | "$GMT" plot -SE- -W0.9p,#0f766e,--
  done

  # Tehran seismic center star
  echo "51.39 35.69" | "$GMT" plot -Sa0.42c -G#dc2626 -W0.7p,white

  # Pure Persian Labels
  "$FA" place "نقشه هم‌فاصله لرزه‌ای با مرکزیت تهران (فواصل دوردست تا ۱۰۵ درجه)" \
    --anchor TC --outside --justify BC --offset 0c/0.55c \
    --font "Estedad Bold 12.5" --color "#0f172a" --gmt "$GMT"
  "$FA" place "دایره‌های هم‌مرکز به فواصل ۳۰°، ۶۰° و ۹۰° از تهران همراه با مرز صفحات تکتونیکی جهانی" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.2" --color "#475569" --gmt "$GMT"

  "$FA" place "تهران" --lon 51.39 --lat 30.8 --font "Vazirmatn Bold 8.5" --color "#991b1b" --halo-color white --halo-width 2.2 --gmt "$GMT"
  "$FA" place "°۳۰" --lon 51.39 --lat 65.5 --font "Vazirmatn Bold 8" --color "#0f766e" --bg "#ffffffdd" --border "#0f766e" --border-width 0.4 --pad-x 2.5 --pad-y 1 --gmt "$GMT"
  "$FA" place "°۶۰" --lon 51.39 --lat 85.0 --font "Vazirmatn Bold 8" --color "#0f766e" --bg "#ffffffdd" --border "#0f766e" --border-width 0.4 --pad-x 2.5 --pad-y 1 --gmt "$GMT"
  "$FA" place "°۹۰" --lon 141.0 --lat 55.0 --font "Vazirmatn Bold 8" --color "#0f766e" --bg "#ffffffdd" --border "#0f766e" --border-width 0.4 --pad-x 2.5 --pad-y 1 --gmt "$GMT"
  "$FA" place "اقیانوس هند" --lon 72.0 --lat -15.0 --font "Estedad Bold 8.5" --color "#1e4e79" --halo-color "#dbeafe" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "اقیانوس اطلس" --lon -25.0 --lat 28.0 --font "Estedad Bold 8.5" --color "#1e4e79" --halo-color "#dbeafe" --halo-width 1.6 --gmt "$GMT"
  "$FA" place "حاشیه آرام غربی" --lon 135.0 --lat 26.0 --font "Estedad Bold 8" --color "#991b1b" --halo-color white --halo-width 1.8 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig14_tehran_azimuthal_equidistant.png"
