# NINI Travel

A private, on-device itinerary app for Android and iOS. Trips include dated day plans, hotel details, places to visit, bookings, travel links, wake-up reminders, and advance-payment reminders.

## Included trip

Fresh installs start with the active 19-day Ahmedabad to Uttarakhand dog-friendly winter road trip in `assets/default_trip.json`. The bundled trip is copied into local storage only when no trips are saved, so existing trip data is preserved.

## Setup

Install Flutter 3.27 or newer and the platform tools for Android and/or iOS. To generate the native project files without replacing the app's `lib/main.dart`, run these commands from this folder in PowerShell:

```powershell
flutter create --platforms android,ios --project-name nini_travel --empty "$env:TEMP\nini_travel_platforms"
Copy-Item "$env:TEMP\nini_travel_platforms\android" . -Recurse
Copy-Item "$env:TEMP\nini_travel_platforms\ios" . -Recurse
flutter pub get
flutter run
```

For scheduled Android reminders to survive a device restart, add `android.permission.RECEIVE_BOOT_COMPLETED` and the `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` entries to `android/app/src/main/AndroidManifest.xml`. The Android app also needs core library desugaring enabled and `compileSdk` 35 or newer, as required by `flutter_local_notifications` 19.4.0. See the [plugin's Android setup](https://pub.dev/packages/flutter_local_notifications/versions/19.4.0#android-setup) for the exact Gradle and manifest configuration.

For iOS, native builds require macOS with Xcode. On Windows, Android builds are supported; an iPhone build must be produced on a Mac. Wake-up and payment alerts are scheduled local notifications, so delivery depends on the device's notification settings and operating-system policies; they are not guaranteed clock alarms. This app stores trip data locally on the device and does not require a backend or Google Maps API key.

## Internal distribution

Android builds can be shared internally as an APK (`flutter build apk --release`). iOS installs can be distributed through Xcode to registered devices or an internal Apple distribution workflow. Neither requires publishing the app on a public store.