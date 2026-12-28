# Portulingo 🐓

A free, offline, gamified course for **European Portuguese (pt-PT)**, from absolute beginner (A1) to upper intermediate (B2). It focuses on what you need to *speak* Portuguese as it is spoken in Portugal.

Built with Flutter. Android APKs are on the [Releases](../../releases) page, and the same app runs in the browser at https://portulingo-pt.web.app/app/ (same account and progress).

### Automatic updates with Obtainium

[Obtainium](https://github.com/ImranR98/Obtainium) installs Portulingo straight from this repository's releases and updates it whenever a new one is published. Install Obtainium, then on your phone open **[Add Portulingo to Obtainium](https://apps.obtainium.imranr.dev/redirect?r=obtainium://add/https://github.com/Aras1907/portulingo)**, or add this URL in Obtainium by hand:

```
https://github.com/Aras1907/portulingo
```

Every release has one signed APK, so Obtainium needs no extra settings. The app can also update itself: it tells you, at most once a week, when a newer release is out (or check in Settings), downloads the APK, and Android asks you to confirm the install. The first time, Android also asks you to allow Portulingo to install apps. Copies installed from Google Play update through Play instead, and the Play bundle is built without the install permission.

**Updating from 2.4.0 or older: reinstall once.** 2.5.0 is signed with a new key, and Android never updates an app across keys ("signature mismatch"). In the old app, sign in to an account so your progress is saved (without one it is lost on uninstall). Then uninstall it, install the new release, and sign in again. Every later update installs in place.

> Portulingo is an independent project and is not affiliated with any other language-learning app.

## What's inside

- **55 units, 261 lessons in four CEFR sections**
  - **A1:** greetings, people, food, the city, family, home, question words, places, numbers and weather.
  - **A2:** shopping, the restaurant, health, work, travel, services, the past and future, daily routine, the imperfect tense, comparisons, requests and phone calls.
  - **B1:** telling stories, the conditional, the subjunctive, renting a flat, job interviews, the SNS (national health service), opinions, travel problems, *por* and *para*.
  - **B2:** the imperfect and future subjunctives, the personal infinitive, reported speech, the passive and the news, bureaucracy, meetings, idioms, argumentation and current affairs.
- **Grammar guidebooks** for every unit, with pt-PT specifics such as pronoun placement, *tu* and *o senhor*, and how pt-PT differs from Brazilian Portuguese.
- **Verb tenses:** a guide to the seven tenses used most in everyday European Portuguese, with 39 common verbs, when to use each tense, example sentences and a drill.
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
- **Daily review:** one mixed session of the words you are about to forget. See [How it teaches](#how-it-teaches).
- **Weekly leagues** with real learners only, never simulated players. Leagues need an account and can be switched off.
- **No hearts:** mistakes never lock you out.
- **Game features:**
  - XP, streaks, a free day off for every seven days in a row, and streak repair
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

### How it teaches

| What the app does | Research behind it |
| --- | --- |
| Schedules each word with FSRS-6, from how you answer its exercises | Spaced practice helps second-language learning, and wider spacing holds up better on delayed tests ([Kim & Webb 2022](https://onlinelibrary.wiley.com/doi/10.1111/lang.12479)) |
| Starts with recognising a word, and asks you to produce it from memory as it gets stronger | Practice in understanding and practice in producing both have large effects ([Shintani, Li & Ellis 2013](https://onlinelibrary.wiley.com/doi/abs/10.1111/lang.12001)) |
| Mixes topics in the daily review | Mixed grammar practice caused more errors at first and better results a week later ([Nakata & Suzuki 2019](https://www.researchgate.net/publication/333385481_Mixing_Grammar_Exercises_Facilitates_Long-Term_Retention_Effects_of_Blocking_Interleaving_and_Increasing_Practice)) |
| Gives a hint and one more try before it shows the answer | Feedback that prompts learners to correct themselves beat simply restating the right form ([Lyster & Saito 2010](https://www.researchgate.net/publication/234580927_Oral_Feedback_in_Classroom_SLA_A_Meta-Analysis)) |
| Brings a missed item back later in the session, and again on later days | Successive relearning ([Rawson & Dunlosky 2022](https://journals.sagepub.com/doi/full/10.1177/09637214221100484)) |
| Rotates through the Portuguese voices installed on the device | Training with varied speakers improves sound perception; whether several voices beat one is still debated ([meta-analysis](https://www.cambridge.org/core/journals/studies-in-second-language-acquisition/article/high-variability-phonetic-training-hvpt-a-metaanalysis-of-l2-perceptual-training-studies/6ABB8C1F32D88D53EA8D05A4565E76F6)) |
| Keeps streaks forgiving, with days off and repair | Broken streaks lower engagement, and slack helps people carry on ([Silverman & Barasch](https://www.researchgate.net/publication/361658509_On_or_Off_Track_How_Broken_Streaks_Affect_Consumer_Decisions), [Sharif & Shu](https://www.researchgate.net/publication/330707009_Nudging_persistence_after_failure_through_emergency_reserves)) |

The app itself has not been tested in a study. "You probably still know about 86%" (Practice tab) is the scheduler's estimate from your answers, using FSRS's default settings.

### Speaking exercises

- Speech is recognised on the device by [Kroko-ASR](https://huggingface.co/Banafo/Kroko-ASR)'s Portuguese community model (CC BY-SA) through [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx). In noisy places [DPDFNet](https://github.com/ceva-ip/DPDFNet) (Apache 2.0) filters the background. No audio leaves the device.
- **Android:** the model is inside the APK, so it works offline from the start.
- **Web:** the app downloads the model (about 160 MB) from Hugging Face once and keeps it in the browser.
- After each try you see which words were heard, can tap a missed word to hear it slowly, and can play back your own recording.
- For a missed word the app shows what it sounded like, what that means ("pau" is a stick, "pão" is bread), and how to make the sound that differed. The tips follow spelling rules for Lisbon Portuguese; they are not measured from your voice. Meanings of words outside the course come from [Wiktionary](https://en.wiktionary.org) (CC BY-SA 4.0), prepared by `tool/make-glosses.py`.
- The score says whether your words were **understood**. It does not grade accent, and the model does not tell European from Brazilian Portuguese. Words are compared by sound, so small slips pass, but another real word (galo for gato) does not.
- Measured on 224 Common Voice 19 clips from 32 speakers who gave Portugal as their accent: 15% word error rate, against 56% for the Whisper base model used before 2.8. The app's check accepts 94% of those sentences, against 33% before. On 120 lesson sentences read by a synthetic European Portuguese voice it accepts 84%, and it catches 99% of wrong words and 85% of wrong words that sound similar. It was not measured on learners.
- **Noise filter:** when the place around you is loud, one of the listens uses a recording with the background removed. Settings has Off, Auto and Always. On 40 of those Portugal clips mixed with noise as loud as the voice (engines, trains, horns, laughter), sentences passed rose from 62% to 70%; over people talking 10 dB below the voice, from 75% to 78%. When other voices are as loud as yours it still fails most of the time.
- Each try is listened to up to three times, and a word counts if any listen heard it.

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
tool/fetch-model.sh   # the speech model, once
flutter test
flutter build apk --release
```

Web version (served from Firebase Hosting under `/app/`):

```sh
flutter build web --release --base-href /app/ -o web_public/app
firebase deploy --only hosting
```

On the web, daily reminders are hidden (a browser tab can't schedule them) and Google sign-in uses a Firebase popup.

## Sounds

The sound effects are real marimba and hand chimes from the [Versilian Community Sample Library](https://github.com/sgossner/VCSL) (CC0, public domain), arranged by `tool/sounds.py`.

## Icons

The in-app icons are drawn in code (`lib/widgets/icons.dart`). The launcher, web and store icons come from `test/icon_art.dart`; after a change, run `ICONS=1 flutter test test/characters_test.dart`.

## Notes

- The Portuguese content was written with AI help and checked by automated rules: pt-PT vocabulary, no gerund progressive, and AO90 spelling. It has **not been reviewed by a native speaker yet**. Corrections are very welcome through issues or pull requests.
- The release APK is meant for sideloading, not for the Play Store.

## Privacy

Privacy policy: https://portulingo-pt.web.app/privacy.html. You can delete your account in the app or at https://portulingo-pt.web.app/delete-account.html.

## License

[MIT](LICENSE). The software is provided "as is", without warranty of any kind, and the authors are not liable for any claim or damages arising from its use.
