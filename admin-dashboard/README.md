# Heritage Admin Dashboard

Independent React web dashboard for Antiquities Department reviewers and system admins.

This project is separate from the Flutter community app. It connects to the same Firebase project and reads/writes only the collections it needs:

- `users`
- `cultural_resources`
- `reviews`

## Access Model

- Public users register only through the Flutter app and always receive `role: "user"`.
- Reviewers cannot self-register as reviewers.
- System admins create reviewer/admin accounts from this dashboard.
- Staff account creation uses the Firebase Cloud Function `createStaffUser`.
- Role changes use the Firebase Cloud Function `setUserRole`.

## Setup

1. Copy `.env.example` to `.env`.
2. Add your Firebase web app configuration values.
3. Install dependencies and run:

```bash
npm install
npm run dev
```

The dashboard requires Firebase Auth, Firestore, Functions, and Storage to be enabled.
