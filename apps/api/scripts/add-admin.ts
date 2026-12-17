// Adds an address to the administrator allow-list. Needed once for the first
// administrator; the dashboard manages the rest.
//   npm run admin:add -- you@example.com "Your Name" [--remote]
import { randomUUID } from "node:crypto";

import { literal, runSql } from "./d1.ts";

const [email, name, ...rest] = process.argv.slice(2);
if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !name || name.startsWith("--")) {
  console.error('Usage: npm run admin:add -- you@example.com "Your Name" [--remote]');
  process.exit(1);
}
runSql(
  `INSERT INTO admins (id, email, name, created_at) VALUES (${literal(randomUUID())}, ${literal(email.toLowerCase())}, ${literal(name)}, ${literal(new Date().toISOString())}) ON CONFLICT DO NOTHING;`,
  rest,
);
// Running it again for the same address changes nothing.
console.log(`${email.toLowerCase()} is on the ${rest.includes("--remote") ? "remote" : "local"} allow-list.`);
