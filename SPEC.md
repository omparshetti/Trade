# Local Equity Research Desk

Personal application for researching NSE and BSE equities, estimating whether a stock is more likely to rise in the current or next trading session, explaining the evidence, and paper-trading conditional plans. Real orders are placed manually outside this application, if at all.

This file is the build contract. `TASKS.md` is the implementation order.

## 1. Product boundaries

The application runs on one personal Windows computer for one user.

- Bind every published port to `127.0.0.1`.
- Keep PostgreSQL on the Compose network. Publish `127.0.0.1:5432` only so local admin tools can connect.
- Do not deploy to a host, open a public URL, or create a tunnel.
- Do not connect a broker, read a brokerage account, or submit an order.
- Do not claim a guaranteed profit, invent a live price, invent an expert opinion, or display an uncalibrated score as a probability.
- Demo fixtures and provider data never share a result set. Missing live access stays blocked.
- The screen may show no trade, insufficient data, or wait for confirmation.

Success: from this folder the app can start locally, search the ingested NSE/BSE directory, show sourced research and commentary, show Today and Next Trading Day forecasts, show a conditional plan when the strategy supports one, paper-trade that plan, and keep the outcome for later evaluation.

## 2. Build instructions

Implement from this specification and `TASKS.md`. Prefer a working core path over extra screens.

Required installs. Do not scan the computer to choose different tools or versions:

| Tool | Use |
| --- | --- |
| Docker Desktop with the WSL2 backend | Runs PostgreSQL 16 and the application containers |
| Git | Version control |
| Node.js 22 LTS (includes npm) | Frontend |
| Eclipse Temurin JDK 21 | Spring Boot API |
| Python 3.12 | Research service |

PostgreSQL is provided by Docker Compose. Do not install a separate PostgreSQL server, Redis, or any broker terminal.

If a required tool is missing when a command fails, stop and give the install step for that tool. Keep the stack in this document.

Also follow these rules while building:

- Verify current official docs before pinning patch versions of Spring Boot, React, Vite, FastAPI, scikit-learn, and Flyway. Stay on the major versions in section 5.
- Generate the database password during setup, write it to `.env`, and keep `.env` out of git. Never ask for real provider secrets in a chat. `.env.example` contains empty placeholders only.
- External language-model APIs stay off. A local language model is optional and off by default.
- When a feed, license, or history gap blocks a feature, ship the surrounding flow and record the exact blocker in `docs/capabilities.md`. Leave the forecast abstained.
- The running stack must survive after the coding session ends. Document that Docker Desktop and the Compose services must stay up, and that schedules pause while the PC sleeps or is shut down.

## 3. Runtime

```
Browser
  http://127.0.0.1:5173
        |  HTTP + server-sent events
        v
Spring Boot API
  http://127.0.0.1:8080
        |                         \
        |                          \  HTTP on the compose network
        v                           v
PostgreSQL 16                   Python research service
volume: pgdata                  http://127.0.0.1:8090
                                volume: model-artifacts
```

| Service | Host port | Role |
| --- | --- | --- |
| `web` | `127.0.0.1:5173` | React UI in development. Production-style Compose serves the built UI from the API or the web container on `127.0.0.1:5173` |
| `api` | `127.0.0.1:8080` | System of record, schedules, paper trading, costs, provider ingestion |
| `research` | `127.0.0.1:8090` | Features, labels, baselines, models, backtests |
| `postgres` | `127.0.0.1:5432` | Persistent store |

Redis is not part of this version. One user, one machine, and a `job_run` table cover queueing, deduplication, and recovery. Add Redis only after a measured bottleneck is written into `docs/architecture.md`.

Dashboard updates use server-sent events from the API. The browser does not talk to PostgreSQL or the research service.

Service processes that must stay running after implementation:

- Docker Desktop
- `postgres`, `api`, `research`, and `web` from `docker-compose.yml`

The API process owns the clock. Closing the editor does not stop Compose. Sleep, shutdown, and quitting Docker Desktop stop the jobs. On the next start the API reconciles missed jobs. It does not reissue stale intraday alerts as current opportunities.

## 4. Operating modes

`APP_MODE` is `demo`, `historical`, or `live`.

| Mode | Data | Behaviour |
| --- | --- | --- |
| `demo` | Rows with `data_origin = demo` | Works with no provider credentials. Every screen shows a Demo badge |
| `historical` | Rows with `data_origin = provider` | Research and backtests on ingested history. Clock-driven intraday jobs stay off |
| `live` | Rows with `data_origin = provider` | Scheduled ingestion from configured adapters |

Every market, news, opinion, forecast, and plan row stores `data_origin`. Live and historical queries filter to `provider`. Demo queries filter to `demo`. A missing credential in `live` returns a blocked state. It must not load fixtures and label them as market data.

`live` means configured external sources are in use. It does not mean the quote is real-time. Each quote and bar still carries `is_delayed` and its age.

## 5. Tech stack

