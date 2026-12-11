# Smart Campus App — Final Project Report

Mobile Computing · Fall 2026

Smart Campus is a Flutter app that meets all six mandatory requirements of the Mobile Computing final project: Firebase Authentication, a Firestore user profile, Realtime Database announcements, an offline Hive schedule with SharedPreferences settings, and a live REST API.

| Item | Details |
| --- | --- |
| Course | Mobile Computing — Final Project (Fall 2026) |
| Team name | [Team name] |
| Repository | https://github.com/[user-or-org]/smart_campus |
| Platform | Android and iOS (Flutter 3.27+) |

| Member | Student ID | Main responsibility |
| --- | --- | --- |
| [Member 1] | [ID] | Firebase Authentication and Firestore profile |
| [Member 2] | [ID] | Realtime Database announcements |
| [Member 3] | [ID] | Hive schedule and SharedPreferences settings |
| [Member 4] | [ID] | REST API (Open-Meteo weather) |
| [Member 5] | [ID] | UI, navigation and accessibility |
| [Member 6] | [ID] | Testing, README and report |

---

## 1. Introduction

Smart Campus puts the four things a student checks every day into one app: their class timetable, campus announcements, the weather on campus, and their profile. The timetable keeps working with no internet, because students often lose signal inside lecture halls and basements.

**Target users:** undergraduate students on a single university campus.

**Problem it solves:** schedules live in PDFs or photos, announcements are scattered across groups and notice boards, and most campus apps stop working the moment the connection drops.

### Main features

- **Account:** register, sign in, sign out and reset the password with email and password. The session survives closing the app.
- **Profile:** name and photo stored in Cloud Firestore. The photo is an image URL; initials appear when it is missing or broken.
- **Announcements:** a live feed from the Firebase Realtime Database. New, edited and deleted posts appear on every phone instantly.
- **Schedule:** add, edit and delete classes (course, day, start and end time, room), stored on the phone with Hive. Includes undo, a time-conflict warning and a "happening now" highlight.
- **Campus info:** current weather and a 7-day forecast from the Open-Meteo REST API, plus opening hours of campus facilities.
- **Settings:** light, dark or system theme and °C or °F, saved with SharedPreferences.

### Screens and navigation

The app has 11 screens. Five main tabs sit in a bottom `NavigationBar`; the rest open as named routes through `onGenerateRoute`.

| Screen | Opened from | Route |
| --- | --- | --- |
| Login | App start when signed out | `AuthGate` |
| Register | Login | `/register` |
| Home (dashboard) | Tab 1 | Bottom navigation |
| Schedule | Tab 2 | Bottom navigation |
| Add / Edit class | Schedule, Home | `/schedule/class` |
| Announcements | Tab 3 | Bottom navigation |
| New / Edit announcement | Announcements | `/announcements/form` |
| Campus Info | Tab 4 | Bottom navigation |
| Profile | Tab 5 | Bottom navigation |
| Edit Profile | Profile, Home | `/profile/edit` |
| Settings | Home, Profile | `/settings` |

---

## 2. Architecture overview

The app uses three layers: screens show data, services hold all Firebase, Hive, SharedPreferences and HTTP code, and models convert raw data into Dart objects. Screens never call Firebase directly, which keeps them simple and lets tests replace services with fakes.

```mermaid
flowchart TB
  subgraph Screens
    S1[Login / Register]
    S2[Profile]
    S3[Announcements]
    S4[Campus Info]
    S5[Schedule]
    S6[Settings]
  end
  subgraph Services
    V1[AuthService]
    V2[UserRepository]
    V3[AnnouncementRepository]
    V4[WeatherService]
    V5[ScheduleRepository]
    V6[SettingsController]
  end
  subgraph Cloud["Cloud — needs the internet (Firebase keeps an offline cache)"]
    D1[(Firebase Auth)]
    D2[(Cloud Firestore)]
    D3[(Realtime Database)]
    D4[(Open-Meteo API)]
  end
  subgraph Phone["On the phone — works offline"]
    D5[(Hive box)]
    D6[(SharedPreferences)]
  end
  S1 --> V1 --> D1
  S2 --> V2 --> D2
  S3 --> V3 --> D3
  S4 --> V4 --> D4
  S5 --> V5 --> D5
  S6 --> V6 --> D6
  V1 -. creates profile .-> V2
```

Only the Schedule and Settings columns run entirely on the phone, which is why they keep working in airplane mode. `AuthService` also calls `UserRepository` during registration to create the Firestore profile.

