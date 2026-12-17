# Next steps

1. Compile and test the dashboard (`scripts/verify.sh admin`) and walk through
   the checklist in `../development/VERIFICATION.md`.
2. Confirm the free plan limits, then deploy (`../operations/DEPLOYMENT.md`).
3. Product decisions in `OPEN_DECISIONS.md`.

## Issues in the mobile app (not changed by the web platform)

| Issue | Done when |
| --- | --- |
| A Gemini API key is in the Git history | Revoked in Google Cloud |
| Points and Crowns written directly by the client; CVs behind public URLs; `check_email_exists` allows address probing | Row Level Security and functions reviewed in the mobile Supabase project |
| Release builds use the debug signing key | Upload keystore configured, kept out of Git |
| Locked jobs on the website send visitors to the app, which has no job listings | Product decides: add jobs to mobile, or change the message |
