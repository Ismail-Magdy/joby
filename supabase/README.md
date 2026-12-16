# Supabase

Shared backend resources. **Empty on purpose:** the repository never contained a
schema, and none has been guessed.

- `migrations/`: versioned SQL, starting with a baseline dumped from the live project.
- `functions/`: Edge Functions.
- `config.toml` is created by `supabase init`; `seed.sql` comes with the first migration.

Before the first migration:

1. Dump the current schema and storage policies (see the audit, section 8).
2. Commit it as the baseline after checking it contains no data or secrets.
3. Develop changes against a local or staging project.

Never run `supabase db reset --linked` or push migrations to production without
explicit approval.
