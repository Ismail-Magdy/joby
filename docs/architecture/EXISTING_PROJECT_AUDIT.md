# Existing Project Audit

Audited 2026-12-16 on branch `feat/web-app` (identical to `origin/master` at
`22138fe`). Based on reading the source. The mobile app was not built or run,
and the Supabase project was not accessed.

The app has since moved to `apps/mobile/`; mobile paths below are relative to
that folder.

## 1. Summary

- One Flutter app (`joby`, `com.ismail.joby`) with two roles: job seeker and company.
- About 26k lines of Dart. No tests, no CI.
- **There is no job-listing feature.** Companies browse seeker profiles; seekers
  earn points and are discovered. Jobs, categories, admins and analytics are new.
- **No schema, migrations, RLS policies or functions are in the repository.**

## 2. Structure and conventions

- `lib/core`: `di`, `errors`, `helpers`, `routes`, `themes`, `widgets`.
- `lib/features/{common,company,users}`: feature folders split into
  `data / manager / presentation`. There is no `domain` layer.
- State: `flutter_bloc` Cubits with `Equatable` states. Results use `dartz` `Either<String, T>`.
- DI: one `initGetIt()` in `core/di/dependency_injection.dart`; repositories are
  lazy singletons, cubits are factories.
- Routing: named routes in `core/routes`, one `onGenerateRoute` switch.
- UI: `flutter_screenutil` (design size 366x815), Poppins, primary `#096DCA`,
  portrait only, English strings hard-coded (no localization, no RTL).

Deviations to know about before reusing code:

- Some cubits, widgets and `main.dart` call Supabase directly.
- `EditProfileRepo` has no interface; several models lack `Equatable`.
- `settings_users_screen.dart.dart` has a doubled extension.

## 3. SDKs and dependencies

- `pubspec.yaml` says Dart `^3.11.1`; `pubspec.lock` requires Dart `>=3.13.0`
  and Flutter `>=3.47.0`. The lock file is the effective requirement.
- Android: Java 17, Gradle 8.14, AGP 8.11.1, Kotlin 2.2.20.
- `font_awesome_flutter` is overridden with an unpinned Git URL (the lock file pins it).
- Firebase: `firebase_core` and `google-services.json` for Android.

## 4. Backend usage (inferred from client code)

Project URL and anon key come from `.env`, bundled as a Flutter asset.

| Object | Used for |
| --- | --- |
| `seekers` | Profiles, points, crowns, pets, game dates, visibility |
| `companies` | `id` (= auth user id), `name`, `email`, `avatar_url` |
| `saved_profiles` | `company_id`, `seeker_id` |
| `profile_views` | `company_id`, `seeker_id`, `viewed_at` |
| `app_ratings` | `user_id`, `rating`, `comment`, `updated_at` |
| `feedback` | In-app feedback |
| RPC `claim_daily_points(p_local_date)` | Daily check-in |
| RPC `check_email_exists(p_email)` | Forgot password |
| Storage `avatars`, `cvs` | Public URLs are generated for both |

Auth: email/password and Google ID token. Deep link
`io.supabase.joby://login-callback`. A user's role is decided by whether a row
exists in `seekers` or `companies`.

## 5. Security items to verify in the Supabase project

The client code permits these; whether the database blocks them is **unknown**.

1. **Rewards are written by the client.** The app updates `total_points`,
   `profile_crowns` and `unlocked_pets` directly. Without column restrictions a
   user could set any value, and crowns drive ranking.
2. **Companies receive whole seeker rows** (`select()`), including
   `total_points`, email and coordinates. Hiding in the UI is not protection,
   and the README states points are never exposed.
3. **CVs use public URLs** named `<userId>.pdf`. If the `cvs` bucket is public,
   anyone with a user id can download that CV.
4. **`check_email_exists`** appears callable before sign-in, which allows
   checking whether an email is registered.
5. **Roles are self-assigned** (a client upserts into `companies` or `seekers`).
   Admin rights must never follow this pattern or rely on `user_metadata`.

Also: the forgot-password and sign-up flows are open to the public, so
"authenticated" must never be treated as "administrator".

## 6. Release readiness

- Android release builds are signed with the **debug key**. This must change
  before publishing to Google Play.
- `.env` is required to build and is not in the repository.
- No web link or scheme opens the app's home screen; only the auth callback exists.

## 7. Reusable for the new apps

Conventions (DI, Cubit, repository pattern), colors, Poppins, `JobSuggestions`
(17 categories and titles), level and work-type labels, and the error-message
mapping approach. The code itself is tied to `screenutil` and mobile plugins, so
only the visual identity is shared so far (`docs/design/DESIGN_SYSTEM.md`).

## 8. Cannot be verified from the repository

Table definitions, keys, constraints, RLS, triggers, function bodies, storage
policies, Edge Functions, auth settings, data volume, whether the app is
published on Google Play, and ownership of any web domain.

To close the gap (read-only):

```bash
supabase link --project-ref <ref>
supabase db dump --schema public -f schema.sql
supabase db dump --schema storage -f storage.sql
```

Then review bucket settings and policies in the dashboard before committing anything.
