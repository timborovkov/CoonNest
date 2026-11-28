# ADR 003: Business internet with static IP

**Date:** 2026-04-18
**Status:** Superseded for homelab connectivity by [ADR 010](010-tailscale-private-access.md)

## Context

RaccoonNest needs:
- A stable public IP for DNS A records (Minecraft, Forgejo SSH port forward)
- Client IP whitelisting (Azure, AWS, database access for client work — avoids the "my VPN exit IP changes and my access breaks" problem)
- Reliable fibre with low contention

Residential plans in most markets give you a dynamic IP and no recourse when it changes. A small VPS + DDNS combo can work but adds ongoing cost, latency, and another moving part.

## Decision

**Business-grade internet plan with a static public IPv4.**

- ≥1 Gbps fibre where available, ≥500/100 otherwise
- Static IP included on the plan (not an add-on that can be revoked)
- Bring-your-own-router allowed (or bridge-mode on the ISP's router)
- No SLA upgrades — not worth the premium at this scale

> **In my implementation.** Telia Business Internet at 1 Gbps fibre, static IP included free, contracted to my Estonian OÜ at my home address in Tallinn. Billed ~€40-60/month +VAT. The OÜ contract makes the full amount tax-deductible through the company, dropping the effective cost to ~€35-50/month. Telia is effectively the only Estonian ISP that gives a static IP on a consumer-speed fibre plan under a business contract.

## Consequences

### Positive

- Static IP solves client-whitelisting without a VPN
- Business-grade plans usually get higher priority support
- Bridge-mode support lets me run my own router
- (In my case) the business contract makes the ISP bill deductible through the OÜ

### Negative

- A business plan is typically 1.5-2× the price of residential
- Ordering / billing friction if you're contracting under a legal entity

### Neutral

- Doesn't replace Cloudflare Tunnel — tunnel still used for HTTP to hide origin and get DDoS protection

## Alternatives considered

- **Residential plan + VPS for static IP** — cheaper monthly but adds ongoing VPS cost and complexity
- **Residential + DDNS** — breaks client whitelisting and Minecraft stability
- **Residential + Cloudflare Spectrum for TCP** — Spectrum is a paid tier at any useful scale
