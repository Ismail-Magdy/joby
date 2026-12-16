# JOBY Design System

The mobile app is the source of truth. It has no central theme: `AppColors` and
`AppTextStyles` are small and most styling is inline in widgets. The values below
were read from that code (not from a running app).

## Where it lives

| | |
| --- | --- |
| Values | `packages/design_tokens/tokens.json` (generates Dart and CSS) |
| Flutter | `packages/flutter_design_system` |
| Web | `apps/web/src/shared/design` |

## Tokens and type

- **Color:** primary `#096DCA`; text `#1E293B` / `#64748B`; white surfaces;
  Material greys for borders; success `#2E7D32`, error `#D32F2F`, warning `#ED6C02`.
- **Fonts:** Poppins (body, 400/500/600/700). BrunoAce SC (app bar, headings,
  navigation, outlined buttons). Arabic uses the system font: neither has Arabic glyphs.
- **Sizes:** 11, 12, 13, 14 (body), 16, 18 (app bar), 20, 24. Mobile scales these
  with `screenutil`; web and admin use them unscaled.
- **Radius:** chip 8, small button 12, input and button 14, card 16, large card
  and dialog 20, sheet 24, navigation 40.
- **Theme:** light only.
- **Scrim:** `#00000080` behind web dialogs and sheets (Flutter's default in mobile).

## Components

| Component | Mobile reference | Rule |
| --- | --- | --- |
| Primary button | `auth_screen` | Filled primary, radius 14, height 50 or 55, 16 bold, flat |
| Outlined button | `custom_google_button` | White, grey border, BrunoAce |
| Destructive | logout dialog | Red, radius 12 |
| Input | `custom_text_field` | Faint grey fill, no border; red border on error |
| Card | `seeker_card`, `settings_group_card` | White; soft shadow (radius 20) or grey border (16) |
| Filter chip | `category_filter_bar` | Pill; selected is filled primary |
| App bar | `custom_app_bar` | White, centered BrunoAce 18, no elevation |
| Home header | `fixed_header_company_home` | Primary block, rounded bottom, white logo |
| Navigation | root screens | Floating primary pill, translucent circle on the active item |
| Dialog | `custom_feedback_dialog` | White, radius 20, tinted icon circle |
| Bottom sheet | category and edit sheets | Radius 24, grey drag handle |
| Empty state | `empty_state_saved_widget` | Gradient circle, 20 bold title |
| Loading | `AppSkeletonizer` | Shimmer, 1.2 s; white spinner inside buttons |
| Icons | throughout | Material icons; SVG logo |

## Platform adaptation

Below 840 px, navigation is the mobile pill. From 840 px, the website uses header
links and the admin a primary-colored side rail.

## Added where mobile had nothing

Hover and pressed states, keyboard focus rings, the web disabled style, the side
rail and the header links. These reuse existing tokens.

## Inconsistencies in the mobile app

The new apps pick one variant; mobile is unchanged.

| Issue | Chosen here |
| --- | --- |
| Inputs: the shared field has no focus border, the company sheet has one | Keep the focus border |
| Success is `#2E7D32` in `AppColors`, `Colors.green` in auth dialogs | `#2E7D32` |
| Button radius 10, 12 and 14; dialog radius 16 and 20 | 14 and 20 |
| Launcher adaptive background is purple `#5F33E1` | Not used |
| `ThemeData` sets no color scheme, so unstyled widgets get Material defaults | Scheme seeded from primary |

Low contrast worth fixing in all apps (below WCAG AA): the input hint color and
the seeker chips (70% primary on light blue).