| Layer | Choice |
| --- | --- |
| UI | React 19, TypeScript, Vite, React Router, TanStack Query |
| Charts | TradingView Lightweight Charts |
| Formatting | `Intl` with `en-IN` currency and `Asia/Kolkata` display |
| API | Java 21, Spring Boot 3.4 or the current 3.5 line, Spring Web, Validation, Scheduling |
| API docs | springdoc OpenAPI |
| Migrations | Flyway in `apps/api` |
| Research | Python 3.12, FastAPI, Uvicorn, pandas, numpy, scikit-learn, pytest |
| Database | PostgreSQL 16 |
| Containers | Docker Compose |
| Tests | JUnit 5, pytest, Vitest for formatters and abstention copy |

Pin patch versions in the lockfiles at implementation time. Do not add a component library, a second database, or a message broker in the first build.

The API is the only writer for directory, market, news, plans, paper, costs, and jobs. The research service reads those tables and writes `models`, `forecasts`, `forecast_evidence`, `forecast_outcomes`, and `backtest_runs`. Trading state that references a forecast is written by the API.

## 6. Repository layout

```
F:\Trade
├── SPEC.md
├── TASKS.md
├── README.md
├── .gitignore
├── .env.example
├── docker-compose.yml
├── docs
│   ├── architecture.md
│   ├── providers.md
│   ├── prediction.md
│   ├── costs.md
│   ├── operations.md
│   └── capabilities.md
├── scripts
│   └── windows
│       ├── start.ps1
│       ├── stop.ps1
│       ├── backup.ps1
│       ├── restore.ps1
│       └── health.ps1
├── fixtures
│   └── demo
│       ├── listings.json
│       ├── calendar.json
│       ├── bars.json
│       ├── financials.json
│       ├── documents.json
│       └── opinions.json
├── data
│   └── inbox
│       ├── nse
│       └── bse
├── apps
│   ├── api
│   │   ├── pom.xml
│   │   └── src/main/java/dev/equitydesk
│   │       ├── directory
│   │       ├── market
│   │       ├── researchinfo
│   │       ├── news
│   │       ├── forecast
│   │       ├── plan
│   │       ├── cost
│   │       ├── paper
│   │       ├── jobs
│   │       ├── provider
│   │       └── config
│   │   └── src/main/resources/db/migration
│   └── web
│       ├── package.json
│       ├── vite.config.ts
│       └── src
│           ├── api
│           ├── components
│           ├── format
│           └── pages
└── services
    └── research
        ├── pyproject.toml
        └── research
            ├── api
            ├── features
            ├── labels
            ├── baselines
            ├── models
            ├── backtest
            └── calibration
```

`data/` and `.env` are gitignored. `data/inbox` is the manual drop location for official exchange files when automatic download is blocked.

## 7. Market-data providers

Choose accessible defaults. Do not buy a subscription and do not assume a free source can power real-time analysis.

| Source | Coverage | History | Latency | Auth | Decision |
| --- | --- | --- | --- | --- | --- |
| NSE equity list and bhavcopy files | NSE mainboard and SME files when the file set includes them | Official daily OHLCV | End of day | None. The site often blocks scripts | Primary NSE directory and end-of-day bars. Auto-download is best effort. Manual drop into `data/inbox/nse` is the supported fallback |
| BSE equity list and bhavcopy | BSE listings present in the public file | Official daily OHLCV | End of day | None. Scripts may be blocked | Primary BSE directory and end-of-day bars. Manual drop into `data/inbox/bse` |
| Exchange announcement pages or files | Corporate disclosures for the exchange | Announcement archive the site exposes | Publication time of the filing | None, subject to site terms | Primary source for company facts. Store source, URL, timestamps, category, and a short attributed summary |
| Yahoo Finance chart endpoint, unofficial | Many mainboard symbols as `SYMBOL.NS` and `SYMBOL.BO`. SME coverage is incomplete | Daily bars, limited intraday | Delayed, unofficial | None | Optional fallback for daily history only. Label every row `unofficial` and `is_delayed = true`. Disabled for signal generation when the official bar exists |
| Paid Indian vendor (TrueData, Global Datafeeds, or a similar licensed API) | Depends on the contract | Depends on the contract | Live only if the contract says so | API key | Adapter interface only. Disabled until a key is present in `.env`. No key is shipped |
| Broker historical APIs | Out of scope | — | — | Broker login | Do not implement |

News and opinions use the same restraint.

- Primary facts come from exchange disclosures.
- A permitted public RSS or publisher feed may be added only when its terms allow personal automated fetching. Store metadata and a short summary, not a republished article.
- Do not bypass paywalls or scrape sites whose terms forbid it.
- Expert calls enter through a manual form (source URL, organisation, timestamp, security, recommendation, and only the prices the source actually printed) or through a permitted feed that contains those fields.
- Article text is untrusted data. Parsing it must not change settings, call tools, or read secrets.

Each adapter implements one interface:

`fetchDirectory`, `fetchDailyBars`, `fetchIntradayBars`, `fetchQuote`, `fetchCorporateActions`, `fetchAnnouncements`, `fetchFinancials`.

