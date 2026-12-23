# Installation guide

Check [Requirements](REQUIREMENTS.md) first.

## 1. Get the code

```bash
git clone https://github.com/siddheshpawarcodes/Gentle-Space.git
```

```bash
cd Gentle-Space
```

```bash
flutter doctor
```

Fix anything `flutter doctor` marks for Android or Xcode, then:

```bash
flutter pub get
```

```bash
flutter test
```

## 2a. Android

Turn on **Developer options** and **USB debugging** on the phone, plug it in, then:

```bash
flutter run --release
```

To make an app file you can copy to a phone:

```bash
flutter build apk --release --target-platform android-arm64
```

It appears at `build/app/outputs/flutter-apk/app-release.apk`. Open it on the phone and allow
"install unknown apps". It is signed with a development key: fine for your own phone, not for the Play Store.

## 2b. iPhone (free Apple ID)

1. Open `ios/Runner.xcworkspace` in Xcode (run `flutter pub get` first).
2. Runner → Signing & Capabilities → choose your team, and change the bundle identifier to something unique.
3. If Xcode says your team does not support **Increased Memory Limit**, remove that capability.
   The app may then close while loading on phones with less memory.
4. Plug in the iPhone, turn on Developer Mode, and run `flutter run --release`.

With a free Apple ID the app stops opening after 7 days; run step 4 again.

## 3. First start

1. On Wi‑Fi, open **Therapy** and tap **Download and start**. Keep the app open until it finishes.
2. Tap your companion, allow the microphone and speak.
3. Turn on airplane mode and try again to confirm it works offline.

## 4. Offline voice and speech

- **Android:** download English under *Offline speech recognition*, and the voice data in *Google text-to-speech*.
- **iPhone:** turn on Dictation once so English is downloaded. For softer voices, download an
  *Enhanced* or *Premium* English voice under Settings → Accessibility → Spoken Content → Voices.

## Common problems

| Problem | Try |
|---|---|
| "Microphone stays off" or it cannot listen | Download offline English speech recognition (step 4) |
| Replies appear as text only | Install an offline English voice (step 4) |
| Download stops | Stay on Wi‑Fi with the app open, and check free space |
| App closes while loading the model | The phone may not have enough free memory; close other apps |
| Screenshots are blank or blocked on Android | Intended: the app blocks them for privacy |
