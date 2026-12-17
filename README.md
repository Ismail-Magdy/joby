# JOBY

A recruitment platform in one repository. Each application has its own
dependencies, lock file and configuration.

| Folder | What it is |
| --- | --- |
| [`apps/mobile`](apps/mobile/README.md) | Flutter app for job seekers and companies, with its own backend |
| [`apps/web`](apps/web/README.md) | Next.js public website |
| [`apps/admin`](apps/admin/README.md) | Flutter Web administration dashboard |
| [`apps/api`](apps/api/README.md) | API and database of the website and dashboard |
| [`apps/collector`](apps/collector/README.md) | Collects job suggestions for review |
| [`packages/`](docs/design/DESIGN_SYSTEM.md) | Design tokens and the shared Flutter design package |

The web platform (web, admin, API, collector) is completely separate from the
mobile app's backend.

## Start from scratch

Follow [Local setup](docs/development/LOCAL_SETUP.md). No online account and no
payment are needed.

## Documentation

- [Architecture and system design](docs/architecture/WEB_BACKEND_ARCHITECTURE.md)
- [Database and ERD](docs/architecture/DATABASE.md)
- [API reference](docs/api/API_REFERENCE.md)
- [Authentication and security decisions](docs/security/AUTH_AND_SECURITY.md) and [security audit](docs/SECURITY_AUDIT.md)
- [Environment variables](docs/development/ENVIRONMENT_VARIABLES.md)
- [Testing](docs/development/VERIFICATION.md)
- [Hosting](docs/operations/HOSTING.md), [deployment](docs/operations/DEPLOYMENT.md), [backup and restore](docs/operations/BACKUP_RESTORE.md)
- [Free tier limits and cost](docs/operations/FREE_TIER_LIMITS.md)
- [Automation and local AI](docs/operations/AUTOMATION.md)
- [Troubleshooting](docs/operations/TROUBLESHOOTING.md)
- [Open decisions](docs/architecture/OPEN_DECISIONS.md)