Unsupported methods return `CAPABILITY_UNAVAILABLE` with the provider name. The job records the gap. Freshness rules then withhold time-sensitive forecasts.

Ingestion stores `source_time`, `ingested_at`, and later `processed_at` on the forecast. The UI shows age in minutes and the delayed or unofficial badge.

Handle retries with backoff, duplicate bars, missing sessions, and out-of-order files. A unique key on listing, interval, bar start, and source makes repeat imports idempotent. If the newest bar is older than the strategy's freshness limit, abstain with `STALE_DATA`.

There is no default intraday or bid/ask feed. Tasks that need the live tape abstain with `NO_INTRADAY_FEED`. End-of-day close-to-close research still runs.

## 8. Universe and session clock

Directory rows and analysed rows are different sets. Show counts for:

- listings ingested, with the file date
- listings linked across NSE and BSE by ISIN and share class
- listings with at least 252 daily bars
- issuers with a financial report
- listings eligible for intraday screening
- listings on the current analysis run
- exclusions: short history, missing identifier, suspended, illiquid, stale, restricted, no entitlement

Do not describe these counts as analysis of every listed company unless the ingested official file and the file date are both shown.

Identity rules:

- A security is unique on ISIN plus share class.
- An NSE symbol and a BSE scrip code are listings of that security, and their prices stay in separate series.
- Similar company names do not merge rows.
- Missing ISIN leaves the listing unmatched and visible in an unmatched queue.
- Equity, SME, DVR, preference, and partly paid classes stay distinct.

Session clock, evaluated in `Asia/Kolkata`, stored in UTC:

- A trading session comes from `trading_sessions`, including holidays and special short sessions.
- Before the open on a trading day, Today is that session. Inputs may use information through the previous close only.
- During the session, Today is that session. Remaining-session tasks run only when a fresh intraday feed exists.
- After the close, Today shows the session that ended. New actionable work is the next trading session.
- On a holiday or weekend, Today shows the last session as closed, and Next is the following session in that listing's exchange calendar.
- Next trading day is the next `regular` or `special` session for that listing's exchange. It is never computed by adding one calendar day.
- Forecasts are attached to a listing, because the two exchanges can differ.

Suggested job clock, configurable, interpreted as operational defaults:

| Local time | Job |
| --- | --- |
| 16:15 IST on a session day | Evaluate the session after official daily data arrives. Build the preliminary next-session watchlist. Retry until the file appears or a configured deadline passes |
| 08:40 IST | Refresh announcements and profiles |
| 09:00–09:08 IST | Ingest pre-open data only when an adapter actually provides it |
| After 09:15 IST | Intraday screening only when the feed and the strategy's completed-candle rule are both available |
| Every few minutes during the session | Reassess open paper plans against stored quotes. No-op when no intraday feed is configured |

## 9. Database

Keys are UUIDs. Timestamps are `timestamptz` in UTC. Session dates are `date` values meaning the exchange session in `Asia/Kolkata`. Prices are `numeric(18,4)`. Cash is `numeric(18,2)`.

`data_origin` is `demo` or `provider` on ingested and model-output rows.

### Reference and identity

```sql
exchanges (
  id uuid primary key,
  code text unique not null,          -- NSE, BSE
  timezone text not null              -- Asia/Kolkata
);

trading_sessions (
  id uuid primary key,
  exchange_id uuid not null references exchanges,
  session_date date not null,
  session_type text not null,         -- regular, special, holiday
  open_at timestamptz,
  close_at timestamptz,
  unique (exchange_id, session_date)
);

issuers (
  id uuid primary key,
  legal_name text not null,
  cin text,
  website text
);

securities (
  id uuid primary key,
  issuer_id uuid references issuers,
  isin text,
  share_class text not null,          -- EQ, DVR, PREF, PP, SME
  instrument_type text not null,      -- equity
  unique (isin, share_class)
);

listings (
  id uuid primary key,
  security_id uuid references securities,
  exchange_id uuid not null references exchanges,
  symbol text,                        -- NSE trading symbol; null on BSE-only
  bse_scrip_code text,                -- null on NSE-only
  series text,
  listing_status text not null,       -- listed, suspended, delisted
  trading_status text not null,
  lot_size integer not null default 1,
  tick_size numeric(18,4) not null,
  listed_on date,
  delisted_on date,
  provider_symbols jsonb not null default '{}',
  unique (exchange_id, symbol, series),
  unique (exchange_id, bse_scrip_code)
);

eligibility_snapshots (
  id uuid primary key,
  listing_id uuid not null references listings,
  as_of date not null,
  in_directory boolean not null,
  has_fundamentals boolean not null,
  has_history boolean not null,
  intraday_eligible boolean not null,
  in_analysis boolean not null,
  exclusion_reasons text[] not null,
  unique (listing_id, as_of)
);
```

Partial unique indexes must allow one NSE symbol to be null on a BSE row and one BSE code to be null on an NSE row. Enforce uniqueness of present symbols, not of nulls.

