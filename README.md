# Waky

An iOS alarm clock prototype that only stops once it hears your shower running.

<p align="center"><img src="docs/screenshots/alarm.png" width="300" alt="Alarm screen listening for the shower"></p>

## Features

- **Alarms**: create, edit, enable/disable and delete alarms. Each alarm has a time, a label, repeat days (or one time) and a sound name. Alarms are stored on the device.
- **Scheduling**: each enabled alarm is scheduled as a local notification at its time, once or on its repeat days.
- **Alarm screen**: full screen. The sound starts quiet and gets louder, and the microphone listens for the shower. The screen shows the detected sound and a confidence level. The alarm stops after 3 detections of a "shower" sound in a row, each at 80% confidence or more.
- **Snooze**: 5 minutes, up to 3 times per alarm.
- **Settings**: permission status and a "Test Sound Detection" screen to check detection with the shower running. The screen exists in the code but nothing in the app opens it yet.
- **Test alarm** (debug builds only): a button on the home screen (and one in Settings) opens the alarm screen right away.

All audio is processed on the device.

<p>
  <img src="docs/screenshots/home.png" width="250" alt="Home screen with the alarm list">
  <img src="docs/screenshots/edit-alarm.png" width="250" alt="Edit alarm sheet">
</p>

<sub>Screenshots taken in the iOS simulator with sample alarms. The alarm screen is shown mid-detection with sample values.</sub>

## Tech

SwiftUI, AVFoundation, SoundAnalysis, Core ML, UserNotifications, Combine. Minimum iOS 17.0. Targets iPhone and iPad.

## Build & run

1. Open `Waky.xcodeproj` in Xcode 15 or later.
2. Select the Waky target and set your Development Team. Change the bundle identifier (currently `com.waky.app`) to one of your own.
3. Run on a real device. The simulator has no real microphone input, and notifications are best tested on a device.

### Train the shower classifier

No model is included in the repo. Without one, the app falls back to Apple's built-in sound classifier.

1. Record 10 or more clips of your shower running and 10 or more clips of other sounds (silence, talking, music, and so on). Use clips of about 5 to 15 seconds.
2. Put them in `TrainingData/shower/` and `TrainingData/background/`. See `TrainingData/README.md` for recording tips.
3. In Create ML, create a Sound Classification project, drag in the `TrainingData` folder and train.
4. Export the model as `ShowerSoundClassifier.mlmodel` and add it to the Waky target in Xcode.

## Limitations

- The Settings screen is not linked from the home screen.
- Tapping a scheduled alarm notification does not open the alarm screen yet. The shower-detection flow currently runs only from the test alarm, which only exists in debug builds.
- No sound files are bundled, so every alarm plays a generated beep, whatever sound is selected.
- The code requests critical-alert permission. This only works with an entitlement granted by Apple, and the project does not include one.

## Status

Early prototype (single initial commit).
