# Portulingo 🐓

A free, offline, gamified course for **European Portuguese (pt-PT)**, from absolute beginner (A1) to upper intermediate (B2). It focuses on what you need to *speak* Portuguese as it is spoken in Portugal.

Built with Flutter. Android APKs are on the [Releases](../../releases) page, and the same app runs in the browser at https://portulingo-pt.web.app/app/ (same account and progress).

### Automatic updates with Obtainium

[Obtainium](https://github.com/ImranR98/Obtainium) installs Portulingo straight from this repository's releases and updates it whenever a new one is published. Install Obtainium, then on your phone open **[Add Portulingo to Obtainium](https://apps.obtainium.imranr.dev/redirect?r=obtainium://add/https://github.com/Aras1907/portulingo)**, or add this URL in Obtainium by hand:

```
https://github.com/Aras1907/portulingo
```

Every release has one signed APK, so Obtainium needs no extra settings. The app also tells you, at most once a week, when a newer release is out.

**"Signature mismatch" / signing key error:** releases from 2.1.0 on all share one signing key, but v2.0.0 and builds installed from Android Studio or `flutter run` used a different one, and Android never updates an app across keys. Reinstall once: sign in to your account in the old app so your progress is saved, uninstall it, install from Obtainium, and sign in again. Every later update then installs in place.

> Portulingo is an independent project and is not affiliated with any other language-learning app.

## What's inside

- **44 units, 209 lessons in four CEFR sections**
  - **A1:** greetings, people, food, the city, family, home, numbers and weather.
  - **A2:** shopping, the restaurant, health, work, travel, services, the past and future, daily routine, the imperfect tense, comparisons, requests and phone calls.
  - **B1:** telling stories, the conditional, the subjunctive, renting a flat, job interviews, the SNS (national health service), opinions, travel problems, *por* and *para*.
  - **B2:** the imperfect and future subjunctives, the personal infinitive, reported speech, the passive and the news, bureaucracy, meetings, idioms, argumentation and current affairs.
- **Grammar guidebooks** for every unit, with pt-PT specifics such as pronoun placement, *tu* and *o senhor*, and how pt-PT differs from Brazilian Portuguese.
- **10 exercise types:** picture choice, translation word bank, matching pairs, tap what you hear, listen and type, fill in the blank, typing, speaking (speech recognition), complete the chat, and new-word intros. Every Portuguese word has a tap-to-translate hint.
- **Ouvir e Escrever (listening and typing)** has five modes for each level (A1, A2, B1, B2):
  - dictation
  - spelling of dictated words
  - listening comprehension
  - written translation
  - a mixed session

  An accent keyboard (á à â ã ç é ê í ó ô õ ú) appears wherever you type Portuguese.
- **31 illustrated stories**, plus a pronunciation guide with a sound quiz.
- **Accounts (optional):** sign up with email and password or with Google, reset a forgotten password by email, change your name, avatar or password, sign out, or delete your account. Progress syncs between devices, and the app works fully offline without an account.
- **Weekly leagues** with real learners only, never simulated players. Leagues need an account.
- **No hearts:** mistakes never lock you out.
- **Game features:**
  - XP, streaks, streak freezes and repair
  - gems, and a shop with outfits for the mascot
  - daily and monthly quests, leagues and achievements
  - unit reviews, legendary levels, jump-ahead tests and a placement test
  - daily reminders and dark mode
- **An original cast:**
  - Galo, a rooster from Barcelos
  - Avó Lurdes, a grandmother from Porto
  - Tiago, a student in Lisbon
  - Inês, a barista
  - Sr. Manuel, a tram driver
  - Rita, a fado singer
  - Bolacha, Tiago's cat

Text-to-speech uses the device's **Portuguese (Portugal)** voice. Install it under Android Settings → Text-to-speech.

### Speaking exercises

- **Android:** speech is recognised on the device by [Whisper](https://github.com/openai/whisper) base (int8, MIT) through [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx). The first tap on the mic downloads the model (about 160 MB) once; after that it works offline and no audio leaves the device.
- **Web:** uses the browser's speech recognition (Chrome, Edge, Safari). Brave blocks it.
- After each try you see which words were heard, can tap a missed word to hear it slowly, and on Android can play back your own recording.
- The score says whether your words were **understood**. It does not grade accent or individual sounds, and Whisper does not tell European from Brazilian Portuguese.

On an Android emulator, start it with `tool/run-emulator.sh`: the microphone is off if the emulator runs with `-no-audio` or without host audio.

## Backend

Accounts, progress sync and leagues run on **Firebase** (Authentication and Cloud Firestore, free Spark plan, data stored in Europe):

- `users/{uid}`: your private progress. Only you can read or write it.
- `league/{uid}`: your league row (display name, avatar, tier and weekly XP, never your email). Signed-in players can read it, and only you can write it.

The security rules are in [`firestore.rules`](firestore.rules). The weekly promote and demote step runs in the app, because the free plan has no server code. The rules limit what a modified app can change, but they can't stop it faking its own XP.

To use your own Firebase project, run `flutterfire configure`, then `firebase deploy --only firestore`, and turn on the Email/Password and Google sign-in providers in the console. Apple sign-in is built in but hidden; enable the Apple provider in Firebase and build with `--dart-define=APPLE_SIGNIN=true`.

[`server/`](server/) holds an earlier self-hosted Dart + SQLite backend. The app no longer uses it.

## Build

```sh
flutter pub get
flutter test
flutter build apk --release
```

Web version (served from Firebase Hosting under `/app/`):

```sh
flutter build web --release --base-href /app/ -o web_public/app
firebase deploy --only hosting
```

On the web, daily reminders are hidden (a browser tab can't schedule them) and Google sign-in uses a Firebase popup.

## Notes

- The Portuguese content was written with AI help and checked by automated rules: pt-PT vocabulary, no gerund progressive, and AO90 spelling. It has **not been reviewed by a native speaker yet**. Corrections are very welcome through issues or pull requests.
- The release APK is meant for sideloading, not for the Play Store.

## Privacy

Privacy policy: https://portulingo-pt.web.app/privacy.html. You can delete your account in the app or at https://portulingo-pt.web.app/delete-account.html.

## License

[MIT](LICENSE). The software is provided "as is", without warranty of any kind, and the authors are not liable for any claim or damages arising from its use.
