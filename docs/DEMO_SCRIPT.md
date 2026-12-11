# Discussion & Demo Script (≈ 10 minutes)

Run it once the day before, on the same phone and Wi-Fi you will use.

## Before the discussion

- [ ] App installed on a **real phone** (or emulator) and signed **out**.
- [ ] Firebase console open on a laptop: **Authentication**, **Firestore → users**, **Realtime Database → announcements**.
- [ ] A second account ready (e.g. `demo2@uni.edu.eg`) to show "email already in use".
- [ ] 3–4 classes already in the schedule of the demo account (so the Home screen isn't empty).
- [ ] A working image URL copied (e.g. `https://picsum.photos/seed/smartcampus/300`).
- [ ] `flutter test` passes — have the terminal output ready to show.

## The demo — one requirement at a time

| # | Who | Say | Do |
|---|---|---|---|
| 1 | Member 5 | "Five main tabs in a bottom navigation bar; the other screens open with named routes." | Tap through Home → Schedule → News → Campus → Profile. Open Settings. |
| 1 | Member 5 | "The layout adapts to large fonts." | Phone Settings → Display → Font size **max** → back to the app → scroll Login/Schedule. Restore size. |
| 2 | Member 1 | "Errors are clear." | Sign out. Log in with a wrong password → *"Incorrect email or password"*. Register with an existing email → *"An account already exists…"*. |
| 2 | Member 1 | "Registration and login." | Register a new account → lands on Home. |
| 3 | Member 1 | "A Firestore document is created with the uid as ID." | Show console → Firestore → `users/<uid>` with **name, email, photoUrl, createdAt**. |
| 3 | Member 1 | "Photo is just a URL — no Storage." | Profile → Edit → paste URL → live preview → Save. Show console updated. Then type a broken URL → initials appear. |
| 2 | Member 1 | "Session persists." | Swipe the app away → reopen → still signed in. |
| 4 | Member 2 | "Announcements update instantly." | In the console, **add** a child under `announcements` (title, body, timestamp) → appears on the phone with no refresh. **Edit** the title → changes live. **Delete** → disappears. |
| 4 | Member 2 | "Also from inside the app." | News → New → publish → edit → delete. |
| 5 | Member 3 | "Schedule is stored in Hive and works offline." | Turn on **airplane mode**. Close and reopen the app. Schedule → add a class, edit it, swipe to delete, Undo. |
| 6 | Member 4 | "Clear error when there's no internet." | Still offline → Campus tab → *"You are offline"* + Try again. |
| 6 | Member 4 | "Live data from a REST API." | Turn airplane mode off → Try again → spinner → weather + 7-day forecast. |
| 5 | Member 3 | "Settings are saved with SharedPreferences." | Settings → Dark + °F → close app fully → reopen → still dark, weather in °F. |
| – | Member 6 | "Automated tests." | Show `flutter test` output (53 tests passing). |

## Questions you may be asked (and short answers)

**Why Firestore for profiles but Realtime Database for announcements?**
Profiles are structured documents read by key and queried later — a natural fit for Firestore's document model and rules with field validation. Announcements are a single, frequently-changing list that every client listens to; RTDB streams the whole tree with very low latency and is cheaper for many small real-time reads on the free plan.

**How does the user stay logged in?**
Firebase Auth stores the refresh token on the device. On start, `authStateChanges()` immediately emits the saved user; `AuthGate` shows Home instead of Login. This works offline too.

**Why Hive instead of SQLite or SharedPreferences for the schedule?**
The schedule is a list of objects; Hive stores typed objects with a `TypeAdapter`, is pure Dart, very fast, needs no SQL schema, and `box.listenable()` rebuilds the UI automatically. SharedPreferences is meant for small key-value settings, not lists of records.

**Why no `build_runner` for Hive?**
We wrote the `TypeAdapter` by hand (`ClassSessionAdapter`). It is ~30 lines, has a version byte for future changes, and removes a code-generation step.

**What happens if you add an announcement while offline?**
The RTDB writes it to the local cache immediately (it appears in the list) and syncs when the connection returns. The app waits 6 s for the server and then shows *"Saved offline — will be published when you're back online"*.

**How do you show the error when there is no internet?**
`WeatherService` catches `SocketException` / `ClientException` → "No internet connection", `TimeoutException` → "took too long", non-200 status → "HTTP 503…", `FormatException` → "unexpected format". The screen shows it with a retry button.

**How is the JSON parsed?**
`jsonDecode` → `Map<String, dynamic>` → `CampusWeather.fromJson`, which builds `CurrentWeather` and zips Open-Meteo's parallel `daily` arrays into a `List<DailyForecast>`. Numbers are read defensively (`num` → `double`).

**What stops a student from editing someone else's profile or announcement?**
Security rules in `firebase/`. Firestore: only `request.auth.uid == uid` can read/update their doc, only `name`/`photoUrl` can change. RTDB: only signed-in users can read; only the author (`authorUid`) can edit/delete.

**How do you handle a broken photo URL?**
`UserAvatar` uses `Image(image: NetworkImage(url))` with an `errorBuilder` (and `frameBuilder` while loading) that returns the initials circle.

**How did you make it accessible?**
Everything is in scrollable lists (no fixed heights), `Wrap` instead of `Row` where text may grow, error text up to 3 lines, Material 3 colour pairs (`onPrimary` on `primary`, etc.), tooltips on every icon button, `Semantics` labels and live regions for errors. A widget test renders the screens at 200 % font on a 360×640 phone and fails on any overflow.
