# JOBY

**A Gamified Recruitment Platform for Mobile**

---
[JOBY Website](https://joby-site.vercel.app/)

---
<img width="1080" height="710" alt="joby" src="https://github.com/user-attachments/assets/f56a3658-1c08-4f2c-bc61-6de0aea4ba79" />

---

## Table of Contents

1. [Executive Summary](#executive-summary)
2. [Technology Stack](#technology-stack)
3. [Module A -- Job Seeker (Talent) Application](#module-a----job-seeker-talent-application)
4. [Module B -- Company (Employer) Application](#module-b----company-employer-application)
5. [Database Schema (Supabase)](#database-schema-supabase)
6. [Architecture Overview](#architecture-overview)
7. [Installation and Setup](#installation-and-setup)

---

## Executive Summary

JOBY is a cross-platform mobile recruitment application built with Flutter that pairs structured talent discovery with gamified engagement. Both **Job Seekers** and **Companies** operate within a single codebase, each with a dedicated navigation shell, state management, and Supabase-backed workflows.

Job seekers build verified profiles with cascading `Job Category -> Job Title` selection, geolocation, and PDF resume previews, earn points from daily check-ins and 4 daily mini-games, and spend points in the Rewards Store on **Profile Crowns** (which boost employer discovery ranking) and interactive custom-painted **Pixel Pets**. Companies browse candidates ranked by `profile_crowns`, filter by category and experience level, bookmark talent, and inspect full profiles and CVs.

The codebase follows **Clean Architecture** (`data / manager / presentation`) with **BLoC / Cubit** state management and **GetIt** dependency injection.

---

## Technology Stack

| Category                 | Technology                                                       |
| :----------------------- | :--------------------------------------------------------------- |
| **Framework**            | Flutter (Dart SDK ^3.11.1)                                       |
| **Backend & Core**       | Supabase (Auth, PostgreSQL, Storage), Firebase Core              |
| **State Management**     | flutter_bloc (Cubit) + Equatable                                 |
| **Dependency Injection** | GetIt                                                            |
| **Responsive UI**        | flutter_screenutil                                               |
| **Loading & Animation**  | Skeletonizer, Lottie, Confetti, Thanos Snap Effect, CustomPainter |
| **Audio & Media**        | Audioplayers, Cached Network Image, Image Picker, Image Cropper  |
| **Maps & Geolocation**   | flutter_map, latlong2, Geolocator, Geocoding                     |
| **Notifications**        | flutter_local_notifications, timezone                            |
| **Local Storage**        | SharedPreferences, Flutter Secure Storage                        |
| **Auth & Utilities**     | Google Sign-In, Dartz, URL Launcher, File Picker, PDF Viewer     |
| **Offline & Config**     | flutter_offline, connectivity_plus, flutter_dotenv (.env)        |
| **Typography**           | Poppins, BrunoAceSC                                              |

---

## Module A -- Job Seeker (Talent) Application

### Key Features

- **4-Tab Bottom Navigation**: Clean bottom bar in `UserRootScreen` with `Profile`, `Points`, `Store`, and `Settings`.
- **Smart Profiles & Cascading Job Selection**:
  - Profile setup (`UserInfoScreen`) and editing (`EditProfileScreen`) enforce strict `Job Category -> Job Title` selection across 17 categories mapped in `JobSuggestions` (`lib/core/helpers/job_suggestions.dart`), with normalized `"Mid Level"` and `"On Site"` labels.
  - Native OS location permissions via `Geolocator` with reverse-geocoded English city/governorate names (`LocationHelper`), PDF resume upload/viewer, social links, and `HomeTotalProfileCrownContainer` displaying `profile_crowns` on `UserHomeScreen`.
- **Daily Mini-Games Hub & Server-Synced Cooldowns**:
  - 4 playable mini-games (`Spin & Win`, `Catch The Logo`, `Memory Match`, `Logo Puzzle`) resetting strictly at `12:00 AM` local midnight.
  - Completion dates are persisted in Supabase (`seekers.games_played_dates` JSONB map) alongside `SharedPreferences` to enforce cooldowns across devices and reinstalls.
- **Rewards Store (`Profile Crowns` & `Pixel Pets`)**:
  - **Profile Crowns**: Spend `100` points to mint `1` Profile Crown (`total_points -= 100`, `profile_crowns += 1`), boosting ranking in Company discovery.
  - **Pixel Pets**: Unlock 5 custom-painted (`CustomPainter`) pixel companions (`Pixel Cat` 1,000 pts, `Pixel Puppy` 1,500 pts, `Pixel Owl` 2,000 pts, `Pixel Fox` 2,500 pts, `Pixel Dragon` 3,000 pts).
  - Minting crowns and unlocking new pets trigger multi-color `ConfettiWidget` celebrations without blocking dialogs.
- **Interactive Screen Companions (`JOBY Buddy` & `Pixel Pets`)**:
  - Managed by `CompanionStage` with drag-and-fling physics, 4-edge screen ricochet, squash-and-stretch hops, and single-word speech bubbles.
  - Strict mutual-exclusion toggle in the Rewards Store header: either **JOBY Buddy** solo (with 2-stage tap audio reactions) or **1-2 Pixel Pets** equipped together (which pause and exchange single-word conversations when meeting on screen).
- **Two-Stage Profile Views Notifications**:
  - Unseen company profile views display a red dot on the `Settings` bottom nav icon (`Stage 1`), clear the dot and show the unseen count badge on the `Profile Views` row inside `Settings` (`Stage 2`), and remove the badge completely once `ProfileViewsScreen` is opened (`Stage 3`).
- **Settings & Smart Reminders**: Profile visibility toggle (`seekers.is_visible`), daily notification toggles (`LocalNotificationService`), one-time Supabase-backed app rating (`app_ratings`), Feedback, About Us, and Logout.

### Walkthrough

https://github.com/user-attachments/assets/3fd65718-e701-41b6-9e45-d6bd2263997d

### Directory Structure

```text
lib/features/users/
|-- company_view/       # Seeker preview of how companies view their profile
|-- edit_profile/       # Profile editing with cascading JobSuggestions & CV/avatar upload
|-- games/              # Mini-games hub, 4 games, and Supabase-synced daily cooldowns
|-- home/               # UserHomeScreen, collapsing header, crowns badge, map & PDF viewer
|-- notification/       # LocalNotificationService (daily reminders & streaks)
|-- points/             # PointsScreen, economy overview & daily check-in celebration
|-- profile_views/      # ProfileViewsScreen & two-stage unseen view tracking
|-- robot/              # JobyPixelBuddy, PixelPetPainter & CompanionStage physics/dialogue
|-- root/               # UserRootScreen (4-tab navigation + CompanionStage overlay)
|-- settings_users/     # User settings, visibility toggle, profile views entry & app rating
|-- store/              # Rewards Store (Profile Crowns minting & Pixel Pets shop)
|-- user_info/          # Multi-step onboarding setup & UserInfoModel
```

---

## Module B -- Company (Employer) Application

### Key Features

- **Profile Crown Ranking & Long-Press Preview**:
  - `CompanyHomeRepoImpl` queries visible seekers (`is_visible = true`) ordered by `profile_crowns` descending.
  - Long-pressing any `SeekerCard` opens `SeekerPreviewOverlay` showing the candidate's `profile_crowns` count with `ProfileCrownIcon` (raw seeker points are never exposed to companies).
- **Compact Category & Experience Level Filtering**:
  - `CategoryFilterBar` shows `All` + 4 pinned categories + a `More` modal bottom sheet displaying all 17 `JobSuggestions` categories with dedicated icons (promoting any selected category next to `All`).
  - `LevelFilterBar` sits directly below for combined in-memory filtering across `All Levels`, `Junior`, `Mid Level`, `Senior`, and `Lead`, with a Lottie empty state (`assets/lotties/no_data.json`) and standardized `RefreshIndicator`.
- **Saved Candidates & Talent Details**: Bookmark candidates to `saved_profiles`, inspect full profiles/CVs in `TalentDetailsScreen` (which records `profile_views`), and manage company info and ratings in `CompanySettingsScreen`.

### Walkthrough

https://github.com/user-attachments/assets/6da4b6c3-bbdb-481c-a95b-5781fc551fa5

### Directory Structure

```text
lib/features/company/
|-- company_info/       # Initial company onboarding & logo upload
|-- home/               # CompanyHomeScreen, CategoryFilterBar, LevelFilterBar & SeekerCard
|-- root/               # CompanyRootScreen bottom navigation shell
|-- saved/              # Shortlisted / bookmarked candidates
|-- settings_company/   # Company profile editing, one-time app rating & logout
|-- user_details/       # TalentDetailsScreen (full profile, CV viewer & view recording)
```

---

## Database Schema (Supabase)

| Table            | Purpose                                                                                                                                         |
| :--------------- | :---------------------------------------------------------------------------------------------------------------------------------------------- |
| `seekers`        | Job seeker profiles: `id`, `name`, `job_category`, `job_title`, `level`, `work_type`, `whatsapp`, `linkedin`, `github`, `behance`, `cv_url`, `avatar_url`, `location_name`, `latitude`, `longitude`, `total_points`, `profile_crowns`, `unlocked_pets`, `active_pets`, `games_played_dates`, `last_check_in`, `is_visible` |
| `companies`      | Employer accounts: `id`, `name`, `avatar_url`, and organization metadata                                                                        |
| `saved_profiles` | Company candidate bookmarks (`company_id`, `seeker_id`)                                                                                         |
| `profile_views`  | Profile view events (`company_id`, `seeker_id`, `viewed_at`)                                                                                    |
| `app_ratings`    | One-time user/company app ratings keyed by `user_id`                                                                                            |
| `feedback`       | In-app user and company feedback submissions                                                                                                    |

---

## Architecture Overview

```text
lib/
|-- core/
|   |-- di/             # GetIt service locator (dependency_injection.dart)
|   |-- errors/         # Centralized Supabase & network ErrorHandler
|   |-- helpers/        # JobSuggestions, LocationHelper, extensions, spacing & constants
|   |-- routes/         # AppRouter & Routes definitions
|   |-- themes/         # AppColors & theme configuration
|   |-- widgets/        # AppSkeletonizer, CustomFeedbackDialog, ProfileCrownIcon, etc.
|-- features/
|   |-- common/         # about_us, auth, feed_back, forgot_password, on_boarding
|   |-- company/        # Employer experience
|   |-- users/          # Job Seeker experience
```

- **State Management**: All business logic lives in `Cubit` classes consuming repository abstractions (`Either<String, T>` via `dartz`).
- **Loading & Feedback**: Screen-level loading states use `AppSkeletonizer` (`package:skeletonizer`) wrapping real layouts; modal alerts use `CustomFeedbackDialog`.

---

## Installation and Setup

### Prerequisites

- Flutter SDK (Dart ^3.11.1)
- Configured Supabase project (Auth, PostgreSQL, Storage) and Firebase configuration
- Android Studio or Xcode

### Steps

1. **Clone the repository**

```bash
git clone https://github.com/Ismail-Magdy/joby.git
cd joby
```

2. **Create `.env` in the project root**

```text
SUPABASE_URL=your_supabase_project_url
SUPABASE_ANON_KEY=your_supabase_anon_key
```

3. **Install dependencies and run**

```bash
flutter pub get
flutter run
```

4. **Production builds**

```bash
flutter build appbundle --release
flutter build ios --release
```

---

> **Maintained by Ismail Magdy**
> [GitHub](https://github.com/Ismail-Magdy) -- [LinkedIn](https://www.linkedin.com/in/ismailmagdy021) -- [Behance](https://www.behance.net/ismailmagdy4)
