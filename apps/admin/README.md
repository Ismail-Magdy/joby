# JOBY Admin (Flutter Web)

The administration dashboard: overview, jobs, job editor, review queue,
categories, administrators, analytics and activity log, in English and Arabic.

```bash
flutter pub get      # also generates lib/l10n/app_localizations.dart
flutter analyze
flutter test
flutter run -d chrome --dart-define-from-file=env/local.json
flutter build web --release --dart-define-from-file=env/local.json
```

Create `env/local.json` from `env/example.json` first.

To try a release build on this computer with the security headers a host must
send (`security-headers.json`), from the repository root:

```bash
(cd apps/admin && flutter build web --release --no-web-resources-cdn --dart-define=ALLOW_DEMO=true)
node scripts/serve-admin.mjs   # http://localhost:8080
```

## Sample data

There is no backend yet. Every repository is an in-memory sample, and reloading
the page resets it. Sign in with `admin@joby.test` and any password of 8 or more
characters. This sign-in protects nothing: do not deploy it. Release builds
refuse it unless `ALLOW_DEMO=true` is set.

Set `MOCK_STATE` to `empty` or `error` in `env/local.json` to review those
states.

## Connecting Supabase

Implement the repository interfaces in each feature's `domain` folder and change
the registrations in `lib/core/di/injector.dart`. The rules the sample enforces
(administrator session, complete jobs, last administrator, categories in use)
must be enforced by the database or server functions.

## Layout

- `lib/core`: config, DI, routing, localization, shared widgets
- `lib/features/<name>/{data,domain,presentation}`
- Theme, fonts and logo come from `packages/flutter_design_system`. Do not style
  with literal colors here.
