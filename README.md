# AgriProtect

Parametric (index-based) agricultural insurance platform built for smallholder farmers in Zambia. Instead of slow, manual claim assessments, payouts are triggered automatically when district rainfall or drought thresholds are crossed.

This repository contains both the **Flutter client** (Web, Android, Windows) and the **NestJS backend API**.

---

## Tech Stack

- **Frontend:** Flutter 3 (Dart), Provider, `flutter_map` (OpenStreetMap), `http`, `shared_preferences`
- **Backend:** NestJS, TypeScript, Prisma ORM, BullMQ, Passport/JWT, Swagger/OpenAPI
- **Infrastructure:** PostgreSQL 16, Redis 7 (via Docker Compose)

---

## Prerequisites

Ensure the following tools are installed before starting:

1. **Docker Desktop** (must be running for PostgreSQL and Redis)
2. **Node.js** (v18+ LTS) & **npm**
3. **Flutter SDK** (v3.x) & **Dart** (see `pubspec.yaml`)

---

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/dev-steph/AgriProtect.git
cd AgriProtect
```

### 2. Backend Setup (`agriprotect-backend-master`)

Open a terminal in the backend directory:

```bash
cd agriprotect-backend-master
```

Install dependencies and create your local environment file:

```bash
npm install
```

```bash
# macOS / Linux
cp .env.example .env

# Windows (PowerShell)
Copy-Item .env.example .env
```

Start PostgreSQL and Redis containers, then migrate and seed the database:

```bash
docker compose up -d
npx prisma migrate dev --name init
npm run prisma:seed
```

Start the API server in development mode:

```bash
npm run start:dev
```

Once started, the backend is available at:
- **API Base URL:** `http://localhost:3000/api/v1`
- **Swagger API Docs:** `http://localhost:3000/api/docs`

> **Note:** On subsequent runs after initial setup, you only need `docker compose up -d` and `npm run start:dev`.

---

### 3. Frontend Setup (Flutter App)

Open a **second terminal** at the repository root:

```bash
flutter pub get
```

Run on your preferred target:

```bash
# Web (recommended port 4200 matches default backend CORS settings)
flutter run -d chrome --web-port=4200

# Windows Desktop
flutter run -d windows

# Android Emulator or connected USB device
flutter run
```

---

## Demo Accounts

The database seed (`npm run prisma:seed`) creates two ready-to-use test accounts:

| Role | Phone Number | Password | Capabilities |
|---|---|---|---|
| **Farmer** | `+260977123456` | `Password123` | Farm overview, active cover, district weather & map, 5-step policy purchase wizard, payouts, profile |
| **Insurer Admin** | `+260970000001` | `Password123` | Portfolio metrics, farmer directory, policy/product creation, weather trigger runs, risk exposure, payout queue |

> **Quick-fill:** Tap the demo account chips on the Sign In screen to populate credentials automatically.  
> **Registration OTP:** New farmer registrations display the development OTP code (`1234`) directly in the UI since SMS delivery is stubbed in dev mode.

---

## API Base URL & Physical Mobile Testing

By default (`lib/config/api_config.dart`), the Flutter app resolves the backend URL as:
- **Web / Windows / iOS Simulator:** `http://localhost:3000/api/v1`
- **Android Emulator:** `http://10.0.2.2:3000/api/v1`

### Running on a Physical Android Device

A physical phone cannot reach `localhost` on your development machine. Both devices must be on the same Wi-Fi network:

1. Find your computer's LAN IPv4 address:
   - **Windows PowerShell:** `ipconfig` (look under your Wi-Fi adapter)
   - **macOS / Linux:** `ifconfig` or `ip a`
2. Run or build with `--dart-define=API_BASE_URL`:

```bash
# Run directly on USB-connected phone
flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:3000/api/v1

# Build a release APK
flutter build apk --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:3000/api/v1
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Project Structure

```text
├── agriprotect-backend-master/     # NestJS REST API
│   ├── prisma/                     # Prisma schema, migrations, and seed.ts
│   ├── src/
│   │   ├── auth/                   # JWT auth, role guards, dev OTP flow
│   │   ├── farmers/                # Farmer profiles, dashboard, search
│   │   ├── products/               # Insurance plans & rainfall thresholds
│   │   ├── policies/               # Policy issuance & payment confirmation
│   │   ├── weather/                # Weather readings, alerts, district geo coords
│   │   ├── triggers/               # Parametric evaluation engine & payout generation
│   │   ├── payouts/                # Pending & completed payout management
│   │   ├── reports/                # Risk exposure & admin summaries
│   │   ├── settings/               # Provider configuration store
│   │   └── audit/                  # Append-only audit logging
│   └── docker-compose.yml          # PostgreSQL 16 + Redis 7 services
├── lib/                            # Flutter Application
│   ├── config/                     # API base URL configuration
│   ├── models/                     # Data models
│   ├── providers/                  # Auth & session state
│   ├── screens/
│   │   ├── auth/                   # Login, registration, OTP verification
│   │   ├── farmer/                 # Dashboard, policies, weather, buy flow, payments, profile
│   │   └── admin/                  # Admin home, farmers, policies, risk/triggers, payouts, settings
│   ├── services/                   # HTTP client & typed API endpoints
│   ├── theme/                      # Colors, typography, and component styles
│   └── widgets/                    # Shared responsive layout & UI primitives
├── HOW_TO_RUN.md                   # Condensed terminal reference
└── pubspec.yaml                    # Flutter dependencies
```

---

## Backend Tests & Verification

From inside `agriprotect-backend-master/`:

```bash
npm run build        # Compile TypeScript
npm test             # Run Jest unit tests
```

From the repository root:

```bash
flutter analyze      # Run Dart static analyzer
```

---

## Troubleshooting

- **Docker fails to connect (`open //./pipe/dockerDesktopLinuxEngine`):**  
  Docker Desktop is not running or is not switched to Linux containers. Start Docker Desktop, wait until the engine is ready, and retry `docker compose up -d`.

- **CORS error in Chrome (`Access-Control-Allow-Origin`):**  
  Ensure your Flutter web origin (e.g., `http://localhost:4200`) is listed in `CORS_ORIGINS` inside `agriprotect-backend-master/.env`, then restart `npm run start:dev`.

- **Physical phone cannot reach the backend:**  
  Verify both devices are on the same Wi-Fi and allow inbound traffic on port `3000` in Windows Defender Firewall (Administrator PowerShell):
  ```powershell
  New-NetFirewallRule -DisplayName "AgriProtect API 3000" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
  ```
