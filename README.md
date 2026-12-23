<p align="center">
  <img src="docs/images/banner.jpg" alt="Gentle Space: a calm AI companion you can talk to. Offline, free, no account." width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-1.1.0-5B9290" alt="Version 1.1.0">
  <img src="https://img.shields.io/badge/Flutter-3.44.8-02569B?logo=flutter" alt="Flutter 3.44.8">
  <img src="https://img.shields.io/badge/Android-11%2B-3DDC84?logo=android&logoColor=white" alt="Android 11 or newer">
  <img src="https://img.shields.io/badge/iOS-15%2B-000000?logo=apple" alt="iOS 15 or newer">
  <img src="https://img.shields.io/badge/runs-offline-263D45" alt="Runs offline">
</p>

Talk out loud and a gentle voice answers, on your phone, with no account and no server.
Pick Sage (male voice) or Mira (female voice), track your mood, breathe, meditate and keep a private journal.

> **This is an AI, not a licensed therapist.** It can be wrong. In an emergency call your local emergency number.

## Screens

| Home | Talk | Wellness |
|:---:|:---:|:---:|
| <img src="docs/images/home.jpg" width="240" alt="Home screen with the two companions and a mood check"> | <img src="docs/images/therapy.jpg" width="240" alt="A conversation with Sage"> | <img src="docs/images/wellness.jpg" width="240" alt="Mood over seven days and meditations"> |
| **Breathe** | **Journal** | |
| <img src="docs/images/breathing.jpg" width="240" alt="Box breathing"> | <img src="docs/images/journal.jpg" width="240" alt="Private journal"> | |

<sub>Taken on an iPhone simulator with sample data. The reply shown is scripted: the AI model cannot run on a simulator.</sub>

## Features

- **Voice to voice.** Tap once and speak. Your companion answers aloud and listens again.
- **Listens first.** At most one question at a time, built on what you said. No advice unless you ask or say yes to it.
- **Remembers gently.** One short line about what you came for each visit, so it can welcome you back.
- **Two companions.** Sage and Mira, animated, male or female voice.
- **Private by design.** Speech, thinking and storage stay on the phone.
- **Wellness.** Seven-day mood view, box breathing, three spoken meditations, self-care list.
- **Journal.** Saved on the phone only. Save a copy, or delete everything with one button.
- **App lock.** Optional: open with your fingerprint, face or phone passcode.
- **Crisis help.** A shield button on every main screen, with numbers you can tap to call (India and US listed; check yours).

## The five areas

| Tab | What it does |
|---|---|
| Home | Greeting, today's mood, one suggestion, shortcuts |
| Therapy | Talk with Sage or Mira, by voice or by typing |
| Wellness | Mood, breathing, meditations, self-care |
| Journal | Private entries, saved automatically |
| Profile | Your name, companion, app lock, journal copy, remove the model, delete all data |

## Quick start

```bash
git clone https://github.com/siddheshpawarcodes/Gentle-Space.git
```

```bash
cd Gentle-Space
```

```bash
flutter pub get
```

```bash
flutter run --release
```

Use a real phone. The first visit to the Therapy tab downloads the model (about 2.6 GB, once).

## Documentation

| File | Contents |
|---|---|
| [Requirements](docs/REQUIREMENTS.md) | Tools, versions and phone requirements |
| [Installation guide](docs/INSTALL.md) | Setup, Android, iPhone, going offline, common problems |
| [Changelog](CHANGELOG.md) | What is in each version |
| [Progress log](docs/PROGRESS.md) | What was done, what is untested, what comes next |

## Privacy: what was checked and fixed

| Possible leak | What the app does |
|---|---|
| Android speech plugin falls back to an online recogniser | Microphone stays off unless offline recognition is available |
| Android reading replies through an online voice | Only voices marked as offline are used; otherwise replies are text only |
| Cloud backup of journal and moods | Android backup and device transfer are off; the iPhone data folder is excluded from backup |
| Private text in the app switcher or screenshots | Android blocks screenshots and previews; iPhone covers the screen when you switch away |
| Keyboard learning your words | Turned off where Android keyboards honour it |
| Conversations on disk | The full conversation is never saved. One short line about what you came for is kept per visit (last 10), and **Delete all my data** removes it |
| Network use | Only the one-time model download from huggingface.co (which sees your IP address) |

Not covered:

- The app lock is off until you turn it on in Profile.
- A journal copy you save or share is plain text, wherever you send it.
- The journal file is not encrypted beyond the phone's own storage protection.
- This was checked by reading the app and plugin code, not by watching network traffic on a real phone.
  To confirm, use the app in airplane mode after the download.

## How it works

| Part | Used |
|---|---|
| Thinking | Gemma 4 E2B (Apache 2.0) through `flutter_edge_ai` |
| Hearing | the phone's own speech recognition, on-device only (`speech_to_text`) |
| Voice | the phone's own offline voices (`flutter_tts`) |

## Limits

- English only. The crisis check also knows a few Hindi phrases.
- The AI is a small model that runs on the phone. It can repeat itself or miss the point.
- The crisis check is a word list. It will miss some things and sometimes show help when not needed.
- Tap your companion to interrupt; you cannot interrupt by speaking over them.

## Code layout (clean architecture)

```
lib/
  main.dart          wires implementations to interfaces (the only file that sees all layers)
  domain/            plain Dart, no plugins: conversation rules, crisis check, interfaces
  data/              phone-specific code: model, speech in and out, saved file, privacy channel
  presentation/      screens and widgets; depends on domain only
```

A test fails if a layer imports something it should not.

## Changing things

- Personality: `systemPrompt` in `lib/domain/prompt.dart`.
- Exercises offered when someone asks for help: `lib/domain/session.dart`. Have a clinician review them before a public release.
- Helpline numbers: `crisisReply` in `lib/domain/crisis.dart`. Check them for your country.
- Colours: `lib/presentation/theme.dart`.
- App icon: edit `tool/make_icons.swift`, then run `swift tool/make_icons.swift` in the project folder.
- Companion faces and movements: `lib/presentation/widgets/therapist_avatar.dart`.
- Background scenes: `assets/scenes/` (the artwork from Breathe Again), listed in `widgets/scenery.dart`.
- Lighter model for an older phone: change `_model` in `lib/data/gemma_therapist_model.dart` (see `LiteRtLmModels`), with weaker replies.

## Tests

```bash
flutter test
```
