# JOBY

A recruitment platform in one repository: a public job website, an administration
dashboard, an API with its own database, and a collector that proposes jobs for
review. The web platform runs on the free Cloudflare plan and is completely
separate from the mobile app's backend.

Copyright © 2026 Menna Elwan. All rights reserved.

| Website | Dashboard |
|---|---|
| ![Website, English](docs/screenshots/web-home-en.png) | ![Dashboard overview](docs/screenshots/admin-overview.png) |

## What is in it

| Folder | What it is |
| --- | --- |
| [`apps/web`](apps/web/README.md) | Next.js public website: browse, search, filter and share jobs, no sign-in. Arabic and English |
| [`apps/admin`](apps/admin/README.md) | Flutter Web dashboard: jobs, review queue, categories, administrators, analytics, feedback, activity log |
| [`apps/api`](apps/api/README.md) | Cloudflare Worker (Hono) with a D1 database: public API, administrator API, ingestion API |
| [`apps/collector`](apps/collector/README.md) | Reads allowed job feeds and sends suggestions for review |
| [`apps/mobile`](apps/mobile/README.md) | The existing Flutter app for job seekers and companies, with its own backend. Untouched by the web platform |
| [`packages/`](docs/design/DESIGN_SYSTEM.md) | Design tokens and the shared Flutter design package |

## How it fits together

```mermaid
flowchart LR
  V([Visitor]) --> W["Website<br/>Next.js"]
  A([Administrator]) --> D["Dashboard<br/>Flutter Web"]
  W -->|public API| API["API<br/>Cloudflare Worker"]
  D -->|administrator API<br/>Google sign-in| API
  C["Collector<br/>local script"] -->|suggestions only<br/>own secret| API
  API --> DB[("D1 database")]
  API --> KV[("KV: company logos")]
  API -.->|optional: read PDF or text| G["Gemini<br/>free tier"]
  M["Mobile app<br/>own backend"] -.- X(("no connection"))
  X -.- API
```

The mobile app and its backend are never touched by the web platform.

### How a job goes live

```mermaid
flowchart LR
  S1["Collector feed"] --> R
  S2["PDF / text import"] --> R
  S3["Written by hand"] --> DR
  R["Review queue<br/>(pending suggestion)"] -->|administrator approves| DR["Draft"]
  DR -->|administrator publishes| P["Published<br/>public or locked"]
  P -->|closing date passes<br/>or administrator closes| E["Expired"]
  P --> AR["Archived"]
  E -->|renew| P
```

Nothing reaches visitors without an administrator's decision. A locked job shows
only its card: its details are never sent to the browser.

## Features

- **Nothing is published by itself.** Suggestions from the collector or from an imported
  PDF or text file wait in the review queue until an administrator approves them.
- **Locked jobs** show only their card publicly. Their details never leave the API.
- **Closing date is optional.** A job without one stays listed until an administrator closes it.
- **Import** jobs from a PDF, `.txt` or `.md` file with the free Gemini model (optional).
- **Feedback form** on the website; messages appear in the dashboard under Feedback.
- **Arabic and English**, right to left and left to right, responsive, one design language.
- **Version number** of each deployment in the website footer and the dashboard.

## Screenshots

### Website

| | |
|---|---|
| ![Arabic](docs/screenshots/web-home-ar.png) | ![Job details](docs/screenshots/web-job-details.png) |
| ![Locked job](docs/screenshots/web-job-locked.png) | ![Share](docs/screenshots/web-share.png) |
| ![Feedback](docs/screenshots/web-feedback.png) | ![Phone](docs/screenshots/web-mobile.png) |

### Dashboard

| | |
|---|---|
| ![Sign in](docs/screenshots/admin-sign-in.png) | ![Jobs](docs/screenshots/admin-jobs.png) |
| ![Editor](docs/screenshots/admin-editor.png) | ![Review](docs/screenshots/admin-review.png) |
| ![Feedback](docs/screenshots/admin-feedback.png) | ![Analytics](docs/screenshots/admin-analytics.png) |
| ![Administrators](docs/screenshots/admin-admins.png) | ![Activity log](docs/screenshots/admin-audit.png) |

## Start

1. **Run it locally** (no online account, no payment): [Local setup](docs/development/LOCAL_SETUP.md).
2. **Publish it** on the free Cloudflare plan: one command, see [Deployment](docs/operations/DEPLOYMENT.md).

```bash
FLUTTER=/path/to/flutter node scripts/deploy.mjs --email you@example.com --name "Your Name" --google-client-id <id>
```

The script runs every test first, applies database migrations, deploys the API,
website and dashboard, and checks them live. It uses no paid service.

## What is committed and what stays private

See [Repository contents](docs/development/REPOSITORY_CONTENTS.md). In short: source,
migrations, tests and documentation are committed. Secrets, keys, local settings,
build output and the ids of your own Cloudflare account are not.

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
- [Screenshots: how to take them](docs/screenshots/README.md)

## Credits

Built by [Menna Elwan](https://www.linkedin.com/in/menna-elwan/) with
[Ismail Magdy](https://www.linkedin.com/in/ismailmagdy021/).
