# JOBY

A gamified recruitment platform. This repository is a monorepo: each application
has its own dependencies, lock file and configuration.

| Folder | What it is | Docs |
| --- | --- | --- |
| `apps/mobile` | Flutter app for job seekers and companies (Android, iOS) | [README](apps/mobile/README.md) |
| `apps/admin` | Flutter Web admin dashboard (UI on sample data, not compiled yet) | [README](apps/admin/README.md) |
| `apps/web` | Next.js public website (UI on sample data) | [README](apps/web/README.md) |
| `packages/` | Design tokens and the shared Flutter design package | [Design system](docs/design/DESIGN_SYSTEM.md) |
| `supabase/` | Database migrations and functions (none yet) | [README](supabase/README.md) |
| `docs/`, `scripts/` | Documentation and verification script | |

## Run

Run each application from its own folder.

```bash
# Mobile (needs apps/mobile/.env)
cd apps/mobile && flutter pub get && flutter run

# Admin
cd apps/admin && flutter pub get && flutter run -d chrome --dart-define-from-file=env/local.json

# Website
cd apps/web && npm ci && npm run dev
```

Verify everything from the repository root:

```bash
scripts/verify.sh            # or: scripts/verify.sh mobile|design|admin|web
```

## Documentation

- [Local setup](docs/development/LOCAL_SETUP.md)
- [Environment variables](docs/development/ENVIRONMENT_VARIABLES.md)
- [Verification](docs/development/VERIFICATION.md)
- [Architecture](docs/architecture/MONOREPO_ARCHITECTURE.md)
- [Open decisions](docs/architecture/OPEN_DECISIONS.md)
- [UI status and backend proposal](docs/JOBY_UI_AND_BACKEND_REPORT.md) (proposal not approved)
