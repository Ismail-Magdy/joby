# Verification

Run on macOS from the repository root. Logs end in `.log`, which Git ignores.

## Prerequisites

| Check | Command | Expected |
| --- | --- | --- |
| Flutter | `flutter --version` | 3.47.0 or newer |
| Node | `node --version` | v22.18 or newer |
| Toolchains | `flutter doctor` | Android and Xcode entries without errors |
| Mobile config | `ls apps/mobile/.env` | File exists with `SUPABASE_URL` and `SUPABASE_ANON_KEY` (never a service role key) |

With FVM, run `export FLUTTER="fvm flutter"` first.

## Commands

```bash
git status --short -uall > verify-before.log
bash scripts/verify.sh all 2>&1 | tee verify-all.log
git status --short -uall > verify-after.log
```

## Expected results

| Step | Expected |
| --- | --- |
| Token check | `Design tokens are in sync.` |
| Design package and admin `analyze` | `No issues found!` (the admin code has never been compiled, so expect errors on the first run) |
| Admin `test` | `All tests passed!` |
| Admin web build | `Built build/web` |
| Mobile `analyze` | No `error` lines; existing infos and warnings are allowed |
| Mobile debug APK | `Built build/app/outputs/flutter-apk/app-debug.apk` |
| Mobile release APK | `Built build/app/outputs/flutter-apk/app-release.apk` |
| iOS | `Built build/ios/iphoneos/Runner.app` |
| Mobile tests | Skipped: the app has no test files |
| Website | `pass 12`, `fail 0`, `Compiled successfully` |
| Last line of the log | `VERIFY PASSED: all` |
| Git | `verify-after.log` adds only `pubspec.lock` files for admin and the design package |

Flutter may rewrite tracked files (`pubspec.lock`, `ios/Podfile.lock`, Gradle or
Xcode project files). Any such line is something to review before continuing, not
to commit blindly.

## Smoke test

A build does not show the app works. Use **test accounts**: the mobile app talks
to the live project. Run `flutter run` on an Android device or emulator and on an
iOS simulator, then check:

- [ ] Launches past the splash screen
- [ ] Email sign-in and Google sign-in
- [ ] Seeker: home, points, store, settings
- [ ] Company: home with filters, saved, settings
- [ ] Profile photo and CV upload, then the CV opens
- [ ] Location picker shows a map

## If the mobile build fails

The app was not built before it moved to `apps/mobile`, so a failure may not be
caused by the move. Compare with the original layout in a temporary copy:

```bash
git worktree add ../joby-baseline 22138fe
cp apps/mobile/.env ../joby-baseline/.env
(cd ../joby-baseline && flutter pub get && flutter build apk --debug)
git worktree remove --force ../joby-baseline
```

If the same error appears there, it existed before the move.
