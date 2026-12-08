# Equity Desk

Personal local application for researching NSE and BSE equities. It runs on this Windows computer for one user. Published ports listen on `127.0.0.1` only.

## Required installs

Install these tools before the first start. Keep these versions. PostgreSQL is not installed on Windows; Docker Compose runs PostgreSQL 16.

| Tool | Use |
| --- | --- |
| Docker Desktop with the WSL2 backend | Runs PostgreSQL 16 and the application containers |
| Git | Version control |
| Node.js 22 LTS (includes npm) | Frontend |
| Eclipse Temurin JDK 21 | Spring Boot API |
| Python 3.12 | Research service, for local checks outside the container |

Do not install a separate PostgreSQL server, Redis, or a broker application.

The research container itself uses Python 3.12. A host install of Python 3.12 is for later local tests. The Compose stack does not use a different Python.

## Start and stop

From this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\start.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\windows\stop.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\windows\health.ps1
```

The first start copies `.env.example` to `.env` when `.env` is absent and writes a generated database password. A later start leaves `.env` unchanged. Provider keys in that file stay empty until you add one yourself.

After a healthy start:

- Web UI: http://127.0.0.1:5173
- API health: http://127.0.0.1:8080/api/v1/health
- Research health: http://127.0.0.1:8090/health

`stop.ps1` stops the containers and keeps the `pgdata` and `model-artifacts` volumes. Running `start.ps1` again reuses those containers and that data.

To copy the database out and back in:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\backup.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\windows\restore.ps1 -InputPath .\data\backups\equitydesk-YYYYMMDD-HHMMSS.dump
```

Backups are written under `data\backups`, which is not committed. Restore stops the API while `pg_restore` runs, then starts it again.

## What must stay running

Leave these running after you start the desk:

- Docker Desktop
- the Compose services `postgres`, `api`, `research`, and `web`

Closing the editor does not stop Compose. `stop.ps1`, quitting Docker Desktop, sleep, and shutdown do.

## Schedules and sleep

Scheduled jobs pause while the computer sleeps or is shut down. They also pause while Docker Desktop is not running. On the next start, the API is responsible for reconciling work that was missed. It does not turn an old intraday slot into a new alert. This setup phase does not run those jobs yet.
