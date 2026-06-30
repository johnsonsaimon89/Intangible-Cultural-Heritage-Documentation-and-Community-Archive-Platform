# Community App

Flutter mobile and web application for community users to document and browse cultural heritage resources.

## Features

- Email/password authentication with Firebase Auth
- Public/community user registration
- Multimedia cultural resource uploads
- Geolocation metadata
- My uploads status tracking
- Public archive search and filtering

Reviewing, publishing, and staff management are intentionally not part of this Flutter app. Those workflows are handled in the independent React dashboard at `../admin-dashboard`.

## Setup

1. Install Flutter.
2. Install the FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
```

3. Generate platform folders:

```bash
flutter create . --platforms=android,ios,web
```

4. Connect this app to your Firebase project:

```bash
flutterfire configure
```

5. Run:

```bash
flutter pub get
flutter run
```

For web:

```bash
flutter run -d chrome
```
