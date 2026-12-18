# Google Play listing: Portulingo

Everything needed to fill in Play Console. The graphics in this folder are made to Google's sizes.

| Asset | File | Google's requirement |
|---|---|---|
| App icon | `icon-512.png` | 512 × 512 PNG |
| Feature graphic | `feature-graphic.png` | 1024 × 500 |
| Phone screenshots | `screenshots/01…08` | 2–8 images, 9:16, 1080 × 1920 |
| App bundle | `portulingo-2.2.1.aab` (or newer) from the GitHub releases | AAB, target API 36 |

## Store listing

**App name** (30 max)
Portulingo: Portuguese (pt-PT)

**Short description** (80 max)
Learn European Portuguese as spoken in Portugal, from A1 to B2. Free, no ads.

**Full description**

Portulingo teaches the Portuguese of Portugal (not Brazil) in short, playful lessons, from your first "olá" to confident B2 conversations.

WHAT YOU'LL LEARN
• 44 units and 209 lessons across four levels: A1, A2, B1 and B2
• Everyday life in Portugal: cafés, the city, transport, renting a flat, the SNS, job interviews, bureaucracy and the news
• Grammar the way pt-PT uses it: pronoun placement, tu and o senhor, the subjunctive, the personal infinitive and more
• Vocabulary from Portugal: autocarro, comboio, telemóvel, pequeno-almoço

HOW YOU LEARN
• 10 exercise types: pictures, word banks, matching pairs, listening, typing, speaking and chats
• Ouvir e Escrever: dictation, spelling, comprehension and written translation for every level
• An accent keyboard (á à â ã ç é ê í ó ô õ ú) wherever you type
• 31 illustrated stories, with tap-to-translate hints on every word
• A grammar guidebook for every unit, and a pronunciation guide with a sound quiz

STAY MOTIVATED
• Daily streaks, XP, gems, quests and achievements
• Weekly leagues with real learners only, never bots
• No hearts: mistakes never lock you out
• Friendly reminders and dark mode

MEET THE CAST
Galo the Barcelos rooster, Avó Lurdes from Porto, Tiago the student, Inês the barista, Sr. Manuel the tram driver, Rita the fado singer and Bolacha the cat.

FREE AND PRIVATE
No ads, no tracking and no subscriptions. Learn fully offline without an account, or create a free account to sync your progress and join the leagues.

Portulingo is open source: github.com/Aras1907/portulingo

**Category:** Education
**Tags:** Language learning, Education
**Contact email:** your developer email (required by Google, shown publicly)
**Website:** https://portulingo-pt.web.app
**Privacy policy URL:** https://portulingo-pt.web.app/privacy.html

## App content answers

**Privacy policy:** https://portulingo-pt.web.app/privacy.html

**Ads:** No, the app contains no ads.

**App access:** All functionality is available without special access. Accounts are optional; reviewers can create a free account inside the app (Profile → Create a free account).

**Content rating (IARC questionnaire)**
- Category: Reference, News, or Educational
- Violence, sexuality, language, controlled substances, gambling: No to all
- Can users interact or exchange content? No. There is no chat or messaging. League tables only show other learners' chosen display names and avatars.
- Does the app share the user's location? No
- Digital purchases? No
- Expected rating: Everyone / PEGI 3

**Target audience and content:** 13–15, 16–17 and 18+. Do not select under-13 groups, which would bring in the Families policy. The app is not designed for children.

**News app:** No. **COVID-19 tracing app:** No. **Government app:** No. **Financial features:** None. **Health app:** No.

**Data safety**

Does your app collect or share any of the required user data types? **Yes**
Is all collected data encrypted in transit? **Yes**
Do you provide a way for users to request that their data be deleted? **Yes**
Account deletion URL: **https://portulingo-pt.web.app/delete-account.html**

Data shared with third parties: **None.** Firebase is a service provider processing data on our behalf, which Google does not count as sharing.

Data collected (all only when the user creates an account; none is collected otherwise):

| Data type | Collected | Optional? | Purpose |
|---|---|---|---|
| Personal info → Email address | Yes | Optional (accounts are optional) | Account management |
| Personal info → Name (display name) | Yes | Optional | App functionality, Account management |
| Personal info → User IDs | Yes | Optional | Account management |
| App activity → Other user-generated content / In-app progress | Yes | Optional | App functionality (progress sync, leagues) |

Not collected: location, contacts, photos, files, audio (speech is recognised by the phone's own speech service and never sent to us), health, financial info, device IDs, crash logs or analytics.

Data is processed ephemerally? **No** (it is stored until the account is deleted).

**Permissions used**
- Microphone (RECORD_AUDIO): speaking exercises, only while the user taps to speak. Speaking can be turned off in Settings.
- Notifications (POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED): the daily practice reminder the user chooses.
- Internet: account sync and leagues.

## Publishing steps (first release)

1. Create a Google Play developer account at https://play.google.com/console. It costs a one-time US$25 and needs identity verification.
2. Create the app: name *Portulingo*, default language English (en-US), App, Free.
3. Fill in **App content** using the answers above, and **Store listing** with the texts and graphics above.
4. Go to **Testing → Closed testing**, create a track, and upload the `.aab` from the GitHub release. When asked about app signing, keep "Google-managed key" (Play App Signing). The key that signs our bundle becomes the upload key.
5. **Add Google's signing key to Firebase**, or Google sign-in will fail for people who install from Play. In Play Console open **Test and release → App integrity → App signing**, copy the **SHA-1** and **SHA-256** of the *app signing key*, and add both in Firebase (Project settings → Your apps → Android → Add fingerprint), or ask Claude to add them.
6. New personal developer accounts must run a closed test with at least 12 testers for 14 days in a row before Google allows a production release. Then apply for production access in the Dashboard and roll out.
