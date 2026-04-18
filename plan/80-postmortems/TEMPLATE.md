# Postmortem: {short-title}

**Date:** YYYY-MM-DD
**Severity:** {Low | Medium | High | Critical}
**Author:** Tim
**Status:** {Open | Closed}

## Summary

One paragraph. What happened, what was affected, how long it lasted.

## Timeline

All times in your local timezone. Use your best reconstruction; don't fabricate precision.

- **HH:MM** — First sign of issue (alert, user report, own observation)
- **HH:MM** — Acknowledged
- **HH:MM** — Initial hypothesis formed
- **HH:MM** — Tried fix X — result
- **HH:MM** — Root cause identified
- **HH:MM** — Fix deployed
- **HH:MM** — Verification complete
- **HH:MM** — All services green

## What broke

- Service(s) affected
- Users affected (just you, or guests/clients too?)
- Data affected (was any lost, corrupted, or at risk?)

## Root cause

Why did this actually happen? Not just "the symptom" — the underlying cause.

If unsure: "Suspected cause: X. Next time this happens, check Y to confirm."

## Detection

- How did you find out?
- Did existing monitoring catch it? If not, why?
- Time from incident start → detection: ___ minutes

## Resolution

Steps actually taken, in order, including things that didn't work.

## What went well

- What made this easier than it could have been?
- Which docs, scripts, or tools helped?

## What went poorly

- What slowed you down?
- What misled you?
- What documentation was wrong or missing?

## Action items

Each with an owner (usually you) and a target date. Track until closed.

- [ ] **Action 1** — description. Target: YYYY-MM-DD
- [ ] **Action 2** — description. Target: YYYY-MM-DD

Examples:
- [ ] Add Uptime Kuma monitor for the specific failure mode that wasn't caught
- [ ] Update `box-down.md` runbook with the new troubleshooting step
- [ ] Rewrite the confusing section in `backups-setup.md`
- [ ] Add `set -e` to script X that silently failed

## Lessons

The single most important takeaway. If you had to tell one sentence to future-you, what would it be?

## Related

- Runbook(s) referenced during incident
- ADRs relevant to the decision that led here (if any)
- Previous postmortems with similar pattern (good to notice trends)
