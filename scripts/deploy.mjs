// Deploys the API, website and dashboard to Cloudflare's free plan, from your
// own computer. No token is stored in the project: it uses `wrangler login`.
//
//   cd apps/api && npx wrangler login        (once)
//   node scripts/deploy.mjs --email you@gmail.com --name "Your Name" [--google-client-id <id>] [--apk-url <Google Drive link>]
//
// Safe to run again. It asks before creating or changing anything online.
import { spawnSync } from "node:child_process";
import { randomBytes } from "node:crypto";
import { copyFileSync, cpSync, existsSync, mkdtempSync, readdirSync, readFileSync, renameSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { createInterface } from "node:readline/promises";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const api = join(root, "apps/api");
const web = join(root, "apps/web");
const admin = join(root, "apps/admin");
const report = [];

const note = (line) => {
  report.push(line);
  console.log(line);
};
const saveReport = () => writeFileSync(join(root, "deploy-report.log"), `${report.join("\n")}\n`);

function fail(message) {
  note(`STOPPED: ${message}`);
  saveReport();
  process.exit(1);
}

const args = process.argv.slice(2);
const option = (name) => (args.includes(name) ? (args[args.indexOf(name) + 1] ?? "") : "");
const email = option("--email").toLowerCase();
const name = option("--name");
const clientId = option("--google-client-id");
const apkUrl = option("--apk-url");
if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !name || name.startsWith("--")) fail('usage: node scripts/deploy.mjs --email you@gmail.com --name "Your Name" [--google-client-id <id>]');
if (clientId && !/^[\w-]+\.apps\.googleusercontent\.com$/.test(clientId)) fail("that is not a Google OAuth client id");

// One version for the website and the dashboard: the number in the VERSION file
// (changed by hand for a release) plus the time of this deployment, so every
// deployment shows a new value. The time is the computer's own, as numbers.
const stamp = new Date();
const two = (value) => String(value).padStart(2, "0");
const baseVersion = readFileSync(join(root, "VERSION"), "utf8").trim();
if (!/^\d+\.\d+\.\d+$/.test(baseVersion)) fail("VERSION must look like 1.0.0");
const appVersion = `${baseVersion}+${stamp.getFullYear()}${two(stamp.getMonth() + 1)}${two(stamp.getDate())}.${two(stamp.getHours())}${two(stamp.getMinutes())}`;
note(`Version: ${appVersion}`);

/** Runs a command. With `capture`, the output is returned as well as shown. */
// FLUTTER="fvm flutter" (or a full path) picks which Flutter to use, like verify.sh.
const flutter = (process.env.FLUTTER || "flutter").trim().split(/\s+/);
const flutterRun = (parameters, options) => run(flutter[0], [...flutter.slice(1), ...parameters], options);

function run(command, parameters, { cwd = root, capture = false, input, env = {}, quiet = false } = {}) {
  const result = spawnSync(command, parameters, {
    cwd,
    input,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    stdio: [input === undefined ? "inherit" : "pipe", capture ? "pipe" : "inherit", capture ? "pipe" : "inherit"],
    env: { ...process.env, WRANGLER_SEND_METRICS: "false", NEXT_TELEMETRY_DISABLED: "1", ...env },
  });
  const output = `${result.stdout ?? ""}${result.stderr ?? ""}`;
  if (capture && !quiet) process.stdout.write(output);
  if (result.error || result.status !== 0) fail(`\`${command} ${parameters.slice(0, 4).join(" ")}\` failed${capture && quiet ? `: ${output.slice(-600)}` : ""}`);
  return result.stdout ?? "";
}
const wrangler = (parameters, options = {}) => run("npx", ["wrangler", ...parameters], { cwd: api, ...options });

