# Environment Variables

Never commit real values. **No app may contain the Supabase service role key**;
it belongs only in server-side functions (none exist yet).

| App | File | Variable | Required | Notes |
| --- | --- | --- | --- | --- |
| Mobile | `apps/mobile/.env` | `SUPABASE_URL` | yes | Project API URL, bundled into the app |
| Mobile | `apps/mobile/.env` | `SUPABASE_ANON_KEY` | yes | Public `anon` key, bundled into the app |
| Admin | `apps/admin/env/local.json` | `SUPABASE_URL` | not yet | Compiled into public JS |
| Admin | `apps/admin/env/local.json` | `SUPABASE_ANON_KEY` | not yet | Compiled into public JS |
| Admin | `apps/admin/env/local.json` | `MOCK_STATE` | no | Sample data: `empty` or `error` |
| Web | `apps/web/.env.local` | `MOCK_JOBS_STATE` | no | Sample data: `empty`, `error` or `slow` |
| Web | `apps/web/.env.local` | `SITE_URL` | in production | Share and Open Graph URLs |
| Web | `apps/web/.env.local` | `SUPABASE_URL` | not yet | Server only |
| Web | `apps/web/.env.local` | `SUPABASE_ANON_KEY` | not yet | Server only |
| Web | `apps/web/.env.local` | `GOOGLE_PLAY_URL` | no | Empty shows "coming soon" |

## Mobile

`lib/main.dart` loads `.env` with `flutter_dotenv` before it starts Supabase, and
`pubspec.yaml` lists the file as an asset. The path is relative to the Flutter
project, so the file must be `apps/mobile/.env`. A build fails if it is missing.

The file is ignored by Git. Anyone can read it from the built app, so it may hold
public values only.

The download page and page metadata are built statically, so set web variables
at build time, not only at start.