### Market data

```sql
price_bars (
  listing_id uuid not null references listings,
  interval_code text not null,        -- 1d, 1m, 5m
  bar_start timestamptz not null,
  open numeric(18,4) not null,
  high numeric(18,4) not null,
  low numeric(18,4) not null,
  close numeric(18,4) not null,
  volume numeric(20,2) not null,
  vwap numeric(18,4),
  source text not null,
  source_time timestamptz not null,
  ingested_at timestamptz not null,
  is_delayed boolean not null,
  is_unofficial boolean not null,
  is_final boolean not null,
  data_origin text not null,
  primary key (listing_id, interval_code, bar_start, source)
);

quotes (
  id uuid primary key,
  listing_id uuid not null references listings,
  source_time timestamptz not null,
  ingested_at timestamptz not null,
  last_price numeric(18,4),
  bid numeric(18,4),
  ask numeric(18,4),
  volume numeric(20,2),
  source text not null,
  is_delayed boolean not null,
  is_unofficial boolean not null,
  data_origin text not null
);

corporate_actions (
  id uuid primary key,
  security_id uuid not null references securities,
  action_type text not null,          -- split, bonus, dividend
  ex_date date not null,
  record_date date,
  ratio numeric(18,8),
  cash_amount numeric(18,4),
  source text not null,
  source_time timestamptz not null,
  published_at timestamptz not null,
  data_origin text not null
);

benchmarks (
  id uuid primary key,
  code text unique not null,          -- NIFTY50, NIFTY500, SENSEX
  exchange_id uuid not null references exchanges
);

benchmark_bars (
  benchmark_id uuid not null references benchmarks,
  bar_start timestamptz not null,
  close numeric(18,4) not null,
  source text not null,
  source_time timestamptz not null,
  ingested_at timestamptz not null,
  data_origin text not null,
  primary key (benchmark_id, bar_start, source)
);

benchmark_members (
  benchmark_id uuid not null references benchmarks,
  security_id uuid not null references securities,
  valid_from date not null,
  valid_to date,
  primary key (benchmark_id, security_id, valid_from)
);
```

Store raw bars as traded. Store adjustment factors from corporate actions separately. Indicators use adjusted history. Simulated fills use raw prices. A feature timestamp must be on or before the forecast information cutoff. A corporate action may affect history only after `published_at`.

Index membership used in a backtest must come from `benchmark_members` rows valid on that session, not from today's membership.

### Fundamentals

```sql
issuer_profiles (
  id uuid primary key,
  issuer_id uuid not null references issuers,
  as_of date not null,
  description text,
  segments jsonb not null default '[]',
  geographic_exposure jsonb not null default '[]',
  sector text,
  industry text,
  source_url text,
  published_at timestamptz,
  data_origin text not null
);

financial_reports (
  id uuid primary key,
  issuer_id uuid not null references issuers,
  period_end date not null,
  period_type text not null,          -- quarterly, annual
  published_at timestamptz not null,
  source_url text,
  revenue numeric(20,2),
  operating_profit numeric(20,2),
  profit_after_tax numeric(20,2),
  operating_cash_flow numeric(20,2),
  total_debt numeric(20,2),
  equity numeric(20,2),
  line_items jsonb not null default '{}',
  data_origin text not null
);

shareholding_snapshots (
  id uuid primary key,
  issuer_id uuid not null references issuers,
  as_of date not null,
  published_at timestamptz not null,
  promoter_percent numeric(8,4),
  pledge_percent numeric(8,4),
  source_url text,
  data_origin text not null
);
```

Missing numeric fields stay null. The UI prints "Not available" and the source date when a field exists. Ratios are computed in the API from stored inputs and are labelled with the period and publication date. A strong fundamental record does not create an intraday buy.

Point-in-time rule: a report is visible to a forecast only when `published_at <= info_cutoff`.

### Documents and opinions

```sql
documents (
  id uuid primary key,
  source_name text not null,
  url text,
  headline text not null,
  published_at timestamptz,
  first_seen_at timestamptz not null,
  category text not null,
  summary text,
  evidence text,
  uncertainty text,
  content_hash text not null,
  duplicate_of uuid references documents,
  info_status text not null,          -- confirmed, announced, completed, rumour, sector
  data_origin text not null
);

document_securities (
  document_id uuid not null references documents,
  security_id uuid not null references securities,
  primary key (document_id, security_id)
);

opinions (
  id uuid primary key,
  document_id uuid references documents,
  analyst_name text,
  organization text not null,
  security_id uuid not null references securities,
  recommendation text,
  reasoning text,
  holding_period text not null,       -- intraday, swing, long_term
  entry_price numeric(18,4),
  target_price numeric(18,4),
  stop_price numeric(18,4),
  published_at timestamptz not null,
  conflict_note text,
  registration_ref text,
  status text not null,               -- active, expired, withdrawn
  source_url text not null,
  data_origin text not null
);
```

