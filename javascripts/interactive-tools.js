// GMT-Farsi Client-Side Scientific Utilities (Region/Command Generator, GNSS Scale Calculator, Historical Timeline)

document.addEventListener("DOMContentLoaded", () => {
  // 1) Interactive GMT Command & Iran Region Generator
  const regionPreset = document.getElementById("gmt-region-preset");
  const projSelect = document.getElementById("gmt-proj-select");
  const cptSelect = document.getElementById("gmt-cpt-select");
  const resSelect = document.getElementById("gmt-res-select");
  const titleInput = document.getElementById("gmt-title-input");
  const cmdOut = document.getElementById("gmt-cmd-output");

  const PRESETS = {
    iran: "43.5/64.0/24.5/40.5",
    zagros: "44.5/57.0/26.5/36.0",
    alborz: "48.5/56.0/35.0/38.5",
    nw_iran: "43.5/49.5/36.0/40.0",
    makran: "56.0/67.0/22.0/29.5",
    kopet_dagh: "55.0/62.0/35.5/39.5",
    lut: "56.0/61.5/28.0/34.5",
    west_asia: "35.0/70.0/20.0/44.0"
  };

  function updateGmtCommand() {
    if (!cmdOut || !regionPreset) return;
    const R = PRESETS[regionPreset.value] || PRESETS.iran;
    const J = projSelect ? projSelect.value : "M15c";
    const C = cptSelect ? cptSelect.value : "oleron";
    const res = resSelect ? resSelect.value : "02m";
    const title = titleInput && titleInput.value.trim()
      ? titleInput.value.trim()
      : "نقشه توپوگرافی ایران — GMT-Farsi";
    cmdOut.textContent = [
      `gmt begin iran_map png,pdf E300`,
      `  gmt grdimage @earth_relief_${res} -R${R} -J${J} -C${C} -I+d -Baf -BWSne`,
      `  gmt coast -Dh -W1/0.6p,#0369a1 -N1/0.8p,#334155,--`,
      `  gmt colorbar -DJBC+w11c/0.35c+o0c/0.8c+h+e -Baf`,
      `  scripts/gmt_persian.py place "${title}" \\`,
      `    --anchor TC --outside --justify BC --offset 0c/0.45c \\`,
      `    --font "Vazirmatn Bold 12" --color "#0f172a"`,
      `gmt end`
    ].join("\n");
  }

  [regionPreset, projSelect, cptSelect, resSelect, titleInput].forEach((el) => {
    if (el) el.addEventListener("input", updateGmtCommand);
    if (el) el.addEventListener("change", updateGmtCommand);
  });
  updateGmtCommand();

  // 2) GNSS Velocity Scale & 95% Confidence Ellipse Calculator
  const vMaxEl = document.getElementById("gnss-vmax");
  const lenCmEl = document.getElementById("gnss-lencm");
  const confEl = document.getElementById("gnss-conf");
  const gnssOut = document.getElementById("gnss-calc-output");

  function updateGnssScale() {
    if (!gnssOut || !vMaxEl || !lenCmEl || !confEl) return;
    const vmax = Math.max(0.1, parseFloat(vMaxEl.value) || 25);
    const lencm = Math.max(0.2, parseFloat(lenCmEl.value) || 1.5);
    const conf = parseFloat(confEl.value) || 0.95;
    const scale = lencm / vmax;
    const chi2_factor = conf >= 0.94 ? 2.4477 : 1.5152;
    gnssOut.textContent = [
      `# GMT velo scale (-Se): ${scale.toFixed(4)} cm per (mm/yr)`,
      `# For ${vmax} mm/yr -> arrow length = ${lencm.toFixed(2)} cm`,
      `# 2D Chi-square ellipse radius factor (p=${conf}): ${chi2_factor.toFixed(4)} sigma`,
      `gmt velo iran_gnss_eu.txt -Se${scale.toFixed(4)}c/${conf}/0 -A0.18c+e+p0.7p,black -G#dc2626 -W0.7p,#991b1b`
    ].join("\n");
  }
  [vMaxEl, lenCmEl, confEl].forEach((el) => {
    if (el) el.addEventListener("input", updateGnssScale);
    if (el) el.addEventListener("change", updateGnssScale);
  });
  updateGnssScale();

  // 3) Historical Timeline Interactive Slider (Cliopatria-sourced verified slices)
  const histSlider = document.getElementById("hist-slider");
  const histTitle = document.getElementById("hist-slice-title");
  const histMeta = document.getElementById("hist-slice-meta");
  const histImg = document.getElementById("hist-slice-img");

  const HIST_SLICES = [
    {
      title: "۵۰۰ پیش از میلاد — شاهنشاهی هخامنشی (دوره داریوش بزرگ)",
      meta: "منبع مرزها: Cliopatria v1.1 (Seshat / Apache-2.0، برش مستند سال ۵۰۰-). مرزهای پیرامونی به عنوان پهنه‌های مرزی تقریبی با خط‌چین ترسیم شده‌اند.",
      img: "../assets/figures/hist_achaemenid_500bce.png"
    },
    {
      title: "۹۱ پیش از میلاد — شاهنشاهی اشکانی (پارت‌ها)",
      meta: "منبع مرزها: Cliopatria v1.1 (Seshat / Apache-2.0، برش مستند سال ۹۱-). پایتخت: تیسفون.",
      img: "../assets/figures/hist_parthian_100bce.png"
    },
    {
      title: "۵۴۶ میلادی — شاهنشاهی ساسانی (عصر خسرو انوشیروان)",
      meta: "منبع مرزها: Cliopatria v1.1 (Seshat / Apache-2.0، برش مستند سال ۵۴۶ میلادی). پایتخت: تیسفون.",
      img: "../assets/figures/hist_sasanian_550ce.png"
    },
    {
      title: "۱۰۹۰ میلادی — امپراتوری سلجوقیان بزرگ (دوره ملکشاه و نظام‌الملک)",
      meta: "منبع مرزها: Cliopatria v1.1 (Seshat / Apache-2.0، برش مستند نزدیک سال ۱۰۹۰ میلادی). یادآوری: پایگاه Cliopatria v1.1 تا سال ۱۴۹۷ میلادی را پوشش می‌دهد.",
      img: "../assets/figures/hist_seljuk_1090ce.png"
    }
  ];

  function updateHistSlice() {
    if (!histSlider || !histTitle || !histMeta || !histImg) return;
    const idx = Math.max(0, Math.min(HIST_SLICES.length - 1, parseInt(histSlider.value, 10) || 0));
    const s = HIST_SLICES[idx];
    histTitle.textContent = s.title;
    histMeta.textContent = s.meta;
    histImg.src = s.img;
    histImg.alt = s.title;
  }
  if (histSlider) {
    histSlider.addEventListener("input", updateHistSlice);
    updateHistSlice();
  }
});
