# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

ChipsGuessr is GeoGuessr for bags of chips. The player sees a chips package and clicks on a world map. The score depends on the distance between the click and the nearest country where the product is sold (0 km if the click is inside one of those countries).

- Data:
  - Country borders: Natural Earth "Admin 0 – Countries" 1:50m (v5.1.2), committed in `db/data/natural_earth/` and imported into `countries` by `Countries::Importer`. Overseas territories stay in their country (see issue #20).
  - Chips: an Open Food Facts snapshot of the `en:crisps` category, committed in `db/data/open_food_facts/` (built by `script/open_food_facts/chips_snapshot`) and imported into `products` and `countries_products` by `Products::Importer`.
- Spatial queries will use PostGIS (Postgres 18). PostGIS is enabled (migration `EnablePostgis`) and Active Record uses the `postgis` adapter (cache, queue and cable stay on `postgresql`). Spatial conventions:
  - Spatial columns are `geography` (distances in meters), SRID 4326.
  - Borders are always `MultiPolygon`.
  - In WKT and PostGIS, points are (longitude latitude). In code and tests, name `lon`/`lat` explicitly.
- V1 scope: an anonymous 5-round game. No accounts, no leaderboard.

## Working rules

- Reply in the user's language. Code, identifiers, comments, commit messages and files stay in English.
- New behaviour follows the TDD workflow below.
- A task is done only when `bin/ci` is green. The only exception is the red step of the TDD workflow.
- Work in small steps and briefly explain your choices: this is a learning project.
- Never commit without the user's explicit approval. Never push: the user does.
- Ask before adding a gem, an importmap pin or a migration.
- Never connect to the production server or run `kamal` commands. Prepare the config and commands; the user runs them.

## TDD workflow (one brick at a time)

1. **Rules first.** The user defines the expected behaviour in plain words, with concrete
   examples. Don't write tests until the rules are agreed. Deferred ideas become GitHub issues
   (see "Working from issues").
2. **Branch.** Every change (code or docs) goes on a branch from an up-to-date `main`.
   Never commit directly on `main`: it is always green and every push to it deploys.
3. **Red.** Write only the tests, no implementation. Propose them first (plan mode),
   then run them and show they fail for the right reason (missing class or method,
   not a syntax or setup error). Commit the tests alone: "Add <X> specification tests
   (failing on purpose)".
4. **Green.** Write the simplest code that passes. Never modify `test/`:
   `git diff <red-commit> -- test/` must stay empty. If a test looks wrong, stop and explain.
   Name the constants of the rules. Flag uncovered edge cases instead of handling them.
   Run the test file, then `bin/ci`.
5. **Refactor.** Only while green, without changing behaviour. "Nothing to refactor" is a valid outcome.
6. **Try it locally.** For any change visible in the browser, check it on localhost with
   `bin/dev` before pushing. Claude verifies with a browser tool when one is available;
   the user does the final visual check.
7. **Ship.** Commit the implementation separately. Open a PR with `gh`
   (rules + tests-first in the description). The user merges with a merge commit, never squash,
   to keep the red → green history.

## Working from issues

The backlog lives in GitHub Issues, used through `gh` (no MCP server). Labels: `ready` (can be
picked), `ux`, `bug`, `data`.

- **"what's next?"**: list the open issues labelled `ready`
  (`gh issue list --label ready --state open`), with a one-line summary of each.
- **"work on #N"**:
  1. Read the issue (`gh issue view N`).
  2. Branch `N-short-slug` from an up-to-date `main`.
  3. Show the plan and the red tests, then wait for the user's approval.
  4. Red commit, green commit, refactor (TDD workflow above).
  5. Try it with Playwright.
  6. Stop with a short report. The user pushes.
  7. Once the branch is pushed, open the PR with `Closes #N` in its description.
- If the issue is unclear, ask in the plan instead of guessing.
- New deferred ideas become issues (`gh issue create`, with a label, not `ready`). The user
  decides what is `ready`.

## Conventions

- Business logic lives in namespaced service objects under `app/services` (e.g. `Rounds::Scorer`) with a `.call` interface. Keep models and controllers thin.
- Tests: Minitest only. System tests (`test/system`, headless Chrome) cover the browser interactions; keep them few.

## Commands

- `bin/setup`: install gems, prepare the DB, then start the server (`--skip-server` to not start it, `--reset` to reset the DB)
- `bin/dev`: start the dev server (plain `rails server`; no Procfile, no JS/CSS build step)
- `bin/ci`: run the full local CI pipeline defined in `config/ci.rb` (setup, rubocop, bundler-audit, importmap audit, brakeman, tests, seed replant, system tests)
- `bin/rails countries:import`: import country borders from `db/data/natural_earth/` (idempotent, upsert by ISO code). In production the user runs `bin/kamal app exec 'bin/rails countries:import'`.
- `bin/rails products:import`: import chips from `db/data/open_food_facts/chips.json` (idempotent, upsert by code, replaces each product's countries; run it after `countries:import`). In production the user runs `bin/kamal app exec 'bin/rails products:import'`.
- `bin/rails test`: unit/integration tests
- `bin/rails test:system`: system tests (headless Chrome)
- `bin/rails test test/models/foo_test.rb:42`: a single file or a single test by line
- `bin/rubocop`: lint (rubocop-rails-omakase style; `-a` to autocorrect)
- `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit`: security scans

Tests need a local PostgreSQL (`chipsguessr_development` / `chipsguessr_test`). In GitHub Actions they connect through `DATABASE_URL`.

## Architecture

Uses the Rails 8 "no build" defaults:

- **Frontend**: Hotwire (Turbo + Stimulus) served through importmap-rails and Propshaft. There is no Node/npm. Pin JS dependencies with `bin/importmap pin <pkg>` (written to `config/importmap.rb`). Stimulus controllers in `app/javascript/controllers/` are auto-registered.
- **Background/infra**: Solid Queue (jobs), Solid Cache, Solid Cable, all database-backed. In production each one has its own Postgres database with its own schema file (`db/queue_schema.rb`, `db/cache_schema.rb`, `db/cable_schema.rb`) and migrations path (see `config/database.yml`). Solid Queue runs inside Puma (`SOLID_QUEUE_IN_PUMA`). Recurring jobs go in `config/recurring.yml`.
- **Deploy**: Kamal (`config/deploy.yml`, `.kamal/`) builds the `Dockerfile` and runs it behind Thruster on a personal Debian server, exposed through a Cloudflare Tunnel at `chipsguessr.alobase.dev`. The Cloudflare Tunnel terminates TLS and sends plain HTTP to kamal-proxy on port 80 (Rails uses `assume_ssl`/`force_ssl`). Postgres 18 + PostGIS (`postgis/postgis:18-3.7`) runs as the `db` Kamal accessory on the same server, reached by the app as `DB_HOST=chipsguessr-db`. `.kamal/secrets` takes `RAILS_MASTER_KEY` and `POSTGRES_PASSWORD` from the environment when set, otherwise from `config/master.key` and the macOS keychain (service `chipsguessr-postgres`).
- **Continuous deployment**: the `deploy` job in `.github/workflows/ci.yml` runs `bin/kamal deploy` on every push to `main`, after all other jobs pass. It uses the `production` GitHub environment, joins the tailnet with `tailscale/github-action` (workload identity, `tag:ci`; the Tailscale trust credential expects GitHub's subject with numeric IDs, `repo:Alobeast@40788065/chipsguessr@1475744142:environment:production`, while `repo:Alobeast/chipsguessr:...` gets a 403), loads `secrets.SSH_PRIVATE_KEY` into an ssh-agent and trusts only the host keys in `vars.SSH_KNOWN_HOSTS` (strict host key checking). Deployments are queued, never run in parallel. The image is built on the runner and pushed through Kamal's local registry over SSH.