Null entry, target, and stop stay null. A twelve-month target is stored as `long_term` and is never copied into a next-session sell target. Duplicate headlines share `duplicate_of` and count once as evidence. Opinion text is not a model feature until a prospective test says it improves held-out results. Until that test exists, the model weight of opinions is zero and the UI keeps them in a separate panel.

### Forecasts, plans, costs, paper, jobs

```sql
models (
  id uuid primary key,
  name text not null,
  version text not null,
  task_code text not null,
  status text not null,               -- baseline, trained, validated
  probabilities_released boolean not null default false,
  trained_at timestamptz,
  train_start date,
  train_end date,
  metrics jsonb not null default '{}',
  artifact_path text,
  unique (name, version, task_code)
);

forecasts (
  id uuid primary key,
  listing_id uuid not null references listings,
  task_code text not null,
  target_session_date date not null,
  generated_at timestamptz not null,
  info_cutoff timestamptz not null,
  reference_price numeric(18,4),
  outcome_definition text not null,
  expires_at timestamptz not null,
  model_id uuid references models,
  strategy_version text not null,
  data_age_seconds integer,
  score_kind text not null,           -- none, unvalidated, probability
  score numeric(8,4),
  range_low numeric(18,4),
  range_high numeric(18,4),
  range_meaning text,
  abstained boolean not null,
  abstain_reason text,
  validation_status text not null,
  data_origin text not null
);

forecast_evidence (
  id uuid primary key,
  forecast_id uuid not null references forecasts,
  polarity text not null,             -- support, oppose
  kind text not null,
  summary text not null,
  source_ref text
);

forecast_outcomes (
  forecast_id uuid primary key references forecasts,
  evaluated_at timestamptz not null,
  label smallint,                     -- 1, 0, null when unknown
  detail text not null
);

trade_plans (
  id uuid primary key,
  forecast_id uuid not null references forecasts,
  listing_id uuid not null references listings,
  horizon text not null,              -- today, next_session
  status text not null,               -- watch, wait_for_trigger, setup_active,
                                      -- invalidated, expired, entry_missed
  entry_trigger text not null,
  entry_min numeric(18,4) not null,
  entry_max numeric(18,4) not null,
  max_spread numeric(18,4),
  stop_price numeric(18,4) not null,
  stop_reason text not null,
  targets jsonb not null,
  time_exit timestamptz,
  deadline timestamptz not null,
  cancel_conditions text[] not null,
  quantity integer,
  reject_reason text,
  risk_budget numeric(18,2) not null,
  gross_rr numeric(12,4),
  net_rr numeric(12,4),
  created_at timestamptz not null,
  data_origin text not null
);

fee_schedules (
  id uuid primary key,
  name text not null,
  effective_from date not null,
  exchange_code text,
  product text not null,              -- delivery, intraday
  verified boolean not null,
  components jsonb not null
);

paper_accounts (
  id uuid primary key,
  name text not null,
  currency text not null default 'INR',
  starting_cash numeric(18,2) not null,
  cash numeric(18,2) not null
);

paper_orders (
  id uuid primary key,
  account_id uuid not null references paper_accounts,
  plan_id uuid not null references trade_plans,
  side text not null,                 -- buy, sell
  quantity integer not null,
  order_type text not null,
  limit_price numeric(18,4),
  status text not null,
  created_at timestamptz not null
);

paper_fills (
  id uuid primary key,
  order_id uuid not null references paper_orders,
  price numeric(18,4) not null,
  quantity integer not null,
  filled_at timestamptz not null,
  source_bar_start timestamptz not null
);

journal_entries (
  id uuid primary key,
  plan_id uuid references trade_plans,
  order_id uuid references paper_orders,
  body text not null,
  created_at timestamptz not null
);

risk_settings (
  id uuid primary key,
  max_positions integer not null,
  max_daily_loss numeric(18,2) not null,
  max_gross_exposure numeric(18,2) not null,
  default_risk_budget numeric(18,2) not null
);

risk_events (
  id uuid primary key,
  account_id uuid not null references paper_accounts,
  code text not null,
  message text not null,
  created_at timestamptz not null
);

job_runs (
  id uuid primary key,
  job_name text not null,
  session_date date,
  slot text not null,
  status text not null,               -- pending, running, succeeded, failed, skipped, partial
  scheduled_for timestamptz not null,
  started_at timestamptz,
  finished_at timestamptz,
  checkpoint jsonb not null default '{}',
  error text,
  unique (job_name, session_date, slot)
);

coverage_snapshots (
  id uuid primary key,
  as_of timestamptz not null,
  counts jsonb not null
);
```

Seed one paper account named `Default` with starting cash `100000.00` and cash `100000.00`. Seed one unverified delivery fee schedule used by the illustrative calculator. Seed default risk settings: 5 positions, daily loss limit 2000, gross exposure 100000, default risk budget 500. These are configuration, not a claim about suitable personal risk.

Forecast revisions are new `forecasts` rows that share listing, task, and target session. The original row is never updated in place. The API marks the latest row as current in the read model.

