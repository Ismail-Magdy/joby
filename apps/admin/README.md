# JOBY Admin (Flutter Web)

This scaffold has **not been compiled yet**: it was written in an environment
without a Flutter SDK. Verify it before building on it:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --dart-define-from-file=env/local.json
flutter build web --release --dart-define-from-file=env/local.json
```

Create `env/local.json` from `env/example.json` first.

Theme, fonts and logo come from `packages/flutter_design_system`; do not style
with literal colors here.

Layout: `lib/core` (config, DI, routing, localization) and
`lib/features/<name>/{data,domain,presentation}`. Add `data` and `domain`
folders when a feature gets real logic. Planned features: authentication,
dashboard, jobs, categories, administrators, analytics, audit_logs.
