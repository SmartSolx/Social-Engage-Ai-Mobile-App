# Social Engage AI — Mobile App Build & Store Publishing Guide (Android + iOS)

> **Package / Bundle ID:** `com.smartsolx.socialengageai`  
> **App Name:** `Social Engage AI`  
> **Backend API:** `https://engage.smartsolx.com/api`

---

## 1. What's Included in This Flutter All-in-One Hybrid App
1. **Smart Social Browser (LinkedIn, Facebook, Instagram, X):**
   - Built-in native WebView with `assets/js/social_engage_mobile_bridge.js` injected automatically.
   - Displays a floating **✨ AI** icon inside LinkedIn, Facebook, Instagram, and X comment boxes and DM/message boxes.
   - Auto-extracts visible post text / DM messages, opens the native 6-tone AI Assistant Bottom Sheet, and inserts your edited draft back into the box with 1 tap.
2. **AI Comment, DM & Rewrite Studio:** Standalone studio + generation history + bookmarking.
3. **Post Studio & Scheduler:** SEO/GEO Hook Optimizer, Multi-Platform Repurpose, Save Draft, Schedule, and Publish Now.
4. **Workspace:** Multi-Persona Brand Voice manager + Synced DM Inbox Queue.
5. **Dashboard & Settings:** Monthly Quota tracker, Day/Night Theme, Platform Toggles, AI Provider & BYOK key settings.

---

## 2. Option A — Build Automatically in the Cloud (GitHub Actions, Zero Local SDK Needed)
If you do not have Flutter/Android Studio/Xcode installed on your PC:
1. Push the `Social Engage AI (Source and Resources)` repository to GitHub.
2. Go to **GitHub → Actions → "Build Social Engage AI Mobile App" → Run workflow**.
3. Download the generated artifacts:
   - `social-engage-ai-android-apk` → rename `app-release.apk` to `social-engage-ai.apk` and upload to your website's `/downloads/social-engage-ai.apk`.
   - `social-engage-ai-playstore-aab` → ready to upload to **Google Play Console**.
   - `social-engage-ai-ios-build` → verifies iOS build on macOS.

---

## 3. Option B — Build Locally (Windows / macOS)
1. Install [Flutter SDK](https://docs.flutter.dev/get-started/install) and Android Studio (for Android) / Xcode (macOS for iOS).
2. Inside `mobile_app/`, run:
   ```bash
   flutter create --platforms=android,ios --org com.smartsolx --project-name social_engage_ai .
   flutter pub get
   flutter analyze
   ```
3. **Build Direct Website APK:**
   ```bash
   flutter build apk --release
   ```
   Copy `build/app/outputs/flutter-apk/app-release.apk` to:
   `Social Engage AI (Live Site - PHP Version)/downloads/social-engage-ai.apk`

---

## 4. Publishing to Google Play Store (Future SaaS Launch)
1. Create a Google Play Developer account (`play.google.com/console`).
2. Generate an upload keystore:
   ```bash
   keytool -genkey -v -keystore social-engage-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Copy `android/key.properties.example` to `android/key.properties` and enter your keystore credentials.
4. Build the signed Android App Bundle:
   ```bash
   flutter build appbundle --release
   ```
5. Upload `build/app/outputs/bundle/release/app-release.aab` in Google Play Console → Production / Internal Testing.
6. Set Privacy Policy URL to `https://engage.smartsolx.com/privacy`.

---

## 5. Publishing to Apple App Store (iOS)
1. Enroll in the [Apple Developer Program](https://developer.apple.com/programs/).
2. On a Mac with Xcode, open `mobile_app/ios/Runner.xcworkspace`.
3. Select your **Team** under **Signing & Capabilities** with Bundle Identifier `com.smartsolx.socialengageai`.
4. Run:
   ```bash
   flutter build ipa --release
   ```
5. Upload `build/ios/ipa/social_engage_ai.ipa` via **Apple Transporter** or Xcode Organizer to App Store Connect.
