# ADR 008: Deferring personal finance tooling

**Date:** 2026-04-18
**Status:** Accepted

## Context

Initial plan included a generic self-hosted finance app (Firefly III, Actual Budget, etc.) for expense tracking and budgeting. Reconsidered because:

- Receipts and financial documents are already fully covered by Paperless-ngx.
- A dedicated finance/invoicing tool is planned as a future custom project — when it lands, it'll supersede what a generic finance app would do.
- Deploying Firefly III now would mean a migration later.
- In the meantime, bank statement exports into Paperless + a spreadsheet cover the actual needs.

## Decision

**Skip the generic self-hosted finance app.** For now:

- **Receipts and financial documents:** Paperless-ngx at `receipts.<your-domain>`
- **Bank statements:** CSV exports archived in Syncthing or Paperless
- **Finance tracking:** whatever manual workflow you already use (spreadsheet, bank app, accountant)
- **Future:** a custom tool (or a chosen off-the-shelf option) handles invoicing + accounting when built

Reserved subdomain: `invoicing.<your-domain>` (placeholder for the future app — not configured).

## Consequences

### Positive

- One fewer service to maintain now
- No migration later from a generic finance app to the eventual custom tool
- Paperless-ngx already solves the "where are my receipts" problem

### Negative

- No automated expense categorization / budgeting in the near term
- Manual tracking means more accountant involvement until the custom tool ships

### Neutral

- Decision revisitable — if the custom tool takes >12 months, revisit whether a generic app (Firefly III, Actual Budget) is worth as a bridge

> **In my implementation.** The eventual tool is a Next.js accounting/invoicing app tailored to my Estonian OÜ: invoicing in EUR, VAT handling, 7-year record retention wired into the `financial` restic tag. That tax-deductibility and invoicing workflow is specific to operating through an OÜ, so the off-the-shelf options don't fit well.

## Alternatives considered

- **Firefly III** — rejected for the reasons above
- **Actual Budget** — simpler UI but single-currency, limited bank-feed integrations outside the US
- **ezBookkeeping** — newer, less mature
- **Just use the bank app** — insufficient for entity-level tracking

## Related

- [`plan/00-architecture.md`](../00-architecture.md) — P1 services deliberately omit a generic finance app
