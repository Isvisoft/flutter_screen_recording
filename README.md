# flutter_screen_recording

Flutter plugin to record the screen on Android, iOS, and web.

Current platform support in this repository:

- Android: `minSdkVersion 23`
- iOS: `iOS 13.0+`
- Web: supported through the federated web implementation

## Getting Started

Import the package:

```dart
import 'package:flutter_screen_recording/flutter_screen_recording.dart';
```

Start screen recording:

```dart
final bool started = await FlutterScreenRecording.startRecordScreen(
  'my_recording',
  titleNotification: 'Screen recording',
  messageNotification: 'Recording in progress',
);
```

Start screen recording with microphone audio:

```dart
final bool started = await FlutterScreenRecording.startRecordScreenAndAudio(
  'my_recording',
  titleNotification: 'Screen recording',
  messageNotification: 'Recording in progress',
);
```

Stop recording and get the output path or file name:

```dart
final String path = await FlutterScreenRecording.stopRecordScreen;
```

## Android

The Android implementation uses `MediaProjection`, `MediaRecorder`, and a foreground service.

- The plugin currently builds with `compileSdkVersion 35`
- The plugin manifest already includes its service declaration and required foreground-service permissions
- If you record audio, request microphone permission at runtime in your app
- On modern Android versions, you may also need notification permission for the foreground service notification

The example app requests permissions with `permission_handler` before starting recording.

## iOS

The iOS implementation uses `ReplayKit` and requires `iOS 13.0+`.

The plugin supports both Swift Package Manager and CocoaPods using the same Swift sources.
It requires Flutter 3.44 or later and Dart 3.11 or later. Swift Package Manager is
Flutter's default dependency manager starting with Flutter 3.44; no manual package
configuration is required in your app. Flutter supplies the local `FlutterFramework`
dependency when it integrates the plugin.

Set your app's iOS deployment target to at least 13.0. If you use CocoaPods, also
set `platform :ios, '13.0'` in your app's `ios/Podfile`.

To validate either integration on macOS, run the example with Swift Package Manager
enabled and then with it disabled:

```sh
flutter config --enable-swift-package-manager
cd example
flutter build ios --no-codesign
flutter config --no-enable-swift-package-manager
flutter build ios --no-codesign
flutter config --enable-swift-package-manager
```

Recording and microphone capture should also be checked on a physical iOS device.

Add the usage description for microphone access if you record audio:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Save audio in video</string>
```

The plugin returns the local output file path. If your app later saves the file to the Photos library, also add the appropriate Photos usage description to your app.

## Web

The web implementation uses `getDisplayMedia` and `MediaRecorder`.

- Best experience is on modern desktop browsers
- Browser support depends on screen-capture and codec support
- MP4 is preferred only when the browser reports explicit H.264 (AVC) recording support, with AAC audio when recording the microphone; generic `video/mp4` support alone is insufficient
- WebM is used as a fallback when those MP4 codecs are unavailable. WebM needs conversion to H.264/AAC MP4 before importing into editors such as iMovie; renaming the extension does not convert it
- The downloaded file receives the extension that matches the format actually recorded (`.mp4` or `.webm`)
- The web implementation downloads the recorded file in the browser when recording stops
- All recorded fragments are collected, including the final fragment on stop. Editing compatibility still depends on the browser output and the editor; verify a sample in your target editor

## Notes

- This package exposes asynchronous APIs; use `await` when starting and stopping recordings
- Notification title and message parameters are used by the Android implementation
- Returned output differs by platform: native platforms return a local path, while web triggers a browser download
