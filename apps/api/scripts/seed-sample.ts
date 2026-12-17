// Fills the LOCAL database with invented jobs for development and browser
// tests. It refuses to touch a remote database.
import { createHash } from "node:crypto";

import { literal, runSql } from "./d1.ts";

if (process.argv.includes("--remote")) {
  console.error("Sample data is for local development only.");
  process.exit(1);
}

const day = (offset: number) => new Date(Date.now() + offset * 86_400_000).toISOString().slice(0, 10);
const companies = [
  ["nile", "Nileview Studio (sample)"],
  ["papyrus", "Papyrus Labs (sample)"],
  ["lotus", "Lotus Retail (sample)"],
  ["cedar", "Cedar Health (sample)"],
  ["oasis", "Oasis Logistics (sample)"],
  ["atlas", "Atlas Learning (sample)"],
] as const;

const describe = (role: string) => `We are looking for a **${role}** to join a small, focused team.
## What you will do
- Own your part of the work from idea to release
- Work closely with product and design`;
const describeAr = (role: string) => `نبحث عن **${role}** للانضمام إلى فريق صغير ومركّز.
## مهامك
- مسؤوليتك عن عملك من الفكرة حتى الإطلاق
- التعاون مع فريقي المنتج والتصميم`;

// id, English title, Arabic title, company, category, location, type, mode, level, published, expires, flag
type Row = [string, string, string, string, string, string, string, string, string, number, number, ("locked" | "expired" | "draft")?];
const rows: Row[] = [
  ["1001", "Senior Flutter Developer", "مطور Flutter أول", "papyrus", "software", "cairo", "fullTime", "hybrid", "senior", -1, 29],
  ["1002", "Product Designer", "مصمم منتجات", "nile", "design", "giza", "fullTime", "remote", "mid", -1, 20],
  ["1003", "Data Analyst", "محلل بيانات", "lotus", "data-ai", "cairo", "fullTime", "onSite", "junior", -2, 12, "locked"],
  ["1004", "Backend Engineer", "مهندس Backend", "papyrus", "software", "alexandria", "fullTime", "remote", "mid", -2, 25],
  ["1005", "Marketing Intern", "متدرب تسويق", "lotus", "marketing", "cairo", "internship", "onSite", "junior", -3, 3],
  ["1006", "DevOps Engineer", "مهندس DevOps", "oasis", "devops", "riyadh", "contract", "hybrid", "senior", -3, 40],
  ["1007", "Head of People Operations", "", "cedar", "hr", "dubai", "fullTime", "onSite", "lead", -4, 18, "locked"],
  ["1008", "QA Engineer", "مهندس ضمان جودة", "atlas", "qa", "mansoura", "fullTime", "hybrid", "mid", -4, 22],
  ["1009", "Customer Success Specialist", "أخصائي نجاح العملاء", "atlas", "sales", "cairo", "partTime", "remote", "junior", -5, 9],
  ["1010", "Financial Accountant", "محاسب مالي", "oasis", "finance", "alexandria", "fullTime", "onSite", "mid", -6, 14],
  ["1011", "Security Analyst", "محلل أمن معلومات", "cedar", "security", "cairo", "fullTime", "hybrid", "mid", -6, 30],
  ["1012", "Instructional Designer", "مصمم محتوى تعليمي", "atlas", "education", "giza", "contract", "remote", "mid", -7, 6],
  ["1013", "Supply Chain Planner", "مخطط سلاسل إمداد", "oasis", "operations", "dubai", "fullTime", "onSite", "senior", -8, 35],
  ["1014", "Project Manager", "مدير مشروع", "nile", "product", "cairo", "fullTime", "hybrid", "lead", -9, 17],
  ["1015", "Machine Learning Engineer", "مهندس تعلم آلي", "papyrus", "data-ai", "riyadh", "fullTime", "remote", "senior", -10, 45, "locked"],
  ["1016", "Content Writer", "كاتب محتوى", "nile", "marketing", "cairo", "partTime", "remote", "junior", -11, 8],
  ["1017", "Clinical Data Coordinator", "", "cedar", "healthcare", "cairo", "fullTime", "onSite", "mid", -12, 21],
  ["1018", "Legal Counsel", "مستشار قانوني", "lotus", "legal", "cairo", "fullTime", "hybrid", "senior", -13, 27],
  ["1019", "Interior Designer", "مصمم داخلي", "nile", "architecture", "giza", "contract", "onSite", "mid", -14, 11],
  ["1020", "Junior Web Developer", "مطور ويب مبتدئ", "atlas", "software", "mansoura", "fullTime", "onSite", "junior", -15, 16],
  ["1090", "Sales Representative", "مندوب مبيعات", "lotus", "sales", "cairo", "fullTime", "onSite", "junior", -60, -5, "expired"],
  ["1091", "Unpublished role", "", "lotus", "sales", "cairo", "fullTime", "onSite", "junior", 0, 30, "draft"],
];

const sql: string[] = [];
const now = new Date().toISOString();
for (const [id, name] of companies) sql.push(`INSERT OR IGNORE INTO companies (id, name, created_at) VALUES (${literal(id)}, ${literal(name)}, ${literal(now)});`);
for (const [number, en, ar, company, category, location, type, mode, level, published, expires, flag] of rows) {
  const id = `00000000-0000-4000-8000-00000000${number}`;
  const print = createHash("sha256").update(id).digest("hex");
  const at = new Date(Date.now() + published * 86_400_000).toISOString();
  sql.push(
    `INSERT OR IGNORE INTO jobs (id, title_en, title_ar, company_id, category_id, location_id, job_type, work_mode, level, visibility, fingerprint, expires_on, created_at, updated_at) VALUES (${[id, en, ar, company, category, location, type, mode, level, flag === "locked" ? "locked" : "public", print, day(expires), at, at].map(literal).join(", ")});`,
    `INSERT OR IGNORE INTO job_details (job_id, description_en, description_ar, requirements_en, requirements_ar, salary_text, apply_url) VALUES (${[id, describe(en), ar ? describeAr(ar) : "", "- Relevant experience or a strong portfolio\n- Clear written communication", ar ? "- خبرة مناسبة أو معرض أعمال قوي\n- تواصل كتابي واضح" : "", number === "1001" ? "Negotiable" : "", `https://example.com/apply/${number}`].map(literal).join(", ")});`,
  );
  if (flag !== "draft") sql.push(`UPDATE jobs SET status = 'published', published_at = ${literal(at)} WHERE id = ${literal(id)} AND status = 'draft';`);
}
runSql(sql.join("\n"), process.argv.slice(2));
console.log(`Seeded ${rows.length} sample jobs into the local database.`);
