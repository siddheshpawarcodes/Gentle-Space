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

## Checked

- `flutter analyze`: no issues.
- `flutter test`: 16 tests pass (conversation rules, crisis check, saved data, screens, layer boundaries).
- Release APK builds; iOS simulator build runs.

## Not yet tested

- Real model replies, microphone and spoken voices on a phone.
- Running on a physical iPhone, and iOS signing.
- Speed, memory and battery use.
- Network traffic on a real device.

## Next

- Try the model and voices on a phone, and record speed and problems here.
- Choose final app identifiers (currently `com.example...`) and a release signing key before any store upload.
- Decide on the public name (the app is "Gentle Space").
- Check the crisis helpline numbers for your country.
- Choose a licence for the repository.
