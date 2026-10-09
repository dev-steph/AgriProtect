# Prisma / Database notes

## Setup
1. Create the Postgres database and enable the TimescaleDB extension (one-time, run as a superuser on the target DB):
   ```sql
   CREATE EXTENSION IF NOT EXISTS timescaledb;
   ```
   (If you're on a managed provider like Supabase/RDS, check whether TimescaleDB is available - if not, the schema still works fine on plain Postgres, you just lose automatic time-bucket optimizations on `weather_readings`.)

2. Set `DATABASE_URL` in `.env` (copy from `.env.example`).

3. Run the first migration:
   ```bash
   npm run prisma:migrate -- --name init
   ```

4. After the first migration, convert `weather_readings` into a hypertable (run once, directly in psql):
   ```sql
   SELECT create_hypertable('weather_readings', 'recordedAt', if_not_exists => TRUE);
   ```

## Notes on the schema
- All money columns use `Decimal`, never `Float` - floating point has no place near currency.
- `audit_logs` is intentionally append-only at the application level: nothing in the codebase should ever issue an UPDATE or DELETE against this table. The PIA regulatory dashboard reads from this table directly.
- `InsuranceProduct.rainfallMinMm` / `rainfallMaxMm` are configured per-district by the insurer - this is the trigger threshold config from the "Insurance Partner Dashboard" wireframe.
- Payment gateway fields (`providerRef` on `Payout`, `mobileMoneyProvider` on `Farmer`) are present but unused for now - wired up once Airtel/MTN/Zamtel integration starts.
