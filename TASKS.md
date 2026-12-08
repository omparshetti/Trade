# Implementation tasks

Build in this order. Finish each phase's exit check before starting the next. `SPEC.md` is the contract for stack, schema, API, and behaviour.

Do not scan the PC for a different toolchain. Install and use:

- Docker Desktop (WSL2 backend)
- Git
- Node.js 22 LTS
- Eclipse Temurin JDK 21
- Python 3.12

PostgreSQL 16 comes from Docker Compose. Do not install another PostgreSQL, Redis, or a broker application.

## Phase 1 — Setup

- [ ] Add `.gitignore` for `.env`, `data/`, `node_modules/`, `target/`, Python virtualenvs, and model artifacts.
- [ ] Add `.env.example` with empty provider keys, `APP_MODE=demo`, bind address `127.0.0.1`, and the paper starting cash of `100000`.
- [ ] Add a setup step that generates the database password into `.env` when `.env` is absent.
- [ ] Add `docker-compose.yml` with `postgres`, `api`, `research`, and `web`. Publish ports only on `127.0.0.1`. Persist `pgdata` and `model-artifacts`.
- [ ] Create the Spring Boot 3 / Java 21 project at `apps/api` with package `dev.equitydesk`, Flyway, and `GET /api/v1/health`.
- [ ] Create the FastAPI project at `services/research` with `GET /health`.
- [ ] Create the Vite React TypeScript app at `apps/web` with a page that shows API health and the current mode.
- [ ] Add `scripts/windows/start.ps1`, `stop.ps1`, and `health.ps1`.
- [ ] Add `scripts/windows/backup.ps1` and `restore.ps1` using `pg_dump` and `pg_restore` against the Compose database.
- [ ] Confirm health checks pass after `start.ps1`, and that a second start does not duplicate containers.
- [ ] Write the first `README.md` section: required installs, start and stop, which containers must stay running, and that jobs pause when the computer sleeps.

**Exit:** `http://127.0.0.1:5173` loads, the API and research health endpoints succeed, and Postgres data survives `stop.ps1` then `start.ps1`.

## Phase 2 — Backend: universe, market data, and research inputs

- [ ] Add Flyway migrations for the tables in `SPEC.md` sections 9.1 through 9.4: exchanges, sessions, issuers, securities, listings, eligibility, bars, quotes, corporate actions, benchmarks, profiles, financials, shareholding, documents, opinions.
- [ ] Seed NSE and BSE exchanges and one unverified delivery fee schedule.
- [ ] Implement `SessionClock` from `trading_sessions`, with tests for a normal day, a weekend, a holiday, and a short session.
- [ ] Load `fixtures/demo/calendar.json` and the demo listings, including one dual-listed ISIN, one different share class, one SME, one suspended name, and one listing with no ISIN.
- [ ] Implement directory search and the security detail endpoint. Similar names must not merge. The same ISIN and share class must share one security and two listings.
- [ ] Implement the manual inbox importer for NSE and BSE daily files dropped in `data/inbox/nse` and `data/inbox/bse`.
- [ ] Implement best-effort download adapters for those official files. On failure, record the job error and keep the manual drop path working.
- [ ] Implement the unofficial delayed daily fallback as a separate source flag. It must not overwrite an official bar.
- [ ] Define the paid-vendor adapter interface and return `CAPABILITY_UNAVAILABLE` when no key is set.
- [ ] Store `source_time`, `ingested_at`, `is_delayed`, `is_unofficial`, and `data_origin` on every bar and quote.
- [ ] Make imports idempotent for duplicate and out-of-order files.
- [ ] Add coverage counts and exclusion reasons.
- [ ] Enforce `demo` versus `provider` filters. A live-mode repository test must fail if a demo row can leak.
- [ ] Add profile, financial, and shareholding read endpoints that keep nulls as missing and respect `published_at`.
- [ ] Add document ingestion for fixture filings and manual announcement import: source, URL, timestamps, category, summary, duplicate hash.
- [ ] Add the manual opinion endpoint. Omit target and stop when the payload does not include them. Keep `long_term` opinions off daily plan fields.
- [ ] Add fixture documents with one duplicate story and two conflicting opinions.

**Exit:** demo mode can search the sample universe, open a company, and show sourced filings and opinions. Live mode with no files shows an empty directory and a blocker, not the demo names.

## Phase 3 — Backend: costs, forecasts, plans, and paper trading