| Layer | Folder | Contents |
| --- | --- | --- |
| Entry point | `lib/main.dart`, `lib/app.dart` | Opens SharedPreferences and Hive, starts Firebase, registers services with `provider`, defines routes and themes |
| Screens | `lib/screens/` | 11 screens grouped by feature |
| Services | `lib/services/` | One class per data source |
| Models | `lib/models/` | `AppUser`, `Announcement`, `ClassSession` (+ Hive adapter), `CampusWeather` |
| Shared | `lib/widgets/`, `lib/utils/`, `lib/config/` | Avatar with initials fallback, error and empty states, validators, error messages, campus settings |

**Start-up order:** SharedPreferences and Hive open first because they never need the network, then Firebase initialises. If Firebase is not configured, a setup screen explains the fix instead of crashing.

---

## 3. Implementation details

Each requirement lives in its own service class, and screens talk only to those services.

### 3.1 Flutter UI and navigation

**Files:** `lib/app.dart`, `lib/screens/home/home_shell.dart`, `lib/theme.dart`, all `lib/screens/*`.

- `HomeShell` holds a Material 3 `NavigationBar` with five destinations and an `IndexedStack`, so each tab keeps its scroll position and loaded data when the student switches tabs.
- Secondary screens use **named routes**. `AppRoutes` defines the names and `onGenerateRoute` builds each page, passing arguments such as the `ClassSession` to edit.
- `AuthGate` is the app's home widget. It listens to the auth state and shows either Login or `HomeShell`.

**Large fonts and contrast.** Every screen is a scrolling `ListView` or `SingleChildScrollView` with no fixed heights. Rows that can grow use `Wrap` or `Expanded`, so a button drops to a new line instead of overflowing. Input error text may wrap to 3 lines (`errorMaxLines: 3`). Only the bottom-bar labels are capped at 1.3× (`TextScaler.clamp`) so five tabs still fit; every other text scales freely. Colours come from `ColorScheme.fromSeed`, whose pairs (for example `onPrimaryContainer` on `primaryContainer`) are designed for readable contrast in both light and dark mode. Icon buttons have tooltips, and error boxes are `Semantics(liveRegion: true)` so screen readers announce them.

### 3.2 Firebase Authentication

**Files:** `lib/services/auth_service.dart`, `lib/screens/auth/*`, `lib/utils/auth_errors.dart`.

- `AuthService` is an abstract class; `FirebaseAuthService` implements it with `createUserWithEmailAndPassword`, `signInWithEmailAndPassword`, `sendPasswordResetEmail` and `signOut`. The abstraction lets widget tests use a fake.
- **Staying signed in:** Firebase Auth stores the session on the device. `AuthGate` is a `StreamBuilder` on `authStateChanges()`, which emits the saved user immediately when the app reopens, so the student lands on Home without logging in again, even offline.
- **Clear errors:** every `FirebaseAuthException` is caught and its `code` is converted by `authErrorMessage()` into a sentence the student can act on. The message appears in a red `ErrorBanner` above the form. Form fields are also validated before Firebase is called.

| Firebase code | Message shown |
| --- | --- |
| `email-already-in-use` | An account already exists for this email. Try signing in instead. |
| `invalid-credential` | Incorrect email or password. Please try again. |
| `wrong-password` | Incorrect password. Try again or reset your password. |
| `weak-password` | That password is too weak. Use at least 6 characters. |
| `invalid-email` | That email address is not valid. |
| `network-request-failed` | No internet connection. Connect and try again. |
| `too-many-requests` | Too many attempts. Please wait a few minutes. |

New Firebase projects enable email enumeration protection, which reports a wrong password and an unknown email both as `invalid-credential`. The app therefore says "Incorrect email or password", which is also the more secure behaviour.

### 3.3 Cloud Firestore — user profile

**Files:** `lib/services/user_repository.dart`, `lib/models/app_user.dart`, `lib/widgets/user_avatar.dart`, `lib/screens/profile/*`.

- Right after registration, `createUserDocument()` writes `users/{uid}`, using the Auth uid as the document ID:

```dart
_db.collection('users').doc(uid).set({
  'name': name.trim(),
  'email': email.trim().toLowerCase(),
  'photoUrl': '',
  'createdAt': FieldValue.serverTimestamp(),
});
```

- If that write ever fails (for example the app is closed mid-registration), `ensureUserDocument()` recreates the document on the next sign-in or when Home opens.
- The profile is read with `doc(uid).snapshots()` and shared with the tabs through a `StreamProvider<AppUser?>`, so Home and Profile update as soon as it is edited.
- **Photo as a URL:** `photoUrl` holds a public image link; nothing is uploaded to Firebase Storage. `UserAvatar` displays it with `Image(image: NetworkImage(url))`.
- **Fallback:** the avatar shows the user's initials (for example "MH" for Mariam Hassan) when the URL is empty, while the image is loading (`frameBuilder`), and when it fails to load (`errorBuilder`). Initials work for Arabic names too.
- **Edit Profile** lets the student change name and photo URL with a live preview, validates that the link starts with `http(s)://`, and saves with `update({'name', 'photoUrl'})`. It also offers a sample image link for quick testing.

