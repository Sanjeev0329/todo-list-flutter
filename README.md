# To-Do List App

A robust Flutter To-Do List app with Firebase Authentication, Realtime Database (REST API), and Provider state management.

## Features

- **Authentication**: Email/password sign up & sign in, Google Sign-In
- **Task Management**: View, add, edit, mark complete, delete tasks
- **State Management**: Provider for auth and task state
- **Database**: Firebase Realtime Database via REST API
- **Responsive**: Adapts to different screen sizes and orientations

## Setup

### 1. Create Flutter Project (if needed)

If the project wasn't created with `flutter create`, run:

```bash
flutter create . --project-name todo_list
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Firebase Setup

1. Create a [Firebase project](https://console.firebase.google.com/)
2. Enable **Authentication** → Email/Password and Google sign-in
3. Enable **Realtime Database** and set your region
4. Run FlutterFire CLI to configure:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This generates `lib/firebase_options.dart` with your project config.

5. **Database Security Rules**: In Firebase Console → Realtime Database → Rules, use:

```json
{
  "rules": {
    "users": {
      "$uid": {
        ".read": "auth != null && auth.uid == $uid",
        ".write": "auth != null && auth.uid == $uid"
      }
    }
  }
}
```

### 4. Google Sign-In Setup

**Required for both Android and iOS:**

1. In Firebase Console → Authentication → Sign-in method → enable **Google**
2. Copy the **Web client ID** (e.g. `123456789-abc.apps.googleusercontent.com`)
3. Edit `lib/auth_config.dart` and replace `YOUR_WEB_CLIENT_ID.apps.googleusercontent.com` with your Web client ID

**Android only:**
- Add SHA-1 to Firebase: Project Settings → Your apps → Add fingerprint
- Get SHA-1: `cd android && ./gradlew signingReport` (or on Windows: `gradlew signingReport`)
- Or: `keytool -list -v -keystore ~/.android/debug.keystore` (password: `android`)
- Ensure `google-services.json` is in `android/app/`

**iOS only:**

Add URL scheme in `ios/Runner/Info.plist` (use the reversed client ID from your Web client ID, e.g. `com.googleusercontent.apps.123456789-abc`):

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
    </array>
  </dict>
</array>
```

### 6. Troubleshooting

**Auth failures:**

| Error | Fix |
|-------|-----|
| "operation-not-allowed" | Enable Email/Password and Google in Firebase Console → Authentication → Sign-in method |
| Google Sign-In "ApiException: 10" | Add SHA-1 fingerprint to Firebase (see step 4) |
| "Invalid API key" | Run `flutterfire configure` again, ensure `firebase_options.dart` has correct values |
| Email sign-up fails | Ensure Email/Password is enabled in Firebase Auth; check password is 6+ chars |

**"Permission denied" when adding tasks:**

1. **Check Realtime Database rules** – Firebase Console → Realtime Database → **Rules**
2. Ensure rules are **published** (click **Publish** after editing)
3. Use these rules for user-specific task access:

```json
{
  "rules": {
    "users": {
      "$uid": {
        ".read": "auth != null && auth.uid == $uid",
        ".write": "auth != null && auth.uid == $uid"
      }
    }
  }
}
```

4. Ensure **databaseURL** in `firebase_options.dart` matches the Realtime Database you created (e.g. `https://YOUR_PROJECT-default-rtdb.firebaseio.com`)
5. Sign out and sign in again to refresh the auth token

## Run

```bash
flutter run
```

## Project Structure

```
lib/
├── main.dart                 # App entry, Provider setup
├── firebase_options.dart     # Firebase config (generated)
├── models/
│   └── task_model.dart
├── providers/
│   ├── auth_provider.dart
│   └── task_provider.dart
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   └── home/
│       ├── home_screen.dart
│       └── widgets/
│           ├── task_tile.dart
│           └── add_task_sheet.dart
├── services/
│   └── firebase_rest_service.dart
└── theme/
    └── app_theme.dart
```
