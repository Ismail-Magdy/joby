#!/usr/bin/env node
// Serves the built admin app on this computer only, with the security headers a
// real host must send. Usage: [API_URL=...] node scripts/serve-admin.mjs [port]
import { createReadStream, readFileSync, statSync } from "node:fs";
import { createServer } from "node:http";
import { dirname, extname, join, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const admin = join(dirname(fileURLToPath(import.meta.url)), "../apps/admin");
const root = resolve(admin, "build/web");
// The policy names the one API origin the dashboard may call.
const apiOrigin = new URL(process.env.API_URL ?? "http://localhost:8787").origin;
const headers = JSON.parse(readFileSync(join(admin, "security-headers.json"), "utf8").replaceAll("{API_ORIGIN}", apiOrigin));
const port = Number(process.argv[2] ?? 8080);

const types = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".wasm": "application/wasm",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".ttf": "font/ttf",
  ".otf": "font/otf",
};

function fileFor(url) {
  let path;
  try {
    path = decodeURIComponent(new URL(url, "http://localhost").pathname);
  } catch {
    return null;
  }
  const file = resolve(root, `.${path.endsWith("/") ? `${path}index.html` : path}`);
  if (file !== root && !file.startsWith(root + sep)) return null;
  try {
    return statSync(file).isFile() ? file : null;
  } catch {
    return null;
  }
}

createServer((request, response) => {
  for (const [name, value] of Object.entries(headers)) response.setHeader(name, value);
  const file = request.method === "GET" || request.method === "HEAD" ? fileFor(request.url ?? "/") : null;
  if (!file) {
    response.writeHead(404).end("Not found");
    return;
  }
  response.writeHead(200, { "Content-Type": types[extname(file)] ?? "application/octet-stream" });
  if (request.method === "HEAD") response.end();
  else createReadStream(file).pipe(response);
}).listen(port, "127.0.0.1", () => console.log(`Admin on http://localhost:${port}`));
