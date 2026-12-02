<div align="center">

# 📍 TrackLine — GPS Vehicle Tracker (Flutter)

**A Flutter app where every signed-in rider sees their own assigned bus route, the vehicle, its live GPS position, status, ETA and journey history — on a map.**

![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/state-Riverpod-00B4AB)
![go_router](https://img.shields.io/badge/navigation-go__router-4285F4)
![Dio](https://img.shields.io/badge/HTTP-Dio-5C2D91)
![Map](https://img.shields.io/badge/map-flutter__map%20%2B%20OpenStreetMap-7EBC6F)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Web-3DDC84?logo=android&logoColor=white)
![Backend](https://img.shields.io/badge/backend-FastAPI-009688?logo=fastapi&logoColor=white)

[Features](#-features) · [Screens](#-screens) · [App flow](#-application-flow) · [Architecture](#-architecture) · [Setup](#-getting-started) · [API](#-api-contract) · [Testing](#-testing) · [Troubleshooting](#-troubleshooting)

</div>

> **Backend repository:** [`gps-tracker-api`](https://github.com/Da-ya7/gps-tracker-api) (FastAPI + MySQL + MQTT). Start it first — this app needs it.

---

## 📸 Screens

| Splash | Sign in | Live tracking |
|---|---|---|
| <img src="docs/screenshots/splash.png" width="180" alt="TrackLine splash screen"> | <img src="docs/screenshots/login.png" width="180" alt="TrackLine sign-in screen"> | <img src="docs/screenshots/live-tracking.png" width="180" alt="Live vehicle tracking screen"> |

| Assigned route | Route map | GPS history & playback |
|---|---|---|
| <img src="docs/screenshots/assigned-route.png" width="180" alt="Assigned route details"> | <img src="docs/screenshots/route-map.png" width="180" alt="Live route map and tracking details"> | <img src="docs/screenshots/gps-history.png" width="180" alt="GPS history playback screen"> |

---

## ✨ Features

- 🔐 **Login and sign up** with backend JWT authentication; token kept in secure storage and restored on app start.
- 🧭 **Choose your route** right after sign up — the backend assigns the vehicle.
- 🗺️ **Live map** — route polyline, start/end markers and the bus position, refreshed every 5 seconds.
- 🚦 **Vehicle status** — online / offline, speed, last GPS timestamp, assigned vehicle code and plate.
- ⏱️ **Route progress & ETA** — percent complete, distance left, arrival time, off-route and arrived states.
- 🕘 **GPS history** — pick a time range, page through records, and **replay the journey** at 1×, 2× or 4×.
- ⚠️ **Robust error handling** — loading skeletons, friendly error messages, retry buttons, empty states, automatic logout on `401`.
- 📱 **Responsive** — bottom navigation bar on phones, navigation rail on wide screens (≥ 900 px).
- 🎨 **Design system** — shared colour/spacing/typography tokens; the app runs in the light theme (a dark theme is defined and can be enabled via `themeMode` in `lib/app/app.dart`).

---

## 🔁 Application flow

```mermaid
flowchart TD
    S([App start]) --> R{Stored token?}
    R -- No --> L[Login screen]
    R -- Yes --> V["GET /auth/me<br/>validate session"]
    V -- 401 / inactive --> L
    V -- OK --> A
    L -- "Log in" --> A{Has assignment?<br/>GET /me/route}
    L -- "Create account" --> SU[Sign up screen]
    SU -- "POST /auth/register<br/>(auto-login)" --> A
    A -- "404 — no route yet" --> C["Choose route<br/>GET /routes<br/>POST /me/assignment"]
    C --> M
    A -- "200" --> M["Live tracking (/session)"]
    M --> RD[Route details]
    M --> H[GPS history + playback]
    M --> LO([Log out → clear token → Login])
```

**Navigation guard** (`lib/app/router.dart`) decides every redirect from two pieces of state — auth status and "has assignment":

| State | Allowed destination |
|---|---|
| Restoring session / logging out | Splash |
| Not authenticated | `/login`, `/signup` |
| Authenticated, no route chosen | `/choose-route` only |
| Authenticated with route | `/session`, `/route-details`, `/route-map`, `/gps-history` |
| Assignment check failed | `/session-error` (retry) — never mistaken for "no route" |

**Live tracking loop:** while the Live screen is active, `VehicleTrackingNotifier` polls `GET /api/v1/me/vehicle/location` every **5 seconds**; polling pauses when the app is backgrounded and resumes when it returns, and stops on logout. The user can also start/stop tracking manually.

---

## 🏗 Architecture

Feature-first structure with a clean separation between data, state and UI.

```mermaid
flowchart LR
    UI["Presentation<br/>screens & widgets"] --> APP["Application<br/>Riverpod notifiers / providers"]
    APP --> DATA["Data<br/>repositories & models"]
    DATA --> NET["Core<br/>Dio client + auth interceptor"]
    NET --> API[("FastAPI backend")]
    NET --> TS["Secure token storage"]
```

```text
lib/
├── main.dart
├── app/
│   ├── app.dart · router.dart · theme.dart
│   ├── design/                      # AppColors, AppSpacing, AppRadius, AppTypography + shared widgets
│   └── widgets/                     # TrackLineShell (nav), route progress card, shared components
├── core/
│   ├── constants/api_config.dart    # API_BASE_URL via --dart-define
│   ├── network/                     # ApiClient (Dio) + AuthInterceptor
│   ├── storage/token_storage.dart   # flutter_secure_storage wrapper
│   ├── errors/api_exception.dart    # HTTP/timeout → friendly messages
│   └── map/                         # map CRS helper
└── features/
    ├── auth/        # login, sign up, session loading/error, AuthController
    ├── route/       # choose route, route details, route map, assigned route
    ├── tracking/    # live polling, GPS history, journey playback
    ├── vehicle/     # assigned vehicle
    └── dashboard/   # Live tracking screen
```

| Concern | Choice |
|---|---|
| State management | Riverpod (`Notifier`, `FutureProvider`) |
| Navigation | go_router with a `ShellRoute` and an auth/assignment redirect guard |
| HTTP | Dio, 15 s timeouts, interceptor adds `Authorization: Bearer …` **only** to the API origin and only for authenticated calls |
| Token storage | `flutter_secure_storage` (never in plain preferences) |
| Maps | `flutter_map` + OpenStreetMap tiles — no API key required |
| Errors | `ApiException` converts status codes/timeouts to user-friendly text |

### Security behaviour

- A `401` from any authenticated call clears the session and returns to Login.
- The token is never sent to other origins.
- The app never decides what a user may see — the backend enforces route/vehicle ownership; the UI only displays what the API returns.

---

## 🚀 Getting started

### Prerequisites

| Tool | Version |
|---|---|
| Flutter SDK | stable, **3.47+** (Dart 3.13+, see `pubspec.lock`) |
| Android Studio + an emulator **or** Chrome | for mobile / web |
| Running backend | [`gps-tracker-api`](https://github.com/Da-ya7/gps-tracker-api) |

Check your setup:

```bash
flutter --version
flutter doctor
```

### 1. Start the backend first

Follow the backend README: Docker Compose (MySQL + MQTT) → `alembic upgrade head` → `python -m scripts.seed` → `uvicorn app.main:app --host 0.0.0.0 --reload` → `python -m scripts.gps_simulator`.

> Use `--host 0.0.0.0` so emulators and phones on your network can reach the API.

### 2. Clone and install

```bash
git clone https://github.com/Da-ya7/gps-tracker-app.git
cd gps-tracker-app
flutter pub get
```

If the repository only contains the `android/` platform folder and you want Chrome or iOS, generate the missing platform files (safe — it never overwrites existing code):

```bash
flutter create . --platforms=web,android,ios
```

### 3. Point the app at the API

The base URL is a compile-time setting, `API_BASE_URL` (default `http://10.0.2.2:8000`, the Android-emulator alias for your computer):

| Where the app runs | `API_BASE_URL` |
|---|---|
| Android emulator | `http://10.0.2.2:8000` (default) |
| Chrome / desktop on the same PC | `http://127.0.0.1:8000` |
| Physical phone on the same Wi-Fi | `http://<your-PC-LAN-IP>:8000` |

### 4. Run

**Chrome**

```bash
flutter run -d chrome --web-port 54781 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

**Android emulator**

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

**Physical Android phone**

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000   # your PC's LAN IP
```

> Chrome note: browser access to the API is subject to CORS. The backend's `CORS_ALLOWED_ORIGINS` must include your web origin, e.g. `http://localhost:54781`.

### 5. Try it

**Demo accounts** (created by the backend seed; password = the backend's `SEED_DEMO_PASSWORD`):

| Email | Route | Vehicle |
|---|---|---|
| `user1@example.com` | Route A (Pallikaranai → Tharamani) | BUS-001 |
| `user2@example.com` | Route B (Chennai Central → Guindy) | BUS-002 |
| `user3@example.com` | Route A | BUS-003 |

**Walk-through**

1. Log in as `user1` → the Live map shows **BUS-001** moving along Route A.
2. Log out, log in as `user2` → a **different** route and vehicle; user2 can never see BUS-001.
3. Tap **Create account** → sign up → pick **Route A or B** → you land on the live map of that route's bus.
4. Open **History**, load a time range and press **Play** to replay the journey.

> The backend simulator must be running, otherwise the vehicle shows **Offline**.

### Build a release

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com
```

Release Android builds block plain `http://` (cleartext). Use an HTTPS API URL for release builds; debug builds already allow cleartext for local development.

---

## 🔌 API contract

The app consumes these backend endpoints (base path `/api/v1`):

| Screen / action | Endpoint |
|---|---|
| Log in | `POST /auth/login` |
| Sign up | `POST /auth/register` |
| Restore session | `GET /auth/me` |
| Does the user have a route? | `GET /me/route` (`404` = no) |
| Route picker | `GET /routes` |
| Choose route | `POST /me/assignment` |
| Vehicle card | `GET /me/vehicle` |
| Live position, status, ETA | `GET /me/vehicle/location` (polled every 5 s) |
| History + playback | `GET /me/vehicle/history?from&to&limit&offset` |

Full request/response examples are in the [backend README](https://github.com/Da-ya7/gps-tracker-api#-api-endpoints).

---

## 🧪 Testing

```bash
flutter analyze
flutter test
```

130+ test cases cover: auth controller and repository, router guard (every auth/assignment combination), sign up and route selection, dashboard and live tracking, route details/map, GPS history and playback, route-progress card, vehicle and route repositories, and responsive layouts.

HTTP is mocked with a test `HttpClientAdapter`; tests need no running backend.

---

## 🧯 Troubleshooting

| Symptom | Cause / fix |
|---|---|
| "Cannot reach the server" | Backend not running, or wrong `API_BASE_URL`. Emulator → `10.0.2.2`; phone → your PC's LAN IP and `uvicorn --host 0.0.0.0`; allow port 8000 in the firewall |
| Works in the emulator, fails on a phone | The default `10.0.2.2` only works inside the emulator — pass your LAN IP |
| Browser shows a CORS error | Add your web origin (e.g. `http://localhost:54781`) to the backend's `CORS_ALLOWED_ORIGINS` and restart it |
| Login says too many attempts (`429`) | The backend limits auth to 5 per minute per IP — wait a minute |
| Vehicle always **Offline** | Start `python -m scripts.gps_simulator` in the backend project |
| Stuck on "Choose route" with no routes | Backend not seeded — run `python -m scripts.seed` |
| `flutter run -d chrome` says no web support | Run `flutter create . --platforms=web` once |
| Map tiles are blank | No internet access to `tile.openstreetmap.org` |
| Release APK can't reach `http://` API | Android blocks cleartext in release — use HTTPS |

---

## ⚠️ Known limitations

- Live position uses 5-second polling, not a push channel.
- The chosen route can't be changed from the app after selection.
- Route progress is a straight-line estimate along the stored route points.
- Map tiles come from the public OpenStreetMap servers (fair-use policy applies); use a tile provider for production traffic.
- Platform folders other than `android/` may need to be generated locally (see setup step 2).

---

## 📝 App demo screenshots

The app demo images are stored in `docs/screenshots/`:

| File | What to capture |
|---|---|
| `splash.png` | TrackLine splash screen |
| `login.png` | Sign-in screen |
| `live-tracking.png` | Live map, vehicle status, route progress and ETA |
| `assigned-route.png` | Assigned route details and vehicle |
| `route-map.png` | Live route map with tracking controls |
| `gps-history.png` | GPS history map and playback controls |

---

<div align="center">

Built for the Full Stack (Flutter + Python) assessment · Flutter · Riverpod · FastAPI

</div>