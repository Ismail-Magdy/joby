-- Starting categories and locations, matching the mobile app's category list.
-- Administrators can change categories afterwards.
INSERT INTO categories (id, name_en, name_ar, position) VALUES
  ('software', 'Software Engineering', 'هندسة البرمجيات', 10),
  ('data-ai', 'Data & Artificial Intelligence', 'البيانات والذكاء الاصطناعي', 20),
  ('devops', 'DevOps, Cloud & Infrastructure', 'DevOps والسحابة والبنية التحتية', 30),
  ('security', 'Cybersecurity', 'الأمن السيبراني', 40),
  ('product', 'Product & Project Management', 'إدارة المنتجات والمشاريع', 50),
  ('qa', 'Quality Assurance & Testing', 'ضمان الجودة والاختبار', 60),
  ('design', 'Design & Creative', 'التصميم والإبداع', 70),
  ('marketing', 'Marketing & Content', 'التسويق والمحتوى', 80),
  ('sales', 'Sales & Customer Success', 'المبيعات ونجاح العملاء', 90),
  ('hr', 'Human Resources', 'الموارد البشرية', 100),
  ('finance', 'Finance & Accounting', 'المالية والمحاسبة', 110),
  ('engineering', 'Engineering', 'الهندسة', 120),
  ('architecture', 'Architecture & Interior Design', 'العمارة والتصميم الداخلي', 130),
  ('healthcare', 'Healthcare & Medical', 'الرعاية الصحية والطب', 140),
  ('operations', 'Operations, Supply Chain & Logistics', 'العمليات وسلاسل الإمداد', 150),
  ('education', 'Education & Training', 'التعليم والتدريب', 160),
  ('legal', 'Legal & Consulting', 'القانون والاستشارات', 170);

INSERT INTO locations (id, name_en, name_ar, position) VALUES
  ('cairo', 'Cairo', 'القاهرة', 10),
  ('giza', 'Giza', 'الجيزة', 20),
  ('alexandria', 'Alexandria', 'الإسكندرية', 30),
  ('mansoura', 'Mansoura', 'المنصورة', 40),
  ('riyadh', 'Riyadh', 'الرياض', 50),
  ('dubai', 'Dubai', 'دبي', 60);
