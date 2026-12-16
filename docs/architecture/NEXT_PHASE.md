# Next Phase

## Agreed order

1. Export and inspect the real Supabase schema, RLS policies, storage
   configuration and database functions.
2. Propose the backend architecture and get it approved.
3. Only then design jobs and admin tables.

Until step 2 is approved: **no database changes, and the new apps are not
connected to production data.**

## Issues to carry in

| Issue | Detail | Done when |
| --- | --- | --- |
| Locked jobs have nothing to open | The mobile app has no job listings | Product decides: add jobs to mobile, or change the message |
| Supabase security audit | RLS; direct client writes to Points and Crowns; CV access through public URLs; whole seeker rows returned to companies; `check_email_exists` | Each item in audit section 5 is verified and fixed or accepted |
| Production domain unconfirmed | `joby.com` appears to belong to another brand | Owned domain confirmed and set as `SITE_URL` |
| Android release signing | Release builds use the debug key | Upload keystore configured, kept out of Git, release build signed with it |