- [ ] Implement the fee schedule read, replace, and preview endpoints.
- [ ] Add the ₹250 buy / ₹255 sell / quantity 1 test against the saved schedule. Assert the net is 5 minus computed charges.
- [ ] Label unverified schedules in the preview response.
- [ ] Do not subtract personal income tax.
- [ ] Implement forecast persistence, including abstaining forecasts, evidence rows, and append-only revisions.
- [ ] Implement the six task codes and the session-date rules for Today and Next.
- [ ] Implement the daily rule baseline and the shrunk frequency baseline for `NEXT_CLOSE_VS_CURRENT` and `TODAY_CLOSE_VS_PREV`.
- [ ] Abstain `NO_INTRADAY_FEED` for `TODAY_REMAINING_NET`, `TODAY_CONDITIONAL`, and any plan that needs a quote newer than the daily close.
- [ ] Keep opinion and news weights at zero in the numerical model.
- [ ] Return "Unvalidated research signal" unless `probabilities_released` is true.
- [ ] Implement `POST /listings/{id}/explain` with support, opposition, and consider / wait / skip / insufficient data.
- [ ] Implement trade-plan creation from a non-abstaining daily forecast.
- [ ] Size quantity with `floor(risk_budget / (entry - stop))`, then reduce for cash, lot size, and volume participation.
- [ ] Reject invalid stops, sub-lot quantities, and bad tick rounding.
- [ ] Implement reassess: `entry_missed` when price leaves the entry band.
- [ ] Seed the paper account at ₹1,00,000 and the default risk settings from the spec.
- [ ] Accept paper orders only from a plan. Fill only from prices at or after the forecast and the order time.
- [ ] On a daily bar that contains both target and stop, exit at the stop.
- [ ] Refuse fills on zero volume.
- [ ] Post costs and journal entries. Enforce position, daily-loss, and exposure limits with in-app risk events.
- [ ] Add performance read models for saved forecasts and paper results.

**Exit:** in demo mode, a next-session rule can abstain or propose a plan, the cost lines are visible, and a paper round-trip survives an API restart. No path submits a broker order.

## Phase 4 — Frontend

- [ ] Add the routes listed in `SPEC.md` section 15.
- [ ] Format money with `en-IN` and timestamps with `Asia/Kolkata`.
- [ ] Show mode, data age, delayed, and unofficial badges on every price.
- [ ] Build Today and Next Trading Day from the forecast API, including abstention copy.
- [ ] Build directory search with eligibility and exclusion filters, plus the coverage counts.
- [ ] Build the company page: both listings, a daily chart from stored bars, financials with publication dates, documents, and opinions.
- [ ] Wire the explain action on the company page.
- [ ] Build the plan page with entry, stop, targets, gross and net figures, and the gap-risk note.
- [ ] Build paper account, journal, and performance pages.
- [ ] Build settings for the fee schedule, risk limits, and provider capability list. Do not put secrets in the frontend bundle.
- [ ] Build the coverage and health page from `/health/services` and `/jobs`.
- [ ] Subscribe the dashboard to `/stream/dashboard` and refresh open queries when a job or forecast event arrives.
- [ ] Keep live mode empty states empty. Show demo data only while the Demo badge is visible.

**Exit:** a person can complete the success path in the browser without calling the API by hand: search, open a company, read evidence, inspect a plan, paper-trade it, and see the journal.

## Phase 5 — Automation, validation, and models

- [ ] Implement `job_runs` with the unique slot key, checkpoints, and statuses from the spec.
- [ ] Schedule the IST jobs from `SPEC.md` section 8. Use the exchange calendar so weekends and holidays are skipped.
- [ ] On startup, mark interrupted `running` rows as failed, backfill a missed end-of-day evaluation when the file is present, and record a missed intraday slot without creating a new alert.
- [ ] Call the research service from the after-close job to score daily tasks and write forecasts before their outcomes are known.
- [ ] After the following session's official bar arrives, write `forecast_outcomes` without changing the original forecast.
- [ ] Implement walk-forward splits, the one-session embargo, point-in-time fundamentals, and historical benchmark membership.
- [ ] Implement the same-candle conservative fill and the cost model inside the backtest.
- [ ] Train the cross-sectional gradient-boosting classifier only when the training sample meets the gate in the spec. Otherwise keep the baseline.
- [ ] Set `probabilities_released` only when the untouched test beats the base-rate Brier score with at least 500 outcomes and leakage checks are clean.
- [ ] Persist the backtest report and show it on `/backtests`. Before the first real run, show that no validated run exists.
- [ ] Add the monthly retrain job, leaving prior model versions loadable.
- [ ] Document actual results and blocked feeds in `docs/capabilities.md`.

**Exit:** a restart after a skipped evening run backfills evaluation when data exists, and the UI can tell a rule score from a released probability.

## Phase 6 — Acceptance

- [ ] Run the automated tests named in `SPEC.md` section 16 and record the command results in `docs/capabilities.md`.
- [ ] Run one demo paper-trade from the UI, restart Compose, and confirm the account and journal are still there.
- [ ] Confirm every Compose port binding is `127.0.0.1`.
- [ ] Confirm `APP_MODE=live` with empty credentials shows blockers and zero demo rows.
- [ ] Write `docs/architecture.md`, `docs/providers.md`, `docs/prediction.md`, `docs/costs.md`, and `docs/operations.md`.
- [ ] List working, blocked, and incomplete capabilities. Expected blocked items until a licensed feed exists: real-time quotes, bid/ask, intraday remaining-session signals, and calibrated probabilities if the sample gate is unmet.
- [ ] Update `README.md` with backup, restore, the fee-schedule warning, and the statement that schedules stop while the machine is asleep.

**Exit:** the success paragraph in `SPEC.md` section 1 is true for demo mode, and live mode degrades by showing gaps rather than invented prices or opinions.
