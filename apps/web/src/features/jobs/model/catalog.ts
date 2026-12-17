import type { IconName } from "../../../shared/components/icon";

/** The icons of the mobile app's category filter. */
const icons: Record<string, IconName> = {
  "software": "code",
  "data-ai": "ai",
  "devops": "cloud",
  "security": "security",
  "product": "assignment",
  "qa": "bug",
  "design": "palette",
  "marketing": "campaign",
  "sales": "support",
  "hr": "groups",
  "finance": "bank",
  "engineering": "manufacturing",
  "architecture": "architecture",
  "healthcare": "medical",
  "operations": "shipping",
  "education": "school",
  "legal": "gavel",
};

/** Categories added later in the dashboard get the general job icon. */
export const categoryIcon = (id: string): IconName => icons[id] ?? "jobs";
