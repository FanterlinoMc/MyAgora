# Publishing Agora to Google Play — the steps and who does them

Written 2026-10-03 by the team lead. Everything here is checked against the repo
and the live database, not from memory. What only the CTO can do is marked
**CTO**; what a session can do is marked **lead**.

The app is `com.believers.myagoraz`, min SDK 24, target SDK 36, named **Agora**.
Version `1.0.0+1` in `pubspec.yaml`.

---

## 1. The signing key — **CTO**, and nothing else can start without it

With no `android/key.properties`, a release build is signed with the **debug**
key: it installs by sideloading, and Play refuses it. Claude does not generate or
handle signing keys, so these two steps are yours alone.

**Back the keystore up before you build anything with it.** If it is lost, you
cannot update this app again under the same listing without Google's key-reset
process, which is days of waiting at best.

```bash
# 1. Create the keystore. Run it from anywhere; keep the file OUT of the repo.
#    Use a long passphrase and store it in your password manager.
keytool -genkey -v \
  -keystore "$HOME/agora-upload-key.jks" \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias agora-upload
```

`keytool` is in the JDK Flutter already points at:
`C:\Program Files\Microsoft\jdk-21.0.12.101-hotspot\bin\keytool.exe`.

```properties
# 2. Create android/key.properties with exactly these four keys.
#    Never commit it, never paste it into a chat.
storePassword=<the store password you just chose>
keyPassword=<the key password you just chose>
keyAlias=agora-upload
storeFile=C:/Users/User/agora-upload-key.jks
```

`android/app/build.gradle.kts` reads those four names and switches the release
build from the debug key to yours the moment the file exists — no code change.
Use forward slashes in `storeFile` even on Windows.

## 2. The Android Maps key — **CTO**

`MAPS_API_KEY` is unset, so **map tiles will not draw on Android**: Near me and
the checkout location step show an empty map. Put the key in
`android/local.properties`:

```properties
MAPS_API_KEY=<your Android-restricted Maps key>
```

Restrict it in the Google Cloud console to this Android app: package
`com.believers.myagoraz` plus the SHA-1 of the keystore above
(`keytool -list -v -keystore "$HOME/agora-upload-key.jks" -alias agora-upload`),
and enable **Maps SDK for Android** on it. The web key is a separate key and
still needs the Geocoding API enabled (CLAUDE.md, Pending).

## 3. Account deletion — **done 2026-10-03**

`supabase/migrations/20260921_delete_my_account.sql` is **applied**. Play requires
a working in-app deletion path for any app with accounts, and reviewers test it,
so this was a launch blocker; it is closed.

Verified live: the function exists with the `(boolean, boolean)` signature that
cannot name anyone but its caller, runs as `postgres`, is callable by
`authenticated` and refused to `anon`, and its `account_deletion_requests` table
has RLS with a read-own policy. `postgres` can delete from `auth.users` and
`storage.objects`, so one call removes the data, the sign-in record **and** the
profile and review photos — **no edge function is needed**, which had been the
open question.

Two residues to know about, both reported by the function itself: the other side
of a chat keeps its own copy of the conversation, and a completed order stays
with the shop with the person removed from it. Both are described in the
rewritten privacy policy.

**Still worth one device test** (see the test script): delete a throwaway account
and confirm the app signs out, the row lands in `account_deletion_requests` with
`completed_at` set, and the profile photo URL returns 404 afterwards.

## 4. Version numbers — **CTO**, one rule

`versionCode` and `versionName` come from `pubspec.yaml`'s `version: 1.0.0+1`:
`1.0.0` is the name a user sees, `+1` is the build number Play counts.

- **Every upload needs a build number higher than any you have uploaded before**,
  on any track, a test track included. Play rejects a reused one, and an
  uploaded build cannot be deleted to free its number.
- So bump `+1` → `+2` → `+3` per upload, and change `1.0.0` only when you want
  users to see a new version name.

## 5. What the lead runs, in order

1. `bash tool/team_verify.sh` and one `flutter analyze lib/` (baseline: 0 errors,
   0 warnings, 52 infos).
2. `flutter build appbundle --release`, detached as CLAUDE.md requires. Roughly
   25–60 minutes with R8; never alongside a web build on this machine.
3. `node tool/check_so_alignment.mjs build/app/outputs/bundle/release/app-release.aab`
   — proves the 16 KB page alignment Android 15 needs, which Play checks.
4. Read the merged manifest from the build and confirm the permissions are only:
   INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, WAKE_LOCK, VIBRATE,
   POST_NOTIFICATIONS. A plugin can add one nobody asked for, and Play shows it
   to users.
5. Hand over the `.aab` with its byte size and SHA-256.

## 6. The console work — **CTO**

- **Developer account**, if you have none ($25, once). **If it is a personal
  account rather than a company one, Google requires a closed test with 12
  testers running for 14 days before you may go to production.** Check this
  first: it sets the earliest launch date and no code change can shorten it.
- **Data Safety form** — fill it from `docs/PLAY_DATA_SAFETY.md`, written in that
  form's own categories. Read its section 4 first: six of the seven storage
  buckets are public, so photos are *published*, not merely collected.
- **Privacy policy URL** — `https://myagoraz.com/Privacy` serves the in-app
  policy. Its text is still a 2022 template and is being rewritten; publish the
  rewrite before submitting, because Play compares it with the form.
- **Content rating** questionnaire, **category**, and the **store listing** in
  English and Arabic.
- **Graphics**: a 512×512 icon, a 1024×500 feature graphic, and screenshots.
  Take tablet screenshots too — the café till is designed for a tablet.
- **Reviewer access**: sign-in is Google-only, so a reviewer cannot create an
  account. Put a demo account's credentials in the review notes, or they will
  fail the login and reject the app.

## 7. Known limits — state them in the review notes or accept them

- **Nothing sends push yet.** The device keeps a token (2026-09-26) but there is
  no sender, so a closed app receives nothing. Notifications arrive while the app
  is running.
- **No map tiles until step 2.**
- **iOS has never been built here**, so this is Android only.
- **No screen of this app has been drawn on a real device.** Run the device test
  script on the sideloaded build before the first upload; that is what turns
  "checked statically" into evidence.