## 10. HTTP API

Base URL: `http://127.0.0.1:8080/api/v1`

Errors use `{ "code", "message", "detail" }`. Codes include `INSUFFICIENT_DATA`, `ABSTAINED`, `STALE_DATA`, `NO_INTRADAY_FEED`, `CAPABILITY_UNAVAILABLE`, `ENTRY_MISSED`, `INVALID_PLAN`, `PROVIDER_UNAVAILABLE`, `DEMO_LIVE_MISMATCH`.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/health` | API and database status |
| GET | `/health/services` | API, database, research, provider ages, mode |
| GET | `/stream/dashboard` | SSE: jobs, coverage, forecasts, plans, paper |
| GET | `/coverage` | Latest coverage counts and exclusion breakdown |
| GET | `/calendar?exchange=&from=&to=` | Sessions, holidays, special timings |
| GET | `/securities?q=&exchange=&sector=&eligibility=&origin=&page=` | Directory search |
| GET | `/securities/{id}` | Security, listings, eligibility, unmatched reason |
| GET | `/listings/{id}/bars?interval=&from=&to=` | OHLCV with source and delay flags |
| GET | `/listings/{id}/quote` | Latest quote, or 204 with a blocker when none exists |
| GET | `/market/overview` | Benchmark change, breadth among listings that have a bar, coverage caveat |
| GET | `/issuers/{id}/profile` | Description, segments, sector, sources, gaps |
| GET | `/issuers/{id}/financials` | Reports and ratios with publication dates |
| GET | `/securities/{id}/documents` | News and filings, duplicates collapsed |
| GET | `/securities/{id}/opinions` | Calls, disagreements, horizon |
| POST | `/opinions` | Manual entry of a real public call. Reject blank invented prices |
| GET | `/forecasts?horizon=today\|next&sessionDate=` | Current forecasts and abstentions |
| GET | `/forecasts/{id}` | Forecast, evidence, model status, freshness |
| POST | `/listings/{id}/explain` | Body: `{ "horizon": "today" \| "next" }`. Evidence, counterevidence, and a decision of consider, wait, skip, or insufficient data |
| POST | `/forecasts/{id}/plan` | Create a plan only when the strategy and inputs allow it |
| GET | `/plans/{id}` | Plan, costs, scenarios |
| POST | `/plans/{id}/reassess` | Move to `entry_missed`, `invalidated`, `setup_active`, or leave waiting |
| GET | `/settings/costs` | Active schedule and verified flag |
| PUT | `/settings/costs` | Replace the user schedule |
| POST | `/settings/costs/preview` | Body includes buy, sell, quantity. Returns gross, charges, net |
| GET | `/settings/risk` | Limits |
| PUT | `/settings/risk` | Update limits |
| GET | `/settings/providers` | Adapter capabilities. No secrets |
| GET | `/paper/account` | Cash, exposure, starting balance |
| POST | `/paper/orders` | Body: `{ "planId" }`. Rejects real-money wording and stale prices |
| GET | `/paper/positions` | Open paper positions |
| GET | `/paper/journal` | Journal |
| GET | `/paper/performance` | Forecast outcomes and paper results |
| POST | `/backtests` | Start a walk-forward run for one task |
| GET | `/backtests/{id}` | Report |
| GET | `/jobs` | Recent runs and the next slot |

Research service, called by the API on the Compose network:

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/health` | Process up |
| POST | `/features/build` | Build a point-in-time feature row for a listing and cutoff |
| POST | `/forecasts/run` | Score one task for a set of listings. Persist forecasts |
| POST | `/backtests/run` | Walk-forward the task and persist the report |
| POST | `/models/train` | Train only when the sample gate passes |

The research process recomputes prices, probabilities, and risk with deterministic code. A language model, when later enabled, may only extract fields from a document the user already stored and draft a summary that cites those fields.

## 11. Prediction tasks

Each task is a separate model. A stock may pass one and fail another.

| Code | Question | Label | Inputs allowed at generation |
| --- | --- | --- | --- |
| `TODAY_CLOSE_VS_PREV` | Will today's close finish above the previous close? | 1 when today close > previous close | Data timestamped at or before the cutoff. Before the open, cutoff is the previous close |
| `TODAY_REMAINING_NET` | From an executable entry estimate, does the rest of the session clear costs plus the configured buffer? | 1 when that net result is positive | Requires a delayed-or-live intraday quote newer than the freshness limit. Otherwise abstain `NO_INTRADAY_FEED` |
| `TODAY_CONDITIONAL` | Is the target touched before the stop and before the deadline? | 1 when that path happens | Same intraday requirement. Same-candle ambiguity uses the rule in section 13 |
| `NEXT_CLOSE_VS_CURRENT` | Will the next session close above the current session close? | 1 when next close > current close | Must not include the next open or any later print |
| `NEXT_CLOSE_VS_OPEN` | Will the next close finish above that session's own open? | 1 when next close > next open | The next open is part of the label only. It is not a feature for a forecast created before that open. Reassess after the open exists |
| `NEXT_CONDITIONAL` | Does the next-session plan hit its target before its stop and expiry? | 1 on that path | Pre-open features only, until the entry is reassessed with actual prices |

