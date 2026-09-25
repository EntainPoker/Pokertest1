# Project Links & Environments

## Deployed App (Render)

- **Live site:** https://entain-poker-render.onrender.com
- **Player login:** https://entain-poker-render.onrender.com/login
- **Admin back office:** https://entain-poker-render.onrender.com/admin
- **Render dashboard:** https://dashboard.render.com (service: `Entain Poker Render`)
- **Plan:** Free tier — instance spins down when idle, first request can take 50+ seconds

## Source Control

- **GitHub repo:** https://github.com/EntainPoker/Pokertest1
- **Branch:** `main`
- **Auto-deploy:** enabled — pushing to `main` triggers a Render deploy

## Test Credentials

Seeded by `npm run seed` in `packages/server` (see `src/seeds/seed-test-accounts.ts`).

| Type | Username | Password | Notes |
|------|----------|----------|-------|
| Player | `testplayer1` | `password123` | 1000 starting balance |
| Player | `testplayer2` | `password123` | 1000 starting balance |
| Player | `testplayer3` | `password123` | 1000 starting balance |
| Admin | `admin` | `admin123` | Back office access |

Default seeded game: **Spin & Go #1** — 3 players, buy-in 1, 500 starting chips, 3-min blind levels.

These are non-production test accounts for a play-money demo app.

## Related Reporting

- **Poker Incident Report** — generated from Jira POK project, spec in `INCIDENT_REPORT_SPEC.md`
- Output saved to: `Desktop\Kiro Incident Reports\poker-incident-report.html`
