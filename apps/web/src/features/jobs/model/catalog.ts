import type { IconName } from "../../../shared/components/icon";
import type { LocalizedText } from "./job.ts";

/** The category list and icons of the mobile app's category filter. */
export const categories: readonly { id: string; icon: IconName; name: Required<LocalizedText> }[] = [
  { id: "software", icon: "code", name: { en: "Software Engineering", ar: "هندسة البرمجيات" } },
  { id: "data-ai", icon: "ai", name: { en: "Data & Artificial Intelligence", ar: "البيانات والذكاء الاصطناعي" } },
  { id: "devops", icon: "cloud", name: { en: "DevOps, Cloud & Infrastructure", ar: "DevOps والسحابة والبنية التحتية" } },
  { id: "security", icon: "security", name: { en: "Cybersecurity", ar: "الأمن السيبراني" } },
  { id: "product", icon: "assignment", name: { en: "Product & Project Management", ar: "إدارة المنتجات والمشاريع" } },
  { id: "qa", icon: "bug", name: { en: "Quality Assurance & Testing", ar: "ضمان الجودة والاختبار" } },
  { id: "design", icon: "palette", name: { en: "Design & Creative", ar: "التصميم والإبداع" } },
  { id: "marketing", icon: "campaign", name: { en: "Marketing & Content", ar: "التسويق والمحتوى" } },
  { id: "sales", icon: "support", name: { en: "Sales & Customer Success", ar: "المبيعات ونجاح العملاء" } },
  { id: "hr", icon: "groups", name: { en: "Human Resources", ar: "الموارد البشرية" } },
  { id: "finance", icon: "bank", name: { en: "Finance & Accounting", ar: "المالية والمحاسبة" } },
  { id: "engineering", icon: "manufacturing", name: { en: "Engineering", ar: "الهندسة" } },
  { id: "architecture", icon: "architecture", name: { en: "Architecture & Interior Design", ar: "العمارة والتصميم الداخلي" } },
  { id: "healthcare", icon: "medical", name: { en: "Healthcare & Medical", ar: "الرعاية الصحية والطب" } },
  { id: "operations", icon: "shipping", name: { en: "Operations, Supply Chain & Logistics", ar: "العمليات وسلاسل الإمداد" } },
  { id: "education", icon: "school", name: { en: "Education & Training", ar: "التعليم والتدريب" } },
  { id: "legal", icon: "gavel", name: { en: "Legal & Consulting", ar: "القانون والاستشارات" } },
];

export const locations: readonly { id: string; name: Required<LocalizedText> }[] = [
  { id: "cairo", name: { en: "Cairo", ar: "القاهرة" } },
  { id: "giza", name: { en: "Giza", ar: "الجيزة" } },
  { id: "alexandria", name: { en: "Alexandria", ar: "الإسكندرية" } },
  { id: "mansoura", name: { en: "Mansoura", ar: "المنصورة" } },
  { id: "riyadh", name: { en: "Riyadh", ar: "الرياض" } },
  { id: "dubai", name: { en: "Dubai", ar: "دبي" } },
];
