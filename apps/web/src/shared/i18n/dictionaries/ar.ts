import type { Dictionary } from "./en.ts";

export const ar: Dictionary = {
  siteName: "JOBY",
  siteDescription: "اكتشف فرص العمل على JOBY.",
  nav: { home: "الرئيسية", jobs: "الوظائف", download: "حمّل التطبيق", switchLocale: "English" },
  home: { title: "اعثر على وظيفتك القادمة", subtitle: "تصفّح الوظائف المتاحة دون إنشاء حساب.", cta: "تصفّح الوظائف" },
  jobs: {
    title: "الوظائف",
    emptyTitle: "لا توجد وظائف بعد",
    emptyBody: "ستظهر الوظائف هنا عند تفعيل النشر.",
    lockedDescription: "التفاصيل متاحة في تطبيق JOBY للموبايل.",
    loading: "جارٍ تحميل الوظائف…",
  },
  download: {
    title: "حمّل JOBY لأندرويد",
    subtitle: "أنشئ ملفك الشخصي ودع الشركات تكتشفك.",
    benefits: ["ملف شخصي يضم سيرتك الذاتية وروابطك", "ألعاب ومكافآت يومية", "تكتشفك الشركات"],
    cta: "حمّله من Google Play",
    comingSoon: "رابط Google Play قريبًا.",
  },
  errors: {
    title: "حدث خطأ ما",
    body: "يرجى المحاولة مرة أخرى.",
    retry: "إعادة المحاولة",
    notFoundTitle: "الصفحة غير موجودة",
    notFoundBody: "الصفحة التي تبحث عنها غير موجودة.",
    backHome: "العودة للرئيسية",
  },
};
