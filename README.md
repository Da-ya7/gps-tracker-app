# TrackLine GPS Tracker App

Flutter client for live vehicle tracking, assigned route inspection, and historical GPS playback.

## Sign up and route onboarding flow

1. **Login (`/login`) & Sign up (`/signup`):** New users can tap **Create account** on `LoginScreen` to open `SignUpScreen` (`POST /api/v1/auth/register`), which validates name, email format, password length (`8` characters to `72` UTF-8 bytes) + strength, and confirmation match. Registration saves the returned bearer token using the same `TokenStorage` flow as login.
2. **Assignment check (`AssignmentStatusController`):** When authenticated, `assignmentStatusProvider` queries `GET /api/v1/me/route`:
   - `404` (`No assignment found for the current user`) resolves to `hasAssignment = false` and redirects to `/choose-route`.
   - `200` resolves to `hasAssignment = true` and opens `/session`.
   - Other failures enter an error state with **Retry** on `SessionErrorScreen` instead of treating errors as unassigned.
3. **Choose route (`/choose-route`):** `ChooseRouteScreen` loads `GET /api/v1/routes` (`RouteSummary`) and posts `POST /api/v1/me/assignment` (`selectRoute`). On success (or `409 Route already selected`), `hasAssignment` becomes `true`, assigned route/vehicle/location providers are invalidated, and the user is navigated to `/session`. Back navigation from `/choose-route` does not return to `/signup`; a **Log out** action is available in the app bar.

## Route progress and ETA

The Live Tracking screen (`DashboardScreen`) and route map (`RouteMapScreen`) consume the optional `route_progress` payload returned by `GET /api/v1/me/vehicle/location` via `RouteProgress` (`lib/features/tracking/data/vehicle_location.dart`) and render it in `RouteProgressCard` (`lib/app/widgets/route_progress_card.dart`).

- **Defensive parsing:** All `route_progress` fields (`percent`, `distance_total_km`, `distance_travelled_km`, `distance_remaining_km`, `avg_speed_kmh`, `eta_seconds`, `eta_at`, `off_route`, `distance_from_route_m`, `arrived`) are optional and typed safely without throwing on missing keys or mismatched types, preserving compatibility with older backend responses.
- **Display states:**
  - **En route:** Shows completion percentage, remaining distance (`km left`), an animated progress bar (400 ms ease-out, disabled when reduced motion is enabled) with a bus marker, ETA duration (`< 1 min`, `X min`, or `X h Y min`), and local arrival time (`eta_at`).
  - **Arrived (`arrived == true`):** Displays `Arrived at destination` with a check indicator and a `100%` progress bar.
  - **Off route (`off_route == true`):** Shows an amber warning banner with distance from the planned corridor and hides ETA estimates.
  - **Stopped / slow (`eta_seconds == null`):** Displays `ETA unavailable · vehicle stopped`.
  - **Offline / absent:** Hides the card without placeholder clutter, while retaining the last progress reading during background refreshes.