Every forecast response includes generation time, cutoff, target session, reference price, outcome definition, expiry, model version, strategy version, data age, supporting evidence, opposing evidence, and validation status.

An optional numeric range is a model output interval for the defined close-to-close result. The UI calls it that. It is not a predicted high or low.

Abstain reasons, stored on the forecast so the decline is part of history:

`INSUFFICIENT_DATA`, `NO_SUITABLE_TRADE`, `WAIT_FOR_CONFIRMATION`, `STALE_DATA`, `NO_INTRADAY_FEED`, `OUTSIDE_VALIDATION_SCOPE`, `SUSPENDED`, `ILLIQUID`.

Abstention does not create a trade plan.

## 12. Models and scores

Ship three layers, in this order:

1. Transparent rules, for the daily tasks only. Default rule for `NEXT_CLOSE_VS_CURRENT`: close above the 20-session average, 5-session return positive, and 20-session return above the configured benchmark. Otherwise abstain `NO_SUITABLE_TRADE`. Short history abstains `INSUFFICIENT_DATA`.
2. A shrunk frequency baseline: historical up-rate in a coarse feature bucket, pulled toward the universe base rate.
3. One cross-sectional scikit-learn gradient-boosting classifier per task. Do not train one model per stock.

Candidate daily features, dropped when an ablation does not help the validation fold:

- 1, 5, and 20 session returns
- 20-session realised volatility and ATR(14)
- distance from the 20-session average
- volume versus the 20-session average volume
- 20-session return versus the listing's benchmark
- distance to the 20-session high and low
- a small set of point-in-time event flags: earnings day, disclosed order, regulatory action

VWAP, opening range, time-of-day volume, and spread wait for an intraday feed. Adding an indicator is not a reason to keep it.

Training is separate from the daily score job. Artifacts live on the `model-artifacts` volume. The API stores the `models` row.

Display rules:

- `probabilities_released = false`: show "Unvalidated research signal" and the raw score. Do not append a percent sign that could be read as a probability.
- `probabilities_released = true`: show the calibrated probability, the test window, the sample size, the Brier score, and the baseline Brier score.
- Release probabilities only when the untouched walk-forward test beats the constant base-rate Brier score, the test has at least 500 outcomes, and the leakage checks passed.
- A language model's wording is never a probability.
- If the current regime or missing inputs sit outside the trained feature ranges documented for that model, abstain `OUTSIDE_VALIDATION_SCOPE`.

Opinions and news sentiment stay at weight zero until a prospective test, with timestamps as they were known, improves the held-out score. The first release does not wait for that test. It shows the text beside the quantitative result.

Retrain on a monthly job or when monitoring marks calibration as failed. The previous artifact stays addressable by version.

## 13. Plans, costs, and paper trading

Create a plan only from a non-abstaining forecast and a documented price rule.

Long-only in this version. Levels:

- Entry range is around the latest official close for a next-session plan, widened by a configured fraction of ATR(14), and rounded to the listing tick.
- Stop is the lower of the planned structure level and entry minus ATR(14), rounded to tick, and must be below `entry_min`.
- The first target is entry plus a configured multiple of the risk per share. A second target is optional and must use the same documented multiple.
- Deadline is the target session close for daily plans.
- Cancel when the security is suspended, the data age exceeds the limit, or price gaps through the stop before entry.

Position size for a long plan:

```
raw = floor(risk_budget / (entry_price - stop_price))
```

Then reduce `raw` for available cash after estimated buy costs, lot size, and a participation cap against recent volume. Reject the plan when the stop is not below the entry, the quantity is below one lot, cash is insufficient, or the tick rounding is invalid. The UI states that a stop is an instruction level, not a guaranteed fill, and that gaps can lose more than the risk budget.

If the observed price is outside the entry range or the spread is wider than `max_spread`, set `entry_missed` and require reassessment. Do not chase a new price inside the same plan.

Cost engine components, all configurable and effective-dated:

- brokerage, with percent, flat amount, minimum, and cap
- exchange transaction charge
- SEBI turnover charge
- stamp duty on the buy side
- securities transaction tax
- GST on the fee components the schedule marks as taxable
- slippage in basis points, stored separately from fees
- spread, stored separately from fees

Gross result, fee total, and net result are separate lines. Personal income tax is not subtracted.

The preview endpoint must implement this case with the saved schedule: buy 1 share at ₹250 and sell 1 share at ₹255. Net must equal 5 minus the schedule's charges. The UI must not present 5 as the profit unless every charge and slippage input is zero. The seeded schedule is `verified = false` and the UI says the charges are illustrative until the user saves a schedule taken from their own broker's public charge list.

Paper rules:

