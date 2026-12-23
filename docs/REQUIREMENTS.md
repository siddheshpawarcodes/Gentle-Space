# Requirements

## To run the app

| | Android | iPhone |
|---|---|---|
| System | 11 or newer, 64-bit ARM | iOS 15 or newer |
| Voice conversation | Android 12 or newer with offline speech recognition; otherwise you type | Dictation language downloaded |
| Memory | About 8 GB is a safe guess (not measured) | Same |
| Free space | About 4 GB | About 4 GB |
| Internet | Once, for the 2.6 GB model download | Same |

## To build it

These are the versions it was built with. Older ones are not tested.

| Tool | Version |
|---|---|
| Flutter (stable) | 3.44.8 |
| Dart (comes with Flutter) | 3.12.2 (minimum, set in `pubspec.yaml`) |
| JDK | 17 or newer (built with 21) |
| Android Gradle Plugin | 9.0.1 |
| Gradle (downloaded by the wrapper) | 9.1.0 |
| Kotlin | 2.3.20 |
| Android `minSdk` | 30 |
| Xcode (iPhone, needs a Mac) | 26.5 |
| CocoaPods (iPhone) | 1.16.2 |

## Packages

Exact versions are locked in `pubspec.lock`.

| Package | Version | Used for |
|---|---|---|
| `flutter_edge_ai` | 2.9.0 | Running the model on the phone |
| `flutter_edge_ai_litertlm` | 1.24.0 | LiteRT-LM engine |
| `speech_to_text` | 7.5.0 | On-device speech recognition |
| `flutter_tts` | 4.2.5 | Offline voices |
| `path_provider` | 2.1.6 | Where the journal is saved |
| `flutter_lints` (development) | 6.0.0 | Code checks |

The model is Gemma 4 E2B (Apache 2.0), downloaded from huggingface.co by the app. It is not in this repository.

## Simulators and emulators

The screens work on a simulator, but the AI model needs a real phone or an ARM computer:
the engine has no library for x86_64 simulators.
