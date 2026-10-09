# AgriProtect

Parametric agricultural insurance platform designed for smallholder farmers in Zambia. When seasonal rainfall or drought crosses configured thresholds in a district, insurance payouts trigger automatically without manual claims paperwork.

This repo contains both the **Flutter frontend** (web & mobile) and the **NestJS backend**.

---

## Quick Start Guide

### What you need installed first
- **Docker Desktop** (for PostgreSQL and Redis)
- **Node.js** (v18+) & **npm**
- **Flutter SDK** (v3.x)

---

### Step 1: Start the Backend Services

Open a terminal in the backend directory:

```bash
cd agriprotect-backend-master

# 1. Install dependencies
npm install

# 2. Copy the environment file (if you haven't yet)
cp .env.example .env
# On Windows PowerShell:
# Copy-Item .env.example .env

# 3. Spin up PostgreSQL and Redis
docker compose up -d

# 4. Run database migrations and seed demo data
npx prisma migrate dev --name init
npm run prisma:seed

# 5. Start the API in dev/watch mode
npm run start:dev
```

Once running, verify at:
- **API Base:** `http://localhost:3000/api/v1`
- **Swagger Docs:** `http://localhost:3000/api/docs`

---

### Step 2: Run the Flutter App

Open a second terminal at the project root:

```bash
# Get Flutter packages
flutter pub get

# Option A: Run in Google Chrome (Web)
flutter run -d chrome

# Option B: Run on Windows Desktop
flutter run -d windows

# Option C: Run on an Android emulator or plugged-in phone
flutter run
```

---

## Demo Accounts (Pre-Seeded)

Use these accounts to test the app without signing up:

| Role | Phone Number | Password | What you can see |
|---|---|---|---|
| **Farmer** | `+260977123456` | `Password123` | Farm overview, active policy, weather conditions, buy insurance wizard, claim payouts |
| **Insurer Admin** | `+260970000001` | `Password123` | Portfolio metrics, user management, policy rules, weather trigger execution, risk exposure |

> **Tip:** On the Sign In screen, you can also tap the quick-fill chips under **Demo Credentials** to populate these automatically.

---

## Testing on a Physical Phone

If you plug in an Android phone, it won't be able to reach `localhost:3000` because `localhost` refers to the phone itself.

1. Ensure your computer and phone are connected to the same Wi-Fi network.
2. Find your computer's local IP:
   - **Windows:** Run `ipconfig` in PowerShell and look for your IPv4 address (e.g., `192.168.1.50`).
   - **Mac/Linux:** Run `ifconfig` or `ip a`.
3. Launch Flutter with your machine's IP:
   ```bash
   flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:3000/api/v1
   ```
4. To build a standalone APK for testing:
   ```bash
   flutter build apk --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:3000/api/v1
   # Output: build/app/outputs/flutter-apk/app-release.apk
   ```

---

## Project Structure

```
├── agriprotect-backend-master/   # NestJS backend
│   ├── prisma/                   # Schema, migrations & seed script
│   ├── src/                      # API modules: auth, farmers, products, policies, triggers, payouts, weather
│   └── docker-compose.yml        # PostgreSQL & Redis container config
├── lib/                          # Flutter app
│   ├── config/api_config.dart    # Dynamic base URL resolution
│   ├── models/                   # Dart data models
│   ├── providers/                # Auth & session state management
│   ├── screens/                  # Auth, Farmer & Admin screens
│   ├── services/                 # REST API client
│   └── theme/                    # Design system colors and fonts
└── HOW_TO_RUN.md                 # Detailed terminal cheat sheet & troubleshooting
```

---

## Common Gotchas & Troubleshooting

- **"Failed to connect to docker API"**  
  Docker Desktop isn't running. Launch Docker Desktop from your Start menu and wait for the whale icon in your system tray to become steady before running `docker compose up -d`.

- **CORS error on Chrome (`Access-Control-Allow-Origin`)**  
  Flutter Web runs on dynamic or fixed ports (e.g. 4200). Ensure `http://localhost:4200` is included in `CORS_ORIGINS` inside `agriprotect-backend-master/.env`, then restart `npm run start:dev`.

- **Phone cannot connect to API**  
  Check if Windows Firewall is blocking inbound connections on port 3000. In an admin PowerShell, you can allow it:
  ```powershell
  New-NetFirewallRule -DisplayName "AgriProtect API" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow
  ```