- Starting cash ₹1,00,000.
- An order can be created only from a plan.
- A fill price must come from a bar or quote whose time is at or after `forecast.generated_at` and at or after the order time.
- A next-session plan created after today's close cannot fill at today's close.
- A limit buy on a daily bar fills only when the raw low is at or below the limit. The report labels daily fills as approximate because the file has no queue position.
- When a daily bar contains both the target and the stop, the paper engine exits at the stop and records `path_assumption = stop_first_daily`. Finer bars, once they exist, decide by first touch in time.
- Zero-volume bars do not fill.
- Costs post on entry and exit.
- Risk limits create `risk_events` and block new orders. They do not send an order to a broker.

Journal rows record the setup, both sides of the evidence, model version, planned risk, fills, costs, and exit reason.

## 14. Validation

Walk-forward by session date. Train on earlier sessions, validate on the next window, and leave a final window untouched by feature and threshold changes.

Prevent leakage:

- Feature timestamps `<= info_cutoff`.
- Label horizon purged from training: at least one session for next-day labels.
- Fundamentals included only after `published_at`.
- Benchmark membership taken from the historical interval.
- Delisted names remain in the historical universe through `delisted_on`.
- The final test window is not used to pick features or thresholds.
- News and opinions whose historical "known at" time cannot be reconstructed are excluded from backtests and reported as a prospective-only input.

Report, when the sample exists:

- precision among the top bucket of each session
- Brier score against the base-rate baseline
- a reliability table
- net expectancy after costs and profit factor
- maximum drawdown of the paper equity curve
- trade count, turnover, exposure, and holding time
- splits by benchmark regime and by liquidity bucket
- the sample size

If the sample is too small, the report says so and `probabilities_released` stays false. Do not state a target win rate.

## 15. Interface

Responsive pages, INR formatting, IST timestamps, and plain language.

| Route | Content |
| --- | --- |
| `/today` | Current-session forecasts, abstentions, data age |
| `/next` | Next-session watchlist |
| `/market` | Benchmarks, breadth, calendar, coverage caveat |
| `/securities` | Search the ingested directory and filters for eligibility |
| `/securities/:id` | Listings, chart, financials, filings, opinions, explain action |
| `/plans/:id` | Entry, stop, targets, costs, scenarios, status |
| `/paper` | Account, positions, orders |
| `/journal` | Paper journal |
| `/performance` | Saved forecasts and later outcomes |
| `/backtests` | Validation reports |
| `/coverage` | Counts, exclusions, service health, job runs |
| `/settings` | Mode, providers, costs, risk, schedule |

The explain action answers "What evidence supports an intraday or next-session trade here?" with support, opposition, conditions, levels when justified, and an explicit wait, skip, or insufficient-data result.

Empty states are expected. Do not fill them with sample signals while `APP_MODE=live`.

## 16. Tests that must exist

- The same ISIN and share class link NSE and BSE; a different share class does not; similar names do not.
- Delayed and unofficial flags survive ingestion and reach the API.
- Duplicate bars and out-of-order files do not double-count.
- Holiday, weekend, and short-session clocks select Today and Next correctly.
- A report with `published_at` after the cutoff is invisible to features.
- The next open is absent from features of a forecast generated before that open.
- Today tasks and next-session tasks can disagree on the same listing.
- The ₹250 to ₹255 preview matches the configured schedule and is not hard-coded to ₹5.
- Quantity uses the floor formula and is rejected when the stop is above the entry.
- A daily bar that touches both target and stop exits at the stop.
- A fill cannot use a price from before the signal.
- Missing credentials in `live` do not return demo rows.
- Duplicate documents count once. A long-term target is not copied into a daily plan.
- Abstention produces no plan.
- Restarting the database container keeps accounts and forecasts.
- A missed end-of-day job backfills when the file is available.
- A missed intraday slot is recorded and is not emitted as a fresh alert.
- Compose port bindings are `127.0.0.1` only.

State in `docs/capabilities.md` which adapters were exercised on real files and which were exercised on fixtures only.

## 17. Deliverables beyond this file

- Runnable Compose stack and Windows start, stop, health, backup, and restore scripts.
- `.env.example` and a generated `.env`.
- Architecture, provider, prediction, cost, and operations docs.
- Demo fixtures with at least one dual-listed name, one SME, one suspended listing, one short-history listing, one duplicate filing, and two conflicting opinions.
- Strategy and model notes, plus the real validation report once a run has completed. Before that, the report slot says no validated run yet.
- The capability list: working, blocked, and incomplete.

## 18. Decisions already made

| Topic | Decision |
| --- | --- |
| UI updates | Server-sent events |
| Cache and queue | PostgreSQL `job_runs` only |
| Language model | Off. Quantitative code owns numbers |
| Intraday signals | Implemented as tasks, abstained until a licensed feed is configured |
| Default prices | Official end-of-day files, with unofficial delayed daily fallback |
| Broker | Not implemented |
| Direction | Long-only plans |
| Model grain | One cross-sectional model per task |
| Probability text | Shown only after the calibration gate |
| Host OS scripts | PowerShell, because the target machine is Windows |
