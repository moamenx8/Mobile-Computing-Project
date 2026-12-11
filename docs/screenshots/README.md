# Screenshots to capture

Save each file here with exactly this name — `README.md` and `docs/REPORT.md` already link to them.

| File | What to show | Proves requirement |
|---|---|---|
| `01_login.png` | Login screen | 1, 2 |
| `02_login_error.png` | Login with a wrong password → red error box | 2 |
| `02b_register_error.png` | Register with an email that already exists → error box | 2 |
| `03_home.png` | Home dashboard (greeting, today's classes, latest announcements) | 1 |
| `04_schedule.png` | Schedule with 4–5 classes over 2–3 days | 5 |
| `05_schedule_airplane.png` | Schedule with **airplane mode icon visible** in the status bar, after adding a class | 5 |
| `05b_class_form.png` | Add/Edit class form | 5 |
| `06_announcements.png` | Announcements list | 4 |
| `07_announcement_console.png` | Side-by-side: Firebase console RTDB data + phone list updated | 4 |
| `08_campus_info.png` | Campus Info with live weather + forecast | 6 |
| `09_weather_offline.png` | Campus Info in airplane mode → "You are offline" + Try again | 6 |
| `10_profile.png` | Profile with a photo from a URL | 3 |
| `11_profile_initials.png` | Profile with empty/broken photo URL → initials | 3 |
| `12_edit_profile.png` | Edit Profile with live preview | 3 |
| `13_firestore_users.png` | Firebase console → Firestore → `users/{uid}` document with the 4 fields | 3 |
| `14_settings_dark.png` | Settings with Dark theme selected (app in dark mode) | 5 |
| `15_large_font.png` | Any screen with the phone's font size at maximum | 1 |

**Tips**
- Android emulator: camera icon in the side toolbar, or `adb exec-out screencap -p > 03_home.png`.
- iOS simulator: `⌘ + S`.
- Keep the same device for all screenshots (e.g. Pixel 7) so they line up in the report.
