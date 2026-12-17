# Backup and restore

## Back up

```bash
cd apps/api
npm run backup -- --remote      # without --remote: the local database
```

Writes `backups/<time>/`: `data.sql`, `logos/` and `logos.json`. Sessions and
rate limit counters are left out. The folder holds administrator addresses and
unpublished jobs: keep it private, off Git, and copy it somewhere other than this
computer.

Do it weekly and before every migration or large edit. The collector's Mac can
run it on a schedule (copy its launchd example and change the command).

## Restore into an empty database

```bash
npm run db:migrate                           # add :remote for production
npm run restore -- backups/<time>            # add --remote for production
```

Restoring over existing rows fails on purpose. For production, create a new D1
database, put its id in `wrangler.jsonc`, migrate, restore, check, deploy. The
old database stays untouched until you delete it.

Rehearse a restore locally now and then:

```bash
mv .wrangler .wrangler.keep && npm run db:migrate && npm run restore -- backups/<time>
# look around with npm run dev, then:
rm -rf .wrangler && mv .wrangler.keep .wrangler
```

Cloudflare also keeps point-in-time history for D1 (`wrangler d1 time-travel`),
for a short period on the free plan. It does not cover logos.