### 3.4 Firebase Realtime Database — announcements

**Files:** `lib/services/announcement_repository.dart`, `lib/models/announcement.dart`, `lib/screens/announcements/*`.

Data lives at `announcements/{pushId}` with `title`, `body` and `timestamp` (milliseconds since 1970), plus optional `author` and `authorUid`.

- `watchAll()` maps `ref('announcements').onValue` into a `List<Announcement>` sorted newest first. `onValue` fires once with the current data and again on every add, edit or delete, so the `StreamBuilder` redraws the list instantly without any refresh.
- Announcements can be added in the Firebase console or in the app. In-app posts use `push().set()` with `ServerValue.timestamp`; edits use `update()` and keep the original timestamp; deletes use `remove()`.
- Parsing is forgiving because console entries are typed by hand: `timestamp` may be a number, a numeric string or an ISO date, and children are read through `snapshot.children` so numeric keys such as "1" and "2" also work.
- Disk persistence is on (`setPersistenceEnabled(true)`), so the last list is still shown offline and writes made offline are sent when the phone reconnects.
- Students can edit or delete only their own posts; console posts can be managed from the console.

### 3.5 Offline schedule — Hive and SharedPreferences

**Files:** `lib/models/class_session.dart`, `lib/services/schedule_repository.dart`, `lib/screens/schedule/*`, `lib/services/settings_controller.dart`.

- A class is a `ClassSession` with `courseName`, `day` (1–7), `startMinutes`, `endMinutes`, `room` and `ownerUid`. Times are stored as minutes after midnight so they sort and compare easily.
- `ClassSessionAdapter` is a hand-written Hive `TypeAdapter` (no code generation). It writes a version byte first, so the stored format can change later without losing students' data.
- `ScheduleRepository.open()` runs `Hive.initFlutter()`, registers the adapter and opens the `schedule` box before `runApp`. `save()` uses `box.put(id, session)` for both add and edit, and `delete()` uses `box.delete(id)`.
- The Schedule and Home screens rebuild automatically through `ValueListenableBuilder(box.listenable())`. Classes are grouped by day in Saturday-first order. Swipe-to-delete has an Undo action, and a menu offers the same actions for screen-reader users. A dialog warns when a new class overlaps an existing one.
- **Why it works in airplane mode:** the schedule code never touches the network. Hive reads and writes a file on the phone, and the Firebase session is cached, so the app opens straight into Home with the schedule available.
- **SharedPreferences:** `SettingsController` saves `theme_mode` (system, light or dark) and `temperature_unit` (celsius or fahrenheit). They are read in `main()` before the first frame, so the app starts in the saved theme, and the weather request uses the saved unit.

### 3.6 External REST API — campus weather

**Files:** `lib/services/weather_service.dart`, `lib/models/weather.dart`, `lib/screens/campus_info/campus_info_screen.dart`.

- `WeatherService` calls the Open-Meteo forecast endpoint with the `http` package. The URL is built with `Uri.https` and carries the campus coordinates from `CampusConfig`, the requested current and daily variables, the temperature unit and `timezone=auto`. No API key is needed.
- The JSON body is decoded with `jsonDecode` and parsed by `CampusWeather.fromJson` into three model classes: `CampusWeather`, `CurrentWeather` and `DailyForecast`. Open-Meteo returns daily values as parallel arrays (`time[i]`, `temperature_2m_max[i]`, …), which `DailyForecast.listFromJson` zips into objects. Numbers are read as `num` and converted to `double`, so whole-number values do not crash the parser.
- **Loading:** a `CircularProgressIndicator` with the text "Getting live campus weather…" on first load, and a thin progress bar on refresh. Pull-to-refresh and a refresh button are available.
- **Errors:** each failure becomes a `WeatherException` with a clear message, shown with an icon and a **Try again** button. If older data is already on screen, it stays visible under an error card.

| Failure | Caught as | Message |
| --- | --- | --- |
| No internet / airplane mode | `SocketException`, `ClientException` | No internet connection. Turn off airplane mode or connect to Wi-Fi, then try again. |
| Slow server | `TimeoutException` (12 s) | The weather service took too long to respond. |
| Server error | status ≠ 200 | The weather service returned an error (HTTP 503). |
| Unexpected body | `FormatException` | Received weather data in an unexpected format. |

