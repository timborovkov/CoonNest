# examples/

> **Nothing in this directory has been run against real hardware yet.**
>
> Treat everything here as a **sketch** of what the artifact is likely to look like when RaccoonNest actually gets built — not production code, not "ready to use." The plans in [`../plan/`](../plan/) are the source of truth. These examples illustrate what those plans would materialize into.
>
> Expect: rough edges, missing error paths, placeholder values, untested flags, wrong assumptions. Read before you run. Don't copy blindly.
>
> Examples get promoted (moved out of `examples/`, tested end-to-end, and documented) phase by phase as each part of RaccoonNest actually ships.

## What's here

| Path | Purpose | Status |
|---|---|---|
| [`raccoonnest-config.example.json`](./raccoonnest-config.example.json) | Shape of the central config file (hardware inventory, subdomains, owner) | Sketch — matches the plan, not yet wired to anything |
| [`scripts/`](./scripts/) | Bootstrap, backup, power, health-check scripts | Sketch — the shape of each script, untested on real hardware |
| [`compose-templates/`](./compose-templates/) | Docker Compose files for each service Coolify would deploy | Sketch — pulled from service docs + plan assumptions |
| [`status-page/`](./status-page/) | FastAPI app for the public per-box status pages | Sketch — renders, but not deployed anywhere real |

## To be drafted later

The following examples are referenced by the plan but haven't been sketched yet. They'll appear here when the matching phase lands:

- Example `ufw` + `fail2ban` rule set (referenced in the SSH hardening section).
- Example `restic` exclude file (referenced in backup runbooks).
- Example Cloudflare Access policy JSON (for email-OTP gated services).
- Example `age` recipient file for encrypted secrets.

## Promotion policy

When a phase lands on real hardware:

1. The relevant artifact gets exercised end-to-end against a real box.
2. Bugs found during that exercise get fixed in-place.
3. Once it's actually running in production, it moves out of `examples/` into its eventual home (e.g. `scripts/`, `config/`) alongside the runbook that documents it.
4. This README's status column gets updated.

Until then, assume it's wrong until proven right.
