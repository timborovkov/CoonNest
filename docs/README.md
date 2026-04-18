# docs/

Empty on purpose.

This folder is where **post-implementation documentation** lives — written based on what I actually did, not what I planned to do. It fills in as RaccoonNest actually gets built.

## The split from `plan/`

- [`../plan/`](../plan/) = what I intend to do, written before touching hardware. Shopping lists, priority tiers, step-by-step setup guides, ADRs, failsafes. Accurate as intent.
- [`./`](.) (this folder) = what actually happened and how it actually works. Written during and after each phase ships. Accurate as reality.

The two diverge the moment anything real happens — hardware ships different from what I budgeted for, a runbook turns out to need three extra steps on real Ubuntu, a service behaves differently than the docs suggested. The plan captures the original thinking; `docs/` captures the ground truth.

## What goes here (as phases ship)

- **Deployed-system setup guides** — the "how I actually set this up" version of each `plan/60-runbooks/*` file, with screenshots of the real UI, actual flag values, gotchas discovered, and fixes for things the plan got wrong.
- **Operational workflows** — how to do common tasks on the running system: "add a new user to Vaultwarden", "publish a new subdomain", "restore a file from last Tuesday", "swap out a UPS battery".
- **Configuration references** — what the actual `raccoonnest-config.json` looks like (sanitized), what the deployed Cloudflare Access policies are (by structure, not secret), which Coolify projects exist and what they deploy.
- **Troubleshooting notes** — incidents that didn't warrant a full postmortem but are worth remembering. "When X happens, check Y first."
- **Phase retrospectives** — after each P-tier lands, a short writeup of what actually took the time, what the plan got right/wrong, what got deferred.

## Promotion policy

When a phase lands:

1. The relevant `plan/60-runbooks/*.md` gets copied (or rewritten) into a matching `docs/` file, updated to reflect reality.
2. Artifacts in [`../examples/`](../examples/) that were exercised during the build get promoted out — `examples/scripts/backup.sh` becomes `scripts/backup.sh`, referenced by the `docs/` version of the backup setup guide.
3. The `plan/` version stays as-is for historical record (useful for comparing intent vs reality, and for others adapting the plan).

Today, nothing has shipped. This folder exists as a promise, not content.