---

## 4. Justification of technology choices

Each kind of data went to the storage that matches how it is read: private records to Firestore, a shared live feed to the Realtime Database, offline personal data to Hive, small settings to SharedPreferences.

| Technology | Used for | Why this choice | Alternative considered |
| --- | --- | --- | --- |
| **Firebase Authentication** | Register, login, logout, password reset, session | Secure password storage, hashing and token refresh are handled by Google; the session persists on the device with no extra code; the uid it issues becomes the key for every other service and for the security rules. | A custom backend with JWTs — far more work and easy to get wrong. |
| **Cloud Firestore** | User profiles (`users/{uid}`) | Profiles are structured documents fetched by a known key. Firestore's document model, field-level security rules (only the owner, only `name` and `photoUrl` editable) and built-in offline cache suit that exactly, and it scales to queries we may add later (for example, by faculty). | Realtime Database — weaker querying and validation for structured records. |
| **Firebase Realtime Database** | Campus announcements | One shared list that every phone listens to. The Realtime Database streams changes to a JSON tree with very low latency, is billed by bandwidth rather than per document read (cheaper for many small live reads on the free plan), and is easy to edit by hand in the console during the demo. | Firestore snapshots — also live, but every listener re-read costs document reads. |
| **Hive** | Class schedule | Pure-Dart, very fast key-value database that stores typed objects through a `TypeAdapter`. It needs no SQL schema or native setup, works with no network at all, and `box.listenable()` updates the UI automatically. | SQLite (`sqflite`) — needs SQL and migrations for a simple list; SharedPreferences — not meant for lists of records. |
| **SharedPreferences** | Theme mode and temperature unit | The platform's standard store for a few small key-value settings (Android SharedPreferences, iOS NSUserDefaults). Values are available synchronously after start-up, so the app opens in the saved theme with no flicker. | Hive — works, but is more than two strings need. |
| **Open-Meteo API** with `http` | Live campus weather | Free, no API key or sign-up (nothing secret in a public repo), plain JSON over HTTPS, supports °C/°F and local time zones, and gives both current conditions and a forecast in one request. Weather is useful on campus (walking between buildings, outdoor events). | OpenWeatherMap — needs a key; Nager.Date holidays — changes rarely, less to show live. |
| **provider** | Dependency injection, settings state | Small, officially recommended package; lets each screen get its service with `context.read` and lets tests swap in fakes. | Riverpod or BLoC — more structure than this app needs. |

The Firebase free **Spark** plan covers everything used here; Firebase Storage was avoided as the brief requires, by storing the profile photo as a URL.

---

## 5. Testing, accessibility and security

The project ships 53 automated tests (`flutter test`) plus a manual airplane-mode test, and both Firebase databases are protected by security rules.

### Automated tests

| Test file | Tests | What it proves |
| --- | --- | --- |
| `test/utils/utils_test.dart` | 13 | Auth error messages, email/password/URL validators, initials (including Arabic), offline-write helper, relative times |
| `test/models/firebase_models_test.dart` | 7 | Announcement parsing (console-typed timestamps too) and the Firestore `AppUser` mapping |
| `test/models/weather_test.dart` | 6 | JSON → `CampusWeather`, parallel daily arrays, missing blocks |
| `test/services/weather_service_test.dart` | 6 | URL, HTTP 200, no internet, connection error, HTTP 503, bad JSON — with `MockClient` |
| `test/models/class_session_test.dart` | 6 | Time format, overlap, Saturday-first sort, Hive adapter survives a box close/reopen, edit and delete |
| `test/widgets/screens_test.dart` | 6 | Login, Register, Schedule and Settings at 200 % font on a 360 × 640 phone with no overflow; validation; clear auth errors |
| `test/services/settings_controller_test.dart` | 4 | Settings restored after restart; bad saved values ignored |
| `test/widgets/user_avatar_test.dart` | 4 | `NetworkImage` used; initials for empty and broken URLs; screen-reader label |
| `test/widget_test.dart` | 1 | Setup screen shown when Firebase is not configured |

### Manual offline test (airplane mode)

1. Sign in while online, then turn on airplane mode.
2. Close the app completely and reopen it: the student is still signed in.
3. Add, edit and delete classes: every action works and survives another restart.
4. Open Campus Info: "You are offline" with a Try again button.
5. Turn airplane mode off and tap Try again: the weather loads.

### Accessibility checklist

