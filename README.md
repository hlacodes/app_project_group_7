# SafePark (Flutter)

Flutter port of the SafePark single-file HTML app.

## Run
```
flutter create . --org com.safepark --project-name safepark   # generates android/ and ios/
flutter pub get
flutter run
```
Everything from the HTML version is included: Settings (gear icon), Pricing tab, Arabic/RTL,
class mode and timetable reading, repeat/backup-contact escalation, Google sign-in, "I parked here",
and the admin "Edit the app" screen.

Demo logins: `demo@uni.edu / demo123` (driver), `admin@uni.edu / admin123` (admin).

## Build settings that avoid the most common errors
Do these right after `flutter create .`:

**Android** – `android/app/build.gradle` (or `build.gradle.kts`):
```gradle
android {
    compileSdk = 35                       // 34 or higher
    compileOptions {
        coreLibraryDesugaringEnabled true // needed by flutter_local_notifications
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }
    defaultConfig {
        minSdk = 23                       // Firebase needs 23 or higher
    }
}
dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'
}
```
(With the `.kts` file: `isCoreLibraryDesugaringEnabled = true` and `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`.)

**iOS** – in `ios/Podfile` set `platform :ios, '13.0'`, then run `cd ios && pod install`.

Use Flutter 3.24 or newer (`flutter --version`).

## Permissions (add after `flutter create`)

**android/app/src/main/AndroidManifest.xml** (inside `<manifest>`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<queries>
  <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
</queries>
```

**ios/Runner/Info.plist** (inside `<dict>`):
```xml
<key>NSCameraUsageDescription</key><string>Scan car QR stickers and photograph problems.</string>
<key>NSPhotoLibraryUsageDescription</key><string>Attach a photo of the problem.</string>
<key>NSLocationWhenInUseUsageDescription</key><string>Find parking, fuel and help near you.</string>
<key>LSApplicationQueriesSchemes</key><array><string>tel</string><string>https</string></array>
```

## QR codes (one per car)
- Settings > My cars > type the plate > **Add** creates a car with its **own random code** (e.g. `SP-7KQ4-M2XD`) and opens the QR screen:
  **Print sticker** (A6 PDF), **Share image** (PNG), **Copy link**, **Regenerate QR** (old sticker stops working).
- The QR holds `https://YOUR-DOMAIN/c/CODE`. Set `appLinkBase` in `lib/utils/app_constants.dart` to your domain.
- Scanning inside the app (Report > Scan a QR code) always works. To make the **phone camera** open the app:
  1. Host `landing_page/index.html` so every `https://YOUR-DOMAIN/c/*` serves it (it opens `safepark://car/CODE`, or shows install links).
  2. Android `AndroidManifest.xml`, inside `<activity>`:
     ```xml
     <intent-filter android:autoVerify="true">
       <action android:name="android.intent.action.VIEW"/>
       <category android:name="android.intent.category.DEFAULT"/>
       <category android:name="android.intent.category.BROWSABLE"/>
       <data android:scheme="https" android:host="YOUR-DOMAIN" android:pathPrefix="/c/"/>
     </intent-filter>
     <intent-filter>
       <action android:name="android.intent.action.VIEW"/>
       <category android:name="android.intent.category.DEFAULT"/>
       <category android:name="android.intent.category.BROWSABLE"/>
       <data android:scheme="safepark" android:host="car"/>
     </intent-filter>
     ```
  3. iOS: add the Associated Domain `applinks:YOUR-DOMAIN` in Xcode, and a URL type with scheme `safepark` in `Info.plist`.

## Connect Firebase (cloud database + email codes)
Without Firebase the app works on one phone only (demo mode). With it, a sticker scanned on **any** phone reaches the owner.

1. Create a project at https://console.firebase.google.com and enable **Authentication** (Email/Password + Google) and **Firestore Database**.
   In Authentication > Settings > User actions, **turn off "Enable create (sign-up)"**, so accounts can only be created after the emailed code is confirmed.
2. In the project folder run `dart pub global activate flutterfire_cli` then `flutterfire configure`. This replaces `lib/firebase_options.dart` and adds `google-services.json`.
   For Google sign-in on Android, add your app's SHA-1 in Firebase > Project settings (`cd android && ./gradlew signingReport`).
3. Deploy rules and functions (needs the Blaze pay-as-you-go plan, the free quota normally covers a small app):
   ```
   npm i -g firebase-tools && firebase login
   cd functions && npm install && cd ..
   firebase functions:secrets:set GMAIL_USER            # SafePark.support@gmail.com
   firebase functions:secrets:set GMAIL_APP_PASSWORD    # see below
   firebase functions:secrets:set ANTHROPIC_API_KEY     # only for the AI features
   firebase deploy --only firestore:rules,functions
   ```
4. **Gmail app password:** sign in to SafePark.support@gmail.com, turn on 2-Step Verification, then Google Account > Security > App passwords > create one and paste the 16 characters as `GMAIL_APP_PASSWORD`. Never put it in the app.

### How verification works
- **Continue with Google:** the first time an account signs in, a 6-digit code is emailed from SafePark.support@gmail.com and the app shows the *Verify your email* screen. After it is confirmed the account is marked verified and won't be asked again.
- **Sign up with email:** *Send code* emails the same kind of code; the account is created by the `registerWithCode` function only if the code is right.
- **Delete account:** needs a code too. Codes last 10 minutes, allow 5 tries, and can be re-sent every 30 seconds (max 5 per hour).
- Gmail allows roughly 500 emails a day; for more users switch the function to a mail service such as SendGrid.

### Screen rotation
The app follows the phone (portrait or landscape). Make sure `android:screenOrientation` is **not** set on the activity in `AndroidManifest.xml`, and that iOS `Info.plist` lists portrait and both landscape orientations (the `flutter create` defaults do).

The admin screens still read this device's local data.

## Connect the AI chat from the terminal
Quick test (key stays out of the code, never ship an app built this way):
```
flutter run --dart-define=AI_API_KEY=sk-ant-your-key-here
```
For a real release use Firebase: `firebase functions:secrets:set ANTHROPIC_API_KEY` then `firebase deploy --only functions`.
