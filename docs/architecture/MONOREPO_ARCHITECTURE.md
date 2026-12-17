# Monorepo Architecture

## Layout

```text
joby/
├── apps/
│   ├── mobile/    # Flutter app (Android, iOS)
│   ├── admin/     # Flutter Web
│   ├── web/       # Next.js
│   ├── api/       # Web API and database (Cloudflare Workers, D1)
│   └── collector/ # Job suggestions
├── packages/
│   ├── design_tokens/          # tokens.json and generator
│   └── flutter_design_system/  # theme, fonts, logo, widgets
├── docs/
└── scripts/
```

Each application has its own dependencies, lock file and configuration. There is
no root workspace tool. `packages/` holds only what is really shared: today, the
design system.

## Dependencies between folders

| Application | Depends on |
| --- | --- |
| `apps/mobile` | Nothing outside its folder |
| `apps/admin` | `packages/flutter_design_system` (path dependency) |
| `apps/web` | Nothing at run time; its tokens and assets are generated and committed |
| `apps/api` | Nothing |
| `apps/collector` | The API over HTTP; one test imports the API's test harness |

`packages/design_tokens/generate.mjs` reads the fonts, logo and colors from
`apps/mobile`. It is a development step, not a build dependency of any app.

## Mobile app move

The mobile app moved from the repository root to `apps/mobile/` on 2026-12-16
with `git mv`. All 361 tracked files are exact renames (100% similarity): no
source, asset or platform file changed. Imports use `package:joby/`, and the
relative paths inside the app (assets, Gradle `source = "../.."`,
`firebase.json`) moved together.

Not yet verified: `flutter pub get`, `analyze` and the Android and iOS builds.
The app was not built before the move either, so there is no baseline. See
`docs/development/VERIFICATION.md`.

What changes for developers:

- Run `flutter` commands from `apps/mobile`, and open that folder in the IDE.
- `.env` lives at `apps/mobile/.env`.
- The root `README.md` and `.gitignore` are new files; the mobile ones moved
  with the app. Use `git log --follow <file>` for history.
- Open branches usually merge through Git's rename detection. Files they add
  under the old paths must be moved by hand.

Keep the move in its own commit so Git detects the renames.

Rollback before commit: `git mv` each item in `apps/mobile` back to the root.
The root `README.md` and `.gitignore` must be removed first.
