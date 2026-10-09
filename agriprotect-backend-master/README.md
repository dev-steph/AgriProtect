# AgriProtect Backend

Parametric (index-based) agricultural insurance API. Farmers buy weather-indexed
crop/livestock cover; payouts fire automatically when rainfall crosses a
district's configured threshold - no manual claims assessment.

This is the **backend only**. Frontend (Flutter, mobile + web) and design are
owned by other people on the team and consume this via the REST API documented
in Swagger.

## What's in this skeleton
- Auth (register/login, JWT, role-based guards) for 5 roles: `FARMER`,
  `COOP_ADMIN`, `INSURER_ADMIN`, `PIA_AUDITOR`, `SUPER_ADMIN`
- Farmers (profile CRUD)
- Products (insurer-configured insurance plans + rainfall thresholds per district)
- Policies (purchase flow, currently with a manual "confirm payment" stub
  standing in for real mobile money confirmation)
- Weather (mock provider behind a swappable interface, ingestion + history)
- Triggers (the core logic: evaluates active policies against rainfall and
  fires a trigger event + pending payout - has unit tests, since this is the
  code that decides whether someone gets paid)
- Payouts (visibility + status transitions, no real disbursement yet)
- Audit log (append-only, written to by every other module)
- Swagger docs at `/api/docs` - this is your handoff contract to the Flutter dev

## Deliberately NOT in this skeleton yet
- USSD (`*123#`) - picking this up next, separate webhook controller
- Real mobile money integration (Airtel/MTN/Zamtel) - `Payout.providerRef` and
  `Farmer.mobileMoneyProvider` fields exist but are unused; `PoliciesService.confirmPayment()`
  and `PayoutsService.markPaid/markProcessing/markFailed()` are the seams to wire a
  real gateway into
- Real weather data source - currently `MockWeatherProvider`; implement
  `WeatherProvider` with a real feed and swap the binding in `weather.module.ts`
- Cooperative dashboard endpoints, PIA sandbox-specific reporting, AI risk engine

## Getting started

```bash
npm install
cp .env.example .env        # then fill in real values
docker run -d --name agriprotect-pg -e POSTGRES_PASSWORD=postgres -p 5432:5432 postgres:16
docker run -d --name agriprotect-redis -p 6379:6379 redis:7

npx prisma migrate dev --name init
npm run prisma:seed         # creates a sample insurer admin + farmer + product

npm run start:dev
```

Then visit:
- `http://localhost:3000/api/docs` - Swagger / interactive API explorer
- `http://localhost:3000/api/v1/...` - the actual API base path

Seeded test accounts (see `prisma/seed.ts`):
- Insurer admin: `+260970000001` / `Password123`
- Farmer:        `+260977123456` / `Password123`

## Testing

```bash
npm test          # unit tests - start with src/triggers/trigger-evaluation.spec.ts
npm run test:cov  # coverage report
```

The trigger evaluation logic (`src/triggers/trigger-evaluation.ts`) is a pure
function with no DB/network dependency, specifically so it's cheap and fast to
test exhaustively. That's the file to extend first if you add new trigger
types or payout rules - write the test case before changing the logic.

## A walkthrough of the core flow
1. `POST /api/v1/auth/register` - farmer registers
2. `GET /api/v1/products?district=Copperbelt` - farmer browses available cover
3. `POST /api/v1/policies` - farmer buys a policy (status: `PENDING_PAYMENT`)
4. `PATCH /api/v1/policies/:id/confirm-payment` - stub for premium payment success (status: `ACTIVE`)
5. `POST /api/v1/triggers/:district/run` (insurer admin, or the daily cron job)
   pulls a weather reading and evaluates every active policy in that district
6. If a threshold is breached: a `TriggerEvent` + `Payout` (status `PENDING`) are created
7. `GET /api/v1/payouts/me` - farmer can see payout status
8. Every step above writes a row to `audit_logs`

## Architecture notes for scaling later
- API is stateless (no in-memory session state) - safe to run multiple
  instances behind a load balancer when traffic grows
- Trigger evaluation is already a separate cron job, not inline with request
  handling - can be moved to its own worker process without code changes
  when it needs to scale independently of the API
- `weather_readings` is meant to live on a TimescaleDB hypertable - see
  `prisma/README.md` for the one-time setup SQL
