# Submission Checklist & Self-Review

## A. Make it run (≈ 1 hour, once)

- [ ] `flutter create . --org com.yourteam --platforms android,ios`
- [ ] `minSdk = 23` and the `INTERNET` permission (README → step 2)
- [ ] Firebase project: Email/Password on, Firestore + RTDB created, both rule files published
- [ ] `flutterfire configure` → app starts without the "Firebase is not configured" screen
- [ ] `flutter analyze` → no errors
- [ ] `flutter test` → all tests pass
- [ ] `lib/config/campus_config.dart` → your campus name and coordinates
- [ ] Team table filled in `README.md`

## B. Evidence

- [ ] All screenshots in `docs/screenshots/` (list in `docs/screenshots/README.md`)
- [ ] `docs/REPORT.md` — replace `[Team name]`, member names, and check every screenshot renders
- [ ] Export the report to PDF too: `docs/Smart_Campus_Report.pdf`

## C. GitHub (public repository)

```bash
cd smart_campus
git init
git add .
git commit -m "Smart Campus app - Mobile Computing final project"
git branch -M main
# Create an EMPTY public repo on github.com first (no README), then:
git remote add origin https://github.com/<user-or-org>/smart_campus.git
git push -u origin main
```

- [ ] Repository is **Public** (Settings → General → Danger Zone → Change visibility)
- [ ] README renders on the repo homepage with screenshots
- [ ] `docs/REPORT.md` (and PDF) are in the repo
- [ ] Every team member has commits (good for the discussion)

> `google-services.json`, `GoogleService-Info.plist` and `firebase_options.dart` hold Firebase *identifiers*, not secrets — committing them is normal for Firebase apps. Your data is protected by the security rules, which is why publishing them matters.

## D. Rubric-aligned self-review

Tick only after you have seen it work on a phone.

| Requirement | Must show | ✔ |
|---|---|---|
| **1 UI & navigation** | ≥ 5 screens | 11 screens |  |
| | Clear navigation | Bottom nav (5 tabs) + named routes |  |
| | Large font still works | Phone font at max, no overflow/cut text |  |
| | Good contrast | Light **and** dark mode readable |  |
| **2 Auth** | Register / login / logout | All three live |  |
| | Stays signed in after restart | Kill app → reopen |  |
| | Clear errors | Wrong password, email already in use, weak password, no internet |  |
| **3 Firestore** | `users/{uid}` on registration | Console shows name, email, photoUrl, createdAt |  |
| | photoUrl as URL + NetworkImage | Paste URL → photo shows |  |
| | Fallback | Empty or broken URL → initials |  |
| | Edit name + photo URL | Edit Profile → Save → console updates |  |
| **4 Realtime DB** | title, body, timestamp | Console shows the fields |  |
| | Instant add / edit / delete | From console, no refresh |  |
| **5 Hive + SharedPreferences** | Add / edit / delete classes | All three |  |
| | Works in airplane mode | Close + reopen offline, still works |  |
| | Setting restored on restart | Dark mode / °F survive restart |  |
| **6 REST API** | `http` package + JSON → model | Show `CampusWeather.fromJson` |  |
| | Loading indicator | Spinner on first load |  |
| | Error + no-internet message | Airplane mode → clear message + retry |  |
| **Report** | Intro, implementation ×6, justification, screenshots | `docs/REPORT.md` |  |
| **Repo** | Public, source, README, report | GitHub link works in a private window |  |

## E. Common last-minute problems

| Symptom | Fix |
|---|---|
| "Firebase is not configured" screen | Run `flutterfire configure` |
| Announcements list spins forever | RTDB not created, or created *after* `flutterfire configure` (re-run it so `databaseURL` is set); check RTDB rules are published |
| `PERMISSION_DENIED` when saving profile | Firestore rules not published, or project uses the old test-mode rules that expired |
| Weather works in debug, fails in release APK | Add `INTERNET` permission to `android/app/src/main/AndroidManifest.xml` |
| Build error mentioning `minSdkVersion` | Set `minSdk = 23` |
| Wrong password shows "Incorrect email or password" instead of "wrong password" | Expected: Firebase *email enumeration protection* hides which one is wrong (more secure). Mention it in the discussion. |
