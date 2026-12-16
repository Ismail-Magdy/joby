# Open Decisions

Nothing here is decided. "Default" is what the scaffold does meanwhile.

## Blocking the next phase

1. **The mobile app has no jobs feature.** Locked jobs send visitors to it, but
   there is nothing there to see. Does this release add jobs to mobile, or what
   should the locked-job message promise?
2. **Mobile moved to `apps/mobile`; verification pending.** Flutter analysis,
   builds and the smoke test have not run yet. See `MONOREPO_ARCHITECTURE.md`.
3. **Same Supabase project or separate?** Recommendation in `APP_BOUNDARIES.md`.
4. **Which fields of a locked job are public?** Default: title, company, logo.
   Social previews use a generic description, which differs from the
   requirement that previews include the job description.
5. **Domain.** As far as we know `joby.com` belongs to an unrelated brand.
   Confirm what you own. Default: `SITE_URL`.

## Product

6. Deleting a category that jobs use (block, reassign, or deactivate only).
7. Do expired or closed jobs stay visible, or what does an old share link show?
8. "Closed" is mentioned as an action but is not one of the four statuses.
9. Default website language. Default: English.
10. Arabic typeface (Poppins has no Arabic). Default: system font.
11. Listing impressions tracking. Default: none.
12. Does a locked-job open count as `locked_job_click` only, or also `job_details_view`?
13. Experience levels, job types and work types: exact values. Mobile uses
    Junior, Mid Level, Senior, Lead and labels such as "On Site".
14. Does the new site replace `joby-site.vercel.app`?

## Technical

15. Rich text storage format (affects admin editor and web sanitizing).
16. "Open the app if installed" needs a mobile change (an App Link or an intent
    filter and route); it cannot be done from the website alone.
17. Is the app on Google Play? Release signing uses the debug key.
18. Can one auth account be both an admin and a mobile user?
19. Hosting for the two web apps.
20. Should the mobile app adopt the shared design package, and fix the
    inconsistencies listed in `docs/design/DESIGN_SYSTEM.md`? Default: unchanged.