- Tested with the phone's largest font size; widget tests fail on any overflow at 200 %.
- Material 3 colour pairs in light and dark themes; no text placed on images.
- Touch targets at least 48 dp; every icon button has a tooltip.
- Error messages are announced by TalkBack and VoiceOver (`liveRegion`).
- Swipe actions also exist as menu items.

### Security rules (`firebase/`)

- **Firestore:** a student can read and write only `users/{their uid}`. Creation must contain exactly name, email (matching the signed-in account), photoUrl and a server `createdAt`. Updates may change only `name` and `photoUrl`. Deletes are blocked.
- **Realtime Database:** only signed-in users can read announcements. A new post must carry the author's own uid, and only that author can edit or delete it. Every post needs a non-empty title (≤ 120 characters), a body (≤ 2,000) and a numeric timestamp.

---

## 6. Screenshots

Taken from the running app on [device name, Android/iOS version]. Files are in [`docs/screenshots/`](screenshots/).

| Login | Wrong password | Email already in use |
| --- | --- | --- |
| ![Login](screenshots/01_login.png) | ![Login error](screenshots/02_login_error.png) | ![Register error](screenshots/02b_register_error.png) |
| *Req. 1, 2* | *Req. 2 — clear error* | *Req. 2 — clear error* |

| Home | Schedule | Schedule in airplane mode |
| --- | --- | --- |
| ![Home](screenshots/03_home.png) | ![Schedule](screenshots/04_schedule.png) | ![Airplane mode](screenshots/05_schedule_airplane.png) |
| *Req. 1* | *Req. 5 — Hive* | *Req. 5 — offline* |

| Add / Edit class | Announcements | Console edit → phone updates |
| --- | --- | --- |
| ![Class form](screenshots/05b_class_form.png) | ![Announcements](screenshots/06_announcements.png) | ![Console](screenshots/07_announcement_console.png) |
| *Req. 5* | *Req. 4 — live list* | *Req. 4 — instant update* |

| Campus weather | Weather offline | Profile with photo |
| --- | --- | --- |
| ![Campus info](screenshots/08_campus_info.png) | ![Offline](screenshots/09_weather_offline.png) | ![Profile](screenshots/10_profile.png) |
| *Req. 6 — REST API* | *Req. 6 — error message* | *Req. 3 — NetworkImage* |

| Initials fallback | Edit profile | Firestore document |
| --- | --- | --- |
| ![Initials](screenshots/11_profile_initials.png) | ![Edit profile](screenshots/12_edit_profile.png) | ![Firestore](screenshots/13_firestore_users.png) |
| *Req. 3 — fallback* | *Req. 3 — edit* | *Req. 3 — users/{uid}* |

| Dark theme (SharedPreferences) | Largest font size |
| --- | --- |
| ![Dark](screenshots/14_settings_dark.png) | ![Large font](screenshots/15_large_font.png) |
| *Req. 5 — restored after restart* | *Req. 1 — accessibility* |

---

## 7. Conclusion and future work

Smart Campus meets all six requirements in one app and demonstrates when each storage option fits: Firestore for private structured records, the Realtime Database for a shared live feed, Hive for offline personal data, SharedPreferences for small settings, and a REST API for live outside data.

### Challenges and how we solved them

| Challenge | Solution |
| --- | --- |
| Firebase writes never finish while offline, freezing the Save button | `awaitWrite()` waits 6 seconds, then tells the student the change is saved on the phone and will sync later |
| Profile document missing if registration is interrupted | `ensureUserDocument()` recreates it on the next sign-in |
| Console-typed announcements had text timestamps or numeric keys | Forgiving parser and reading `snapshot.children` instead of casting to a Map |
| Five tab labels overflowed at large font sizes | Only the bottom bar caps text at 1.3×; everything else scales fully |
| Wrong-password error looked identical to unknown email | Explained as Firebase email enumeration protection; one clear combined message |

### Future work

- Push notifications for new announcements with Firebase Cloud Messaging.
- An admin role (custom claims) so only staff can post announcements.
- Sync the schedule to Firestore as a backup when online, keeping Hive as the offline source.
- Arabic translation and right-to-left layout.

### References

- [FlutterFire documentation](https://firebase.flutter.dev/docs/overview)
- [Firebase Authentication — password accounts](https://firebase.google.com/docs/auth/flutter/password-auth)
- [Cloud Firestore documentation](https://firebase.google.com/docs/firestore)
- [Firebase Realtime Database documentation](https://firebase.google.com/docs/database)
- [Hive package](https://pub.dev/packages/hive)
- [shared_preferences package](https://pub.dev/packages/shared_preferences)
- [http package](https://pub.dev/packages/http)
- [Open-Meteo forecast API](https://open-meteo.com/en/docs) — weather data under CC BY 4.0
