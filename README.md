# Cultural Heritage Preservation Platform

This workspace contains separate projects that share one Firebase backend.

## Projects

- `community-app/` - Flutter mobile/web app for community users and public archive browsing.
- `admin-dashboard/` - Independent React web dashboard for reviewers and system admins.
- `functions/` - Firebase Cloud Functions for admin-only staff account creation and role management.
- `firebase/` - Firestore rules, Storage rules, indexes, and backend data notes.

## Access Model

Normal users register in the Flutter app and always receive `role: "user"`.

Reviewer and admin accounts are not public signups. They are created only by a system admin through the independent React dashboard, which calls secure Firebase Cloud Functions.

## Shared Backend

Both frontend projects connect to the same Firebase project:

- Firebase Auth
- Cloud Firestore
- Firebase Storage
- Firebase Functions

Each project has its own setup instructions in its own README.
