# Progress log

## 2026-12-23

1. **First version.** Offline chat with an on-device model, spoken replies, male and female voices, teal palette.
2. **Five areas and talk back.** Home, Therapy, Wellness, Journal, Profile; hands-free voice conversation.
3. **Privacy pass.** Closed the leaks listed in the README.
4. **Redesign.** Animated companions, scenic backgrounds, clean architecture layers.
5. **Fixes.** Empty strip under the tab bar on notched phones; voice stopped working after
   "Delete all my data"; microphone pause timer kept running after listening ended.
6. **Icon.** Two overlapping circles (two voices meeting), with an Android adaptive icon.
7. **Device install.** Installed on a Motorola Edge 50 Pro (Android 16); the app started without errors.
8. **Documentation.** README with screenshots, requirements, installation guide, changelog and this log.
9. **Review fixes (1.1.0).** Listening-first conversation, memory between visits, wider crisis check,
   tap-to-call, app lock, journal copy, model removal, light theme, Sage and Mira.
10. **First real model test.** Sample lines run through the model on the Motorola: replies in 2 to 4 seconds,
    warm and on topic, but similar in shape from one reply to the next. The instructions were tuned once.

## Checked

- `flutter analyze`: no issues.
- `flutter test`: 23 tests pass.
- Android release APK builds and installs; iOS simulator build runs.
- Text replies from the real model on an Android phone.

## Not yet tested

- Microphone and spoken voices on a phone.
- App lock, call buttons and journal copy on a phone.
- Running on a physical iPhone, and iOS signing.
- Memory and battery use. Network traffic on a real device.

## Not done

- Languages other than English.
- The companion drawings are still simple flat art.

## Next

- Try a spoken conversation on the phone. If replies feel weak, try the larger Gemma 4 E4B model.
- Choose final app identifiers (currently `com.example...`) and a release signing key before any store upload.
- Decide on the public name (the app is "Gentle Space").
- Check the crisis helpline numbers for your country.
- Choose a licence for the repository.
