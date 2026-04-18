# Hardware

Physical inventory for RaccoonNest boxes and peripherals.

## Boxes

- [`raccoonnest-main.md`](./raccoonnest-main.md) — infrastructure mini PC
- [`raccoonnest-ai-1.md`](./raccoonnest-ai-1.md) — AI GPU desktop
- `raccoonnest-ai-N.md` — (add as additional AI boxes are deployed)
- `raccoonnest-agent.md` — (add if third-box OpenClaw isolation is adopted)

## Peripherals inventory

| Item | Model | Purchased | Purpose |
|---|---|---|---|
| UPS A | _(e.g., APC BX950MI)_ | _(date)_ | Main box power backup |
| UPS B | _(e.g., APC BR1500MI)_ | _(date)_ | AI box power backup |
| Smart plug A | Shelly Plug S | _(date)_ | Remote power cycle main |
| Smart plug B | Shelly Plug S | _(date)_ | Remote power cycle ai-1 |
| Surge strip | _(model)_ | _(date)_ | Upstream of UPSes |
| External backup drive | _(2-4 TB USB 3 HDD)_ | _(date)_ | Local restic target |
| Vault SSD | _(Samsung T7 250GB)_ | _(date)_ | LUKS vault, physically separate |
| USB backpack (VeraCrypt) | _(brand + size)_ | _(date)_ | KeePassXC cold backup |
| Recovery USB · MAIN | _(brand + 64GB)_ | _(date)_ | Bootable Ubuntu + bootstrap |
| Recovery USB · AI | _(brand + 64GB)_ | _(date)_ | Bootable Ubuntu + bootstrap |
| Trezor Safe 3 | — | _(date, from trezor.io only)_ | Hardware crypto wallet |
| YubiKey 5C NFC ×2 | — | _(date)_ | Hardware 2FA |

## Physical layout

_(Optional: a simple ASCII sketch or photo-reference of where things sit in the apartment. Helps a successor understand what's what.)_

```
Desk / shelf area:

  [raccoonnest-main]  [raccoonnest-ai-1]
  [UPS A]          [UPS B]
  
  Smart plugs A, B hidden behind strip
  Surge strip on floor
  External backup drive: under desk, cable to main
  
  Drawer with recovery USBs + Trezor in bedroom nightstand
  Backpack with VeraCrypt USB + YubiKey: wherever backpack is
```

## Related

- [`40-network.md`](../40-network.md)
- [`60-runbooks/full-setup-main.md`](../60-runbooks/full-setup-main.md)
- [`60-runbooks/full-setup-ai.md`](../60-runbooks/full-setup-ai.md)
