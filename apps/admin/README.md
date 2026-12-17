# JOBY Admin (Flutter Web)

The administration dashboard: overview, jobs, job editor, review queue,
categories, administrators, analytics, activity log and job sources, in English
and Arabic. All data comes from the JOBY Web API (`apps/api`). It has no
connection to the mobile app or its backend.

## Run it on this computer

Start the API first (`apps/api/README.md`), then:

```bash
cp env/example.json env/local.json   # once
flutter pub get                      # also generates the localizations
flutter run -d chrome --web-port 8080 --dart-define-from-file=env/local.json
```

The port matters: the API only answers the origins in `ADMIN_ORIGINS`.

| Value | Meaning |
|---|---|
| `API_URL` | Address of the API |
| `GOOGLE_CLIENT_ID` | OAuth web client ID. Public, not a secret. Shows "Sign in with Google" |
| `DEV_SIGN_IN` | Shows the email-only sign-in. The API accepts it only on localhost in development |

Never put a secret in these files: everything is compiled into public
JavaScript.

## Check and build

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/production.json
```

`env/production.json` holds the deployed `API_URL` and `GOOGLE_CLIENT_ID`, and
no `DEV_SIGN_IN`.

To try a release build locally with the security headers a host must send
(`security-headers.json`), from the repository root:

```bash
node scripts/serve-admin.mjs   # http://localhost:8080
```

## Layout

- `lib/core`: configuration, API client, DI, routing, localization, widgets
- `lib/features/<name>/{data,domain,presentation}`: `data` holds the API
  repositories
- `test/fakes`: in-memory repositories used by the widget tests only
- Theme, fonts and logo come from `packages/flutter_design_system`. Do not style
  with literal colors here.

The API enforces every rule. Checks in this app are for guidance only.
