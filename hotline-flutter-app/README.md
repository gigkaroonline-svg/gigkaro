# GigKaro Recruit

Flutter recruiter calling app for the GigKaro API. It keeps the same Hotline
workspace as the original recruit app: queue, dialer, callbacks, jobs, team,
working time, and analytics.

The app talks to the existing GigKaro backend. Controllers are unchanged.

## API

Production default:

```text
https://api.gigkaro.in/api
```

Local override:

```sh
flutter run --dart-define=PORTAL_API_URL=http://127.0.0.1:5050/api
```

Staff sign in with email and password (`POST /api/auth/login`). Queue and
presence use the existing `/api/hotline-queue` and `/api/active-users` routes.

The local API on port 5050 already serves those recruit routes. Production
`https://api.gigkaro.in` currently answers health and login; deploy the same
queue routes before pointing a store build at production.

## Run

```sh
cd hotline-flutter-app
flutter pub get
flutter run
```
