# Local Setup

## Versions

| Tool | Version |
| --- | --- |
| Flutter / Dart | >= 3.47.0 / >= 3.13.0 (from the mobile lock file) |
| Java | 17 |
| Node | >= 22.18 |

With FVM, use `fvm flutter` wherever `flutter` appears, or
`FLUTTER="fvm flutter" scripts/verify.sh`.

## Mobile

```bash
cd apps/mobile
# create .env here first, see ENVIRONMENT_VARIABLES.md
flutter pub get
flutter run
flutter analyze
flutter build apk --debug
flutter build apk --release
flutter build ios --debug --no-codesign   # macOS only
```

Open `apps/mobile` (not the repository root) in Android Studio or VS Code. Open
`apps/mobile/ios/Runner.xcworkspace` in Xcode. There are no mobile tests.

## Admin

```bash
cd apps/admin
cp env/example.json env/local.json
flutter pub get
flutter run -d chrome --dart-define-from-file=env/local.json
flutter analyze && flutter test
flutter build web --release --dart-define-from-file=env/local.json
```

Commit the generated `pubspec.lock`.

## Public web

```bash
cd apps/web
npm ci
cp .env.example .env.local
npm run dev
npm run lint && npm run typecheck && npm test && npm run build
npm start
```

## Everything

See `VERIFICATION.md` for expected results.

```bash
scripts/verify.sh            # or: scripts/verify.sh mobile|design|admin|web
```

On this external drive, macOS metadata files (`._*`) have appeared next to new
files. They are binary and break ESLint, and can break Flutter tooling. Git and
ESLint ignore them, and `scripts/verify.sh` removes them from `apps/` and
`packages/`. If you run Flutter by hand and see "invalid character" or ARB
errors, run `dot_clean -m apps packages`, or move the repository to the internal
disk.
