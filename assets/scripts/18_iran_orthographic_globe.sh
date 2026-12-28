#!/usr/bin/env bash
# Example 18: 3D Orthographic Globe View Centered on the Iranian Plateau & Alpine-Himalayan Belt
# Pure Persian cartography — PB2002 plate boundaries + global relief.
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

"$GMT" begin "${OUT}/fig18_iran_orthographic_globe" png,pdf E300
  "$GMT" grdimage @earth_relief_05m -Rg -JG53/32/15c -Coleron -I+d -Bg15
  "$GMT" coast -Dc -W0.35p,#1e293b@45 -N1/0.25p,#475569@50
  "$GMT" plot pb2002.gmt -W1.4p,#dc2626
  # Highlight Iran outline subtly
  "$GMT" coast -EIR+p1.1p,#facc15 -Dc

  "$FA" place "جایگاه فلات ایران در کمربند کوهزایی آلپ–هیمالیا (نمای کروی زمین)" \
    --anchor TC --outside --justify BC --offset 0c/0.55c \
    --font "Estedad Bold 12.5" --color "#0f172a" --gmt "$GMT"
  "$FA" place "برخورد صفحات عربستان، هند و آفریقا با صفحه اوراسیا (خطوط قرمز: مرز صفحات تکتونیکی)" \
    --anchor TC --outside --justify BC --offset 0c/0.14c \
    --font "Vazirmatn Medium 8.2" --color "#475569" --gmt "$GMT"

  "$FA" place "صفحه اوراسیا" --lon 62 --lat 56 --font "Estedad Bold 9.5" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "فلات ایران" --lon 54 --lat 33 --font "Vazirmatn Bold 8.5" --color "#7f1d1d" --bg "#ffffffdd" --border "#facc15" --border-width 0.7 --pad-x 3 --pad-y 1.2 --gmt "$GMT"
  "$FA" place "صفحه عربستان" --lon 44 --lat 22 --font "Estedad Bold 8.5" --color "#0f172a" --halo-color white --halo-width 1.8 --gmt "$GMT"
  "$FA" place "صفحه هند" --lon 77 --lat 19 --font "Estedad Bold 8.8" --color "#0f172a" --halo-color white --halo-width 1.8 --gmt "$GMT"
  "$FA" place "صفحه آفریقا" --lon 24 --lat 10 --font "Estedad Bold 9" --color "#0f172a" --halo-color white --halo-width 2.0 --gmt "$GMT"
  "$FA" place "اقیانوس هند" --lon 66 --lat -6 --font "Estedad Bold 8.5" --color "#0c4a6e" --halo-color "#e0f2fe" --halo-width 1.8 --gmt "$GMT"
"$GMT" end
echo "Generated ${OUT}/fig18_iran_orthographic_globe.png"
