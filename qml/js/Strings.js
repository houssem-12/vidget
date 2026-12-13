.pragma library

var D = {
  ar: {
    app: "فيدجت", tab_dl: "تحميل", tab_q: "التحميلات", tab_set: "الإعدادات",
    quick: "تحميل", paste_hint: "الصق رابط الفيديو هنا", paste: "لصق", clear: "مسح", analyze: "تحليل الرابط",
    video: "فيديو", audio: "صوت فقط", quality: "الجودة", best: "الأفضل", format: "الصيغة",
    start: "ابدأ التحميل", analyzing: "جارٍ تحليل الرابط…", from: "من",
    q_empty: "لا توجد تحميلات بعد", q_empty2: "الصق رابطاً من أي منصة وسيظهر تقدّمه هنا",
    s_queued: "في الانتظار", s_downloading: "جارٍ التحميل", s_processing: "جارٍ المعالجة",
    s_done: "اكتمل", s_failed: "فشل", s_cancelled: "أُلغي",
    cancel: "إلغاء", retry: "إعادة", remove: "إزالة", open: "فتح", export: "حفظ / مشاركة", where: "الملفات تُحفظ مؤقتاً في مجلد التطبيق المخفي. اضغط «حفظ / مشاركة» لنقلها إلى ملفاتك.", clear_done: "مسح المكتمل",
    engine: "المحرّك والمكوّنات", engine_hint: "هذه المكوّنات تُحمَّل من مصادرها الرسمية وتُحدَّث بدون تحديث التطبيق",
    t_ytdlp: "yt-dlp — محرّك التحميل", t_deno: "Deno — لحلّ تحديات يوتيوب", t_ffmpeg: "FFmpeg — الدمج وتحويل الصوت",
    not_installed: "غير مثبّت", installed: "مثبّت", install: "تثبيت", update: "تحديث",
    check_updates: "البحث عن تحديثات", update_all: "تحديث الكل", up_to_date: "محدّث", avail: "تحديث متاح",
    auto_update: "تحديث المحرّك تلقائياً", auto_update_d: "يتحقق كل 12 ساعة، ويصلح نفسه عند تعطّل منصة",
    folders: "مجلدات الحفظ", video_dir: "مجلد الفيديو", audio_dir: "مجلد الصوت",
    lang: "اللغة", lang_ar: "العربية", lang_en: "English",
    setup_title: "تجهيز التطبيق", setup_body: "سيُحمَّل المحرّك من المصدر الرسمي (حوالي 40 – 150 ميغابايت). يحدث هذا مرة واحدة فقط.",
    setup_go: "ابدأ التجهيز", setup_skip: "تخطي FFmpeg", setup_running: "جارٍ التجهيز…",
    no_ffmpeg: "بدون FFmpeg: لن تتوفر جودات عالية ولا تحويل إلى MP3",
    e_no_engine: "المحرّك غير مثبّت. افتح الإعدادات.", e_unsupported: "الرابط غير مدعوم",
    e_network: "مشكلة في الاتصال، حاول لاحقاً", e_login: "المحتوى يتطلب تسجيل دخول أو محظور بالعمر",
    e_geo: "المحتوى غير متاح في بلدك", e_drm: "المحتوى محمي (DRM) ولا يمكن تحميله",
    e_extract: "المنصة غيّرت طريقتها، جرّب تحديث المحرّك", e_other: "حدث خطأ غير متوقع",
    e_folder: "تعذّر إنشاء مجلد الحفظ", e_updating: "جارٍ إصلاح المحرّك تلقائياً…",
    e_asset_not_found: "لم يتم العثور على ملف مناسب لجهازك", e_no_checksum: "تعذّر التحقق من سلامة الملف",
    e_checksum_mismatch: "فشل التحقق من سلامة الملف", e_smoke_failed: "المكوّن الجديد لا يعمل، أُبقي القديم",
    e_archive_invalid: "الأرشيف غير صالح", e_unsupported_arch: "معمارية الجهاز غير مدعومة",
    saved_to: "حُفظ في", copied: "تم", about: "يعتمد على yt-dlp وهو مفتوح المصدر. حمّل فقط ما يحق لك تحميله."
  },
  en: {
    app: "Vidget", tab_dl: "Download", tab_q: "Downloads", tab_set: "Settings",
    quick: "Download", paste_hint: "Paste a video link here", paste: "Paste", clear: "Clear", analyze: "Analyze link",
    video: "Video", audio: "Audio only", quality: "Quality", best: "Best", format: "Format",
    start: "Start download", analyzing: "Analyzing link…", from: "from",
    q_empty: "No downloads yet", q_empty2: "Paste a link from any platform and progress shows up here",
    s_queued: "Queued", s_downloading: "Downloading", s_processing: "Processing",
    s_done: "Done", s_failed: "Failed", s_cancelled: "Cancelled",
    cancel: "Cancel", retry: "Retry", remove: "Remove", open: "Open", export: "Save / share", where: "Downloads are kept in the app's hidden folder. Tap \"Save / share\" to move them to your files.", clear_done: "Clear finished",
    engine: "Engine & components", engine_hint: "Components come from their official sources and update without updating the app",
    t_ytdlp: "yt-dlp — downloader", t_deno: "Deno — solves YouTube challenges", t_ffmpeg: "FFmpeg — merge & audio convert",
    not_installed: "Not installed", installed: "Installed", install: "Install", update: "Update",
    check_updates: "Check for updates", update_all: "Update all", up_to_date: "Up to date", avail: "Update available",
    auto_update: "Auto-update engine", auto_update_d: "Checks every 12 h and self-heals when a site breaks",
    folders: "Save folders", video_dir: "Video folder", audio_dir: "Audio folder",
    lang: "Language", lang_ar: "العربية", lang_en: "English",
    setup_title: "Setting up", setup_body: "The engine is fetched from its official source (about 40–150 MB). This happens once.",
    setup_go: "Start setup", setup_skip: "Skip FFmpeg", setup_running: "Setting up…",
    no_ffmpeg: "Without FFmpeg: no high resolutions and no MP3 conversion",
    e_no_engine: "Engine not installed. Open Settings.", e_unsupported: "Unsupported link",
    e_network: "Connection problem, try later", e_login: "Needs login or is age-restricted",
    e_geo: "Not available in your country", e_drm: "DRM-protected, cannot be downloaded",
    e_extract: "The site changed, try updating the engine", e_other: "Unexpected error",
    e_folder: "Cannot create save folder", e_updating: "Repairing the engine automatically…",
    e_asset_not_found: "No build found for this device", e_no_checksum: "Could not verify file integrity",
    e_checksum_mismatch: "Integrity check failed", e_smoke_failed: "New component did not run; kept the old one",
    e_archive_invalid: "Invalid archive", e_unsupported_arch: "Unsupported device architecture",
    saved_to: "Saved to", copied: "Done", about: "Powered by open-source yt-dlp. Only download what you have the right to."
  }
};

function t(key, lang) {
  var d = D[lang] || D.en;
  return d[key] !== undefined ? d[key] : (D.en[key] !== undefined ? D.en[key] : key);
}

function err(code, lang) {
  return t("e_" + (code || "other"), lang);
}

function fmtDur(s) {
  s = Math.floor(s || 0);
  if (s <= 0) return "";
  var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), x = s % 60;
  return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (x < 10 ? "0" : "") + x;
}
