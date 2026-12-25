# Credit Dost Learning - Student App (Flutter)

Screens are built from the Stitch export `stitch_credit_dost_learning_student_app_screens.zip`
(the zip's folder is named `admin_console`, but its 9 screens are the student app). Each screen is
adjusted to what the Go backend returns today.

## Run

Requires Flutter 3.33+ (uses `DropdownButtonFormField(initialValue:)`, `CardThemeData` and `withValues`).

```
# 1. Backend (cdl/Backend): Postgres via docker compose, then the API on :8080
docker compose up -d postgres
DATABASE_URL=postgres://creditdost:local_dev_password@localhost:5432/creditdost_learning?sslmode=disable \
JWT_SECRET=<32+ random bytes> API_ADDR=:8080 MEDIA_DIR=./media go run ./cmd/server

# 2. App (cdl/StudentApp)
flutter pub get
flutter run                                                                  # production: https://learning.creditsaar.com/api
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api              # Android emulator -> host API
flutter run --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8080/api           # physical phone on the same Wi-Fi
```

The app's base URL ends in `/api`, and every path is relative to it (`/student/me` and so on). The
backend routes are `/api/student/...`, so the production web server must forward `/api/` to the Go API.

Allow inbound TCP 8080 through the PC firewall for the physical phone. Debug builds allow plain HTTP
(see `android/app/src/debug/AndroidManifest.xml`).

`flutter create .` only adds the platform folders. It keeps the existing `lib/` and `pubspec.yaml`.

## Screen mapping (current UI: "Credit Saar – Student App Prototype.html")

The UI is a port of the standalone prototype in this folder. Its flow and styling are the reference.

| Prototype screen | Flutter file | Backend |
|---|---|---|
| Welcome | `lib/screens/welcome_screen.dart` | none |
| Login (mock OTP, any 6 digits) | `lib/screens/login_screen.dart` | mock, TODO WhatsApp OTP |
| Complete profile (email, password, state, language) | `lib/screens/profile_setup_screen.dart` | `POST /auth/register`, `POST /auth/login`, `PATCH /me` |
| Class tab (free demo, lessons, unlock bar) | `lib/screens/class_tab.dart` | `GET /catalogue`, `GET /courses/{id}` |
| Lesson player | `lib/screens/video_screen.dart` | `GET /modules/{id}/hls/index.m3u8`, `PUT /modules/{id}/progress` |
| Payment tab + checkout sheet | `lib/screens/payment_tab.dart` | mock, no student order endpoint |
| Case studies + detail | `lib/screens/cases_tab.dart` | mock, no endpoint |
| Certificate | `lib/screens/certificate_tab.dart` | derived from course progress; download needs a student endpoint |
| Support (raise, list, reply) | `lib/screens/support_tab.dart` | `GET/POST /tickets`, `GET /tickets/{id}`, `POST /tickets/{id}/messages` |
| My profile (state, language, photo) | `lib/screens/profile_screen.dart` | `GET/PATCH /me`, `GET/POST/DELETE /me/avatar`, `GET /languages` |
| Notifications | `lib/screens/sheets.dart` | `GET /notifications` |
| Sign out | `lib/screens/profile_screen.dart` | `POST /auth/logout` |

Backend routes the app does not use yet (admin side or not built for students): the admin certificate
PDF, the admin payments and transactions, and student password reset.

App state lives in `lib/core/app_state.dart`. It calls the backend through `lib/core/portal_repository.dart`,
which sends the bearer token from sign-in (`lib/core/api_client.dart`). Mock content that has no endpoint yet
(case studies, FAQ, ticket topics) is in `lib/core/mock_data.dart`.

Tests: `flutter test` runs `test/flow_smoke_test.dart`, which walks the whole prototype flow.

## Backend contract the app expects

Mounted under `/api/student`. Shapes match `Backend/internal/portal/store.go`.

| Method | Path | Status in backend |
|---|---|---|
| POST | `/auth/register` | Store exists (`portal.Register`). No HTTP route yet. |
| POST | `/auth/login` | Store exists (`portal.Login`). Must set the `cdl_student` cookie. No route yet. |
| POST | `/auth/logout` | Store exists (`portal.Logout`). No route yet. |
| GET | `/me` | Store exists (`portal.Me`). No route yet. |
| GET | `/catalogue` | Store exists (`portal.Catalogue`). No route yet. |
| GET | `/courses/{id}` | Store exists (`portal.Course`). No route yet. |
| GET | `/modules/{id}/hls/index.m3u8` | Missing. Only the admin HLS route exists. |
| PUT | `/modules/{id}/progress` | Missing. Writes `module_progress`. |
| GET | `/notifications` | Missing. Returns `[{id, subject, body, sentAt}]`. |
| GET / POST | `/tickets` | Missing. Backed by `support_tickets` and `ticket_messages`. |

Money is in paise (`pricePaise`, `mrpPaise`). The app shows rupees.
Each `TODO(backend)` in `lib/core/portal_repository.dart` marks one of these.

## Not verified

Verified on Windows with Flutter and the Android SDK: `flutter analyze` is clean apart from SDK
deprecation notices, `flutter test` passes, `flutter build web` and `flutter build apk --debug` succeed.
No Android emulator image is installed on that machine, so the app has not been run on a device.
