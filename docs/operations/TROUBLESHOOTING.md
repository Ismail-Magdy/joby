# Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Website shows an error page; `/api/health` is 503 | API not reachable. Start it, or check `API_URL` |
| Dashboard: "could not reach the server" | API stopped, wrong `API_URL`, or the dashboard's address is not in `ADMIN_ORIGINS` (use port 8080 locally) |
| Development sign-in answers 404 | `ENVIRONMENT=development` and `DEV_LOGIN=true` are needed in `.dev.vars`, and the API must be on localhost |
| "This account is not an administrator" | Add the address: `npm run admin:add -- email "Name"` (`--remote` in production) |
| Google button missing | `GOOGLE_CLIENT_ID` empty in the dashboard build |
| Google sign-in fails | The page's origin is not authorized on the OAuth client, or the client ids differ |
| Signed out after a while | Sessions end after 30 idle minutes or 8 hours |
| Cannot publish | A company, category, description, apply link and future closing date are required |
| `no such table` | Run `npm run db:migrate` |
| 429 | Too many requests from one address; wait a minute |
| 503 `over_capacity` | A daily free limit; it resets at 00:00 UTC |
| Collector: "answered 401" | `INGEST_SECRET` differs, or is shorter than 32 characters |
| "invalid character" from Flutter or ESLint | macOS `._*` files: `dot_clean -m apps packages` |
| Flutter cannot resolve packages | Run `flutter pub get` inside `apps/admin`, not at the root |
