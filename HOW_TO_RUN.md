How to run AgriProtect

Needs Docker Desktop, npm, and Flutter already installed.

Two folders in this repository:
  Backend:  ./agriprotect-backend-master
  App:      root folder (agriprotect-app)

Docker only runs Postgres and Redis. The Nest API runs with npm. Flutter is separate.


--------------------------------------------------
IF DOCKER IS EMPTY / FIRST TIME
--------------------------------------------------

1. Open Docker Desktop and wait until it is fully running.

2. Start the database and Redis (first run downloads images):

   cd agriprotect-backend-master
   docker compose up -d

3. Check they are up:

   docker ps

   You should see agriprotect_postgres and agriprotect_redis as Up.

4. Create tables and demo users (first time only):

   npx prisma migrate dev
   npm run prisma:seed

5. Start the API (leave this terminal open):

   npm run start:dev

   You want to see:
   AgriProtect API running on http://localhost:3000/api/v1


--------------------------------------------------
NORMAL DAY (already set up before)
--------------------------------------------------

   cd agriprotect-backend-master
   docker compose up -d
   npm run start:dev


--------------------------------------------------
FLUTTER APP (dev)
--------------------------------------------------

   # Run from the root repository folder
   flutter pub get

   flutter run -d chrome      # web
   flutter run -d windows     # desktop
   flutter run                # phone or emulator

Defaults for the API URL:
  Web / Windows / iOS simulator:  http://localhost:3000/api/v1
  Android emulator:               http://10.0.2.2:3000/api/v1


--------------------------------------------------
PHYSICAL PHONE / ANDROID APK
--------------------------------------------------

Phone and PC must be on the same Wi-Fi. Backend must stay running.

Find your PC Wi-Fi IP (PowerShell):

   Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -eq 'Wi-Fi' }

Example IP: 192.168.55.74

Run on a connected phone:

   flutter run --dart-define=API_BASE_URL=http://192.168.55.74:3000/api/v1

Build an APK (replace with YOUR IP):

   flutter build apk --dart-define=API_BASE_URL=http://192.168.55.74:3000/api/v1

APK file:
   build/app/outputs/flutter-apk/app-release.apk

If your PC IP changes later, rebuild the APK with the new IP.


--------------------------------------------------
DEMO LOGINS
--------------------------------------------------

  Farmer:         +260977123456   /  Password123
  Insurer admin:  +260970000001   /  Password123


--------------------------------------------------
IF SOMETHING FAILS
--------------------------------------------------

"Could not reach the server"
  - Is Docker Desktop running?
  - Did you run: docker compose up -d
  - Is npm run start:dev still running?
  - Phone on same Wi-Fi as the PC?
  - APK built with the correct PC IP?

Docker Desktop off
  - Every docker command fails. Start Docker Desktop first.

No containers / docker empty
  - Run the IF DOCKER IS EMPTY section above from the top.

Phone cannot connect but PC can
  - Windows Firewall may be blocking port 3000.
  - PowerShell as Administrator:

    New-NetFirewallRule -DisplayName "AgriProtect API 3000" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow

Test login from the PC (PowerShell, use your IP):

   Invoke-RestMethod -Uri "http://192.168.55.74:3000/api/v1/auth/login" -Method POST -ContentType "application/json" -Body '{"phoneNumber":"+260977123456","password":"Password123"}'

A good response has accessToken and user.