/** Wrangler prints notices around JSON output. */
function json(output) {
  const open = output.match(/^\s*([[{])/m);
  try {
    return JSON.parse(output.slice(open.index, output.lastIndexOf(open[1] === "[" ? "]" : "}") + 1));
  } catch {
    return fail("could not read the answer from wrangler");
  }
}

/** Replaces one `"key": "value"` in a wrangler.jsonc, keeping its comments. */
function setSetting(file, key, value) {
  const text = readFileSync(file, "utf8");
  const pattern = new RegExp(`("${key}":\\s*)"[^"]*"`);
  if (!pattern.test(text)) fail(`${key} not found in ${file}`);
  writeFileSync(file, text.replace(pattern, (_, start) => `${start}${JSON.stringify(value)}`));
}

/** The real wrangler.jsonc holds this account's ids, so it stays out of Git. The first run copies the example. */
function ensureConfig(file) {
  const example = file.replace(/wrangler\.jsonc$/, "wrangler.example.jsonc");
  if (!existsSync(file) && existsSync(example)) copyFileSync(example, file);
}

function deployedUrl(output, worker) {
  const url = output.match(new RegExp(`https://${worker}\\.[a-z0-9-]+\\.workers\\.dev`))?.[0];
  return url ?? fail(`no workers.dev address for ${worker}. In the Cloudflare dashboard open "Workers & Pages" once to choose your subdomain, then run again`);
}

// --- local settings files must never reach a build --------------------------
const envFiles = [".env", ".env.local", ".env.production", ".env.production.local", ".dev.vars"];
const held = () => envFiles.map((file) => join(web, file));
const restore = () => {
  for (const file of held()) if (existsSync(`${file}.hold`) && !existsSync(file)) renameSync(`${file}.hold`, file);
};
restore();
process.on("exit", restore);

// External drives add binary "._*" macOS metadata files that break builds.
function removeAppleDouble(directory) {
  for (const entry of readdirSync(directory, { withFileTypes: true })) {
    if (entry.name === "node_modules") continue;
    const path = join(directory, entry.name);
    if (entry.isDirectory()) removeAppleDouble(path);
    else if (entry.name.startsWith("._")) rmSync(path, { force: true });
  }
}
removeAppleDouble(join(root, "apps"));
process.on("SIGINT", () => process.exit(130));

function localSecrets() {
  const files = [...held(), join(api, ".dev.vars"), join(root, "apps/collector/.env")];
  return files.flatMap((file) => (existsSync(file) ? [...readFileSync(file, "utf8").matchAll(/^\w*(?:SECRET|TOKEN|KEY)\w*=(.{16,})$/gm)].map((match) => match[1].trim()) : []));
}

function assertNoSecrets(folder, secrets) {
  for (const entry of readdirSync(folder)) {
    const path = join(folder, entry);
    if (statSync(path).isDirectory()) assertNoSecrets(path, secrets);
    else if (/^(\.env|\.dev\.vars)/.test(entry)) fail(`a settings file is in the build output: ${path}`);
    else {
      const content = readFileSync(path);
      if (secrets.some((secret) => content.includes(secret))) fail(`a local secret is inside the build output: ${path}`);
    }
  }
}

for (const app of [api, web, admin]) ensureConfig(join(app, "wrangler.jsonc"));

// --- checks before anything online ------------------------------------------
if (!existsSync(join(api, "node_modules"))) run("npm", ["ci"], { cwd: api });
const who = wrangler(["whoami"], { capture: true, quiet: true });
if (/not authenticated/i.test(who)) fail("not signed in to Cloudflare. Run: cd apps/api && npx wrangler login");

const ask = createInterface({ input: process.stdin, output: process.stdout });
console.log(`
This will, in the Cloudflare account you are signed in to (free plan):
  - create a NEW, empty database (joby-web) and logo store (joby-logos) if missing
  - create its tables and add ${email} as administrator
  - publish joby-api, joby-web and joby-admin on workers.dev
It does not touch the mobile app or its backend.
`);
const answer = await ask.question("Type yes to continue: ");
ask.close();
if (answer.trim().toLowerCase() !== "yes") fail("cancelled");

note(`Deployment started ${new Date().toISOString()}`);

run("npm", ["run", "typecheck"], { cwd: api });
run("npm", ["test"], { cwd: api });
note("API checks: passed");
run("npm", ["ci"], { cwd: web });
for (const script of ["lint", "typecheck", "test"]) run("npm", ["run", script], { cwd: web });
note("Website checks: passed");
flutterRun(["pub", "get"], { cwd: admin });
flutterRun(["analyze", "--no-fatal-infos"], { cwd: admin });
flutterRun(["test"], { cwd: admin });
note("Dashboard checks: passed");

// --- database, storage, API --------------------------------------------------
const apiConfig = join(api, "wrangler.jsonc");
const databases = () => json(wrangler(["d1", "list", "--json"], { capture: true, quiet: true }));
if (!databases().some((item) => item.name === "joby-web")) wrangler(["d1", "create", "joby-web", "--update-config=false"], { capture: true });
const database = databases().find((item) => item.name === "joby-web") ?? fail("the database was not created");
setSetting(apiConfig, "database_id", database.uuid);

const stores = () => json(wrangler(["kv", "namespace", "list"], { capture: true, quiet: true }));
const isLogos = (item) => item.title === "joby-logos";
if (!stores().some(isLogos)) wrangler(["kv", "namespace", "create", "joby-logos", "--update-config=false"], { capture: true });
setSetting(apiConfig, "id", (stores().find(isLogos) ?? fail("the logo store was not created")).id);

setSetting(apiConfig, "GOOGLE_CLIENT_ID", clientId);
wrangler(["d1", "migrations", "apply", "joby-web", "--remote"], { input: "y\n" });
run("node", ["scripts/add-admin.ts", email, name, "--remote"], { cwd: api });

// The first deploy tells us the account's subdomain. If it fails, open
// "Workers & Pages" in the Cloudflare dashboard once to choose one.
const apiUrl = deployedUrl(wrangler(["deploy"], { capture: true }), "joby-api");
const siteUrl = apiUrl.replace("//joby-api.", "//joby-web.");
const adminUrl = apiUrl.replace("//joby-api.", "//joby-admin.");
setSetting(apiConfig, "ADMIN_ORIGINS", adminUrl);
wrangler(["deploy"], { capture: true });
note(`API deployed: ${apiUrl}`);

// --- website -----------------------------------------------------------------
const webConfig = join(web, "wrangler.jsonc");
setSetting(webConfig, "SITE_URL", siteUrl);
setSetting(webConfig, "API_URL", apiUrl);
if (args.includes("--apk-url")) {
  if (!/^https:\/\/(drive|docs)\.google\.com\//.test(apkUrl) && apkUrl !== "") fail("--apk-url must be a https://drive.google.com/ link (or empty to remove it)");
  const text = readFileSync(webConfig, "utf8");
  if (!text.includes('"APK_URL"')) writeFileSync(webConfig, text.replace('"GOOGLE_PLAY_URL": ""', '"GOOGLE_PLAY_URL": "", "APK_URL": ""'));
  setSetting(webConfig, "APK_URL", apkUrl);
}
const secrets = localSecrets();
// The website is built from a copy on the computer's own disk: external drives
// add "._*" files while Next.js builds, which stops OpenNext. The copy leaves out
// every local settings file, so nothing local can reach the build.
const buildDir = mkdtempSync(join(tmpdir(), "joby-web-"));
const skipped = new Set(["node_modules", ".next", ".open-next", ".wrangler", ...envFiles, ...envFiles.map((file) => `${file}.hold`)]);
cpSync(web, buildDir, { recursive: true, filter: (source) => !skipped.has(basename(source)) && !basename(source).startsWith("._") });
run("npm", ["ci"], { cwd: buildDir });
run("npm", ["run", "cf:build"], { cwd: buildDir, env: { SITE_URL: siteUrl, API_URL: apiUrl, NEXT_PUBLIC_APP_VERSION: appVersion } });
assertNoSecrets(join(buildDir, ".open-next"), secrets);
note("Website build: passed, no local settings or secrets in it");
const webOutput = run("npx", ["opennextjs-cloudflare", "deploy"], { cwd: buildDir, capture: true });
rmSync(buildDir, { recursive: true, force: true });
if (deployedUrl(webOutput, "joby-web") !== siteUrl) fail("the website address differs from the expected one");
note(`Website deployed: ${siteUrl}`);

// Secrets are set only when missing, and never printed or written to disk.
const has = (worker) => json(wrangler(["secret", "list", "--name", worker], { capture: true, quiet: true })).some((item) => item.name === "WEB_API_SECRET");
if (!has("joby-api") || !has("joby-web")) {
  const secret = randomBytes(32).toString("hex");
  for (const worker of ["joby-api", "joby-web"]) wrangler(["secret", "put", "WEB_API_SECRET", "--name", worker], { capture: true, quiet: true, input: secret });
}
note("Website to API secret: set");

// --- dashboard ---------------------------------------------------------------
writeFileSync(join(admin, "env/production.json"), `${JSON.stringify({ API_URL: apiUrl, GOOGLE_CLIENT_ID: clientId, APP_VERSION: appVersion }, null, 2)}\n`);
rmSync(join(admin, "build/web"), { recursive: true, force: true });
flutterRun(["build", "web", "--release", "--no-web-resources-cdn", "--dart-define-from-file=env/production.json"], { cwd: admin });
run("node", ["scripts/admin-headers.mjs"]);
removeAppleDouble(join(admin, "build/web"));
assertNoSecrets(join(admin, "build/web"), secrets);
const adminOutput = wrangler(["deploy", "-c", "../admin/wrangler.jsonc"], { capture: true });
if (deployedUrl(adminOutput, "joby-admin") !== adminUrl) fail("the dashboard address differs from the expected one");
note(`Dashboard deployed: ${adminUrl}`);

// --- live checks -------------------------------------------------------------
let failures = 0;
async function check(label, url, expected, init) {
  let got = "no answer";
  // A new address can take a minute to answer.
  for (let attempt = 0; attempt < 8; attempt++) {
    try {
      const response = await fetch(url, { redirect: "manual", signal: AbortSignal.timeout(20_000), ...init });
      got = expected.header ? `${response.status} ${response.headers.get(expected.header) ?? "-"}` : String(response.status);
      if (got === expected.value) return note(`PASS ${label} (${got})`);
    } catch (error) {
      got = error instanceof Error ? error.message : "no answer";
    }
    await new Promise((resolve) => setTimeout(resolve, 8000));
  }
  failures++;
  note(`FAIL ${label}: expected ${expected.value}, got ${got}`);
}
const preflight = (origin) => ({ method: "OPTIONS", headers: { Origin: origin, "Access-Control-Request-Method": "GET", "Access-Control-Request-Headers": "authorization" } });
const cors = { header: "access-control-allow-origin" };

await check("API health", `${apiUrl}/v1/health`, { value: "200" });
await check("website health (reaches the API)", `${siteUrl}/api/health`, { value: "200" });
await check("website jobs page", `${siteUrl}/jobs`, { value: "200" });
await check("website Arabic jobs page", `${siteUrl}/ar/jobs`, { value: "200" });
await check("public job list", `${apiUrl}/v1/public/jobs`, { value: "200" });
await check("dashboard page", `${adminUrl}/`, { value: "200" });
await check("dashboard unknown path (no 404)", `${adminUrl}/anything/nested`, { value: "200" });
await check("dashboard security headers", `${adminUrl}/`, { header: "x-content-type-options", value: "200 nosniff" });
await check("CORS allows the dashboard", `${apiUrl}/v1/admin/jobs`, { ...cors, value: `204 ${adminUrl}` }, preflight(adminUrl));
await check("CORS refuses another origin", `${apiUrl}/v1/admin/jobs`, { ...cors, value: "204 -" }, preflight("https://example.com"));
await check("admin data needs a session", `${apiUrl}/v1/admin/jobs`, { value: "401" });
await check("development sign-in is off", `${apiUrl}/v1/auth/dev`, { value: "404" }, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ email }) });

note(clientId ? "Google sign-in: configured. NOT verified until you sign in yourself." : `Google sign-in: NOT configured, so nobody can sign in to the dashboard yet. Create a Web OAuth client with the origin ${adminUrl} and run again with --google-client-id.`);
note("Paid services: none used by this script (Workers, D1, KV and static assets on the free plan).");
note(failures ? `Finished with ${failures} failed checks.` : "Finished: all checks passed.");
saveReport();
process.exit(failures ? 1 : 0);
