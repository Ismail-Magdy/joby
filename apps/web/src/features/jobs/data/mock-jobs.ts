import "server-only";

import type { ExperienceLevel, JobType, StoredJob, TextBlock, WorkMode } from "../model/job";

/**
 * Sample records, used until the jobs schema exists. Every company is invented.
 * Dates are relative to today so the list never silently empties.
 */
const day = (offset: number) => new Date(Date.now() + offset * 86_400_000).toISOString().slice(0, 10);

const companies = {
  nile: { en: "Nileview Studio (sample)", ar: "نايل فيو ستوديو (تجريبي)" },
  papyrus: { en: "Papyrus Labs (sample)", ar: "بابيرس لابز (تجريبي)" },
  lotus: { en: "Lotus Retail (sample)", ar: "لوتس للتجزئة (تجريبي)" },
  cedar: { en: "Cedar Health (sample)", ar: "سيدر للرعاية (تجريبي)" },
  oasis: { en: "Oasis Logistics (sample)", ar: "الواحة للشحن (تجريبي)" },
  atlas: { en: "Atlas Learning (sample)", ar: "أطلس للتعليم (تجريبي)" },
};

const description = (role: string): TextBlock[] => [
  { type: "paragraph", text: `We are looking for a ${role} to join a small, focused team and ship work that people use every week.` },
  { type: "heading", text: "What you will do" },
  { type: "list", items: ["Own your part of the work from idea to release", "Work closely with product and design", "Improve how the team builds, reviews and measures"] },
  { type: "heading", text: "Requirements" },
  { type: "list", items: ["Relevant experience or a strong portfolio", "Clear written communication in English or Arabic", "Care for quality and for the people using the result"] },
];

const descriptionAr = (role: string): TextBlock[] => [
  { type: "paragraph", text: `نبحث عن ${role} للانضمام إلى فريق صغير ومركّز يقدّم عملًا يستخدمه الناس كل أسبوع.` },
  { type: "heading", text: "مهامك" },
  { type: "list", items: ["مسؤوليتك عن عملك من الفكرة حتى الإطلاق", "التعاون مع فريقي المنتج والتصميم", "تحسين طريقة البناء والمراجعة والقياس"] },
  { type: "heading", text: "المتطلبات" },
  { type: "list", items: ["خبرة مناسبة أو معرض أعمال قوي", "تواصل كتابي واضح بالعربية أو الإنجليزية", "اهتمام بالجودة وبمن يستخدم النتيجة"] },
];

type Row = [string, string, string | undefined, keyof typeof companies, string, string, JobType, WorkMode, ExperienceLevel, number, number, ("locked" | "expired" | "draft")?];

const rows: Row[] = [
  ["1001", "Senior Flutter Developer", "مطور Flutter أول", "papyrus", "software", "cairo", "fullTime", "hybrid", "senior", -1, 29],
  ["1002", "Product Designer", "مصمم منتجات", "nile", "design", "giza", "fullTime", "remote", "mid", -1, 20],
  ["1003", "Data Analyst", "محلل بيانات", "lotus", "data-ai", "cairo", "fullTime", "onSite", "junior", -2, 12, "locked"],
  ["1004", "Backend Engineer", "مهندس Backend", "papyrus", "software", "alexandria", "fullTime", "remote", "mid", -2, 25],
  ["1005", "Marketing Intern", "متدرب تسويق", "lotus", "marketing", "cairo", "internship", "onSite", "junior", -3, 3],
  ["1006", "DevOps Engineer", "مهندس DevOps", "oasis", "devops", "riyadh", "contract", "hybrid", "senior", -3, 40],
  ["1007", "Head of People Operations", undefined, "cedar", "hr", "dubai", "fullTime", "onSite", "lead", -4, 18, "locked"],
  ["1008", "QA Engineer", "مهندس ضمان جودة", "atlas", "qa", "mansoura", "fullTime", "hybrid", "mid", -4, 22],
  ["1009", "Customer Success Specialist", "أخصائي نجاح العملاء", "atlas", "sales", "cairo", "partTime", "remote", "junior", -5, 9],
  ["1010", "Financial Accountant", "محاسب مالي", "oasis", "finance", "alexandria", "fullTime", "onSite", "mid", -6, 14],
  ["1011", "Security Analyst", "محلل أمن معلومات", "cedar", "security", "cairo", "fullTime", "hybrid", "mid", -6, 30],
  ["1012", "Instructional Designer", "مصمم محتوى تعليمي", "atlas", "education", "giza", "contract", "remote", "mid", -7, 6],
  ["1013", "Supply Chain Planner", "مخطط سلاسل إمداد", "oasis", "operations", "dubai", "fullTime", "onSite", "senior", -8, 35],
  ["1014", "Project Manager", "مدير مشروع", "nile", "product", "cairo", "fullTime", "hybrid", "lead", -9, 17],
  ["1015", "Machine Learning Engineer", "مهندس تعلم آلي", "papyrus", "data-ai", "riyadh", "fullTime", "remote", "senior", -10, 45, "locked"],
  ["1016", "Content Writer", "كاتب محتوى", "nile", "marketing", "cairo", "partTime", "remote", "junior", -11, 8],
  ["1017", "Clinical Data Coordinator", undefined, "cedar", "healthcare", "cairo", "fullTime", "onSite", "mid", -12, 21],
  ["1018", "Legal Counsel", "مستشار قانوني", "lotus", "legal", "cairo", "fullTime", "hybrid", "senior", -13, 27],
  ["1019", "Interior Designer", "مصمم داخلي", "nile", "architecture", "giza", "contract", "onSite", "mid", -14, 11],
  ["1020", "Junior Web Developer", "مطور ويب مبتدئ", "atlas", "software", "mansoura", "fullTime", "onSite", "junior", -15, 16],
  // Not listed: used to show what an old share link looks like.
  ["1090", "Sales Representative", "مندوب مبيعات", "lotus", "sales", "cairo", "fullTime", "onSite", "junior", -60, -5, "expired"],
  ["1091", "Unpublished role", undefined, "lotus", "sales", "cairo", "fullTime", "onSite", "junior", 0, 30, "draft"],
];

const mockId = (number: string) => `00000000-0000-4000-8000-00000000${number}`;

export const mockJobs: StoredJob[] = rows.map(
  ([number, en, ar, company, categoryId, locationId, jobType, workMode, level, published, expires, flag]) => ({
    id: mockId(number),
    title: { en, ar },
    companyName: companies[company],
    companyLogoUrl: null,
    categoryId,
    locationId,
    jobType,
    workMode,
    level,
    publishedAt: day(published),
    expiresAt: day(expires),
    applyUrl: `https://example.com/apply/${number}`,
    description: { en: description(en), ar: ar ? descriptionAr(ar) : undefined },
    visibility: flag === "locked" ? "locked" : "public",
    status: flag === "expired" || flag === "draft" ? flag : "published",
  }),
);
