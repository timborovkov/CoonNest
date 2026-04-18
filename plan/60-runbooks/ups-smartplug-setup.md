# Runbook: UPS + Smart Plugs + Surge Protection

**Last updated:** 2026-04-18
**Time:** 1 hour
**Prerequisites:** UPSes purchased (APC BX950MI + APC BR1500MI or equivalent), Shelly Plug S ×2, surge strip

## Physical arrangement

```
Wall outlet
  └── Surge-protected power strip
        ├── Smart Plug A → UPS A (APC BX950MI) → raccoonnest-main
        └── Smart Plug B → UPS B (APC BR1500MI) → raccoonnest-ai-1
```

Smart plug is BEFORE the UPS so cycling the smart plug also power-cycles the UPS (recovery from hung UPS state).

## Step 1: Smart plug setup (Shelly Plug S)

Per plug:
1. Plug Shelly into wall, follow Shelly app to add to Wi-Fi
2. **Disable cloud control:** Shelly app → Settings → Cloud → Off
3. Router: reserve static DHCP for the plug (e.g., `192.168.1.60`, `192.168.1.61`)
4. Test local API:
   ```bash
   curl -X POST "http://192.168.1.60/relay/0?turn=on"
   curl "http://192.168.1.60/status"   # returns JSON with relay state
   ```
5. Set passcode in Shelly web UI (Settings → Advanced → Restrict Login). Save to Vaultwarden.

## Step 2: UPS wiring + USB

1. Power off both boxes (if running)
2. Unplug boxes from wall
3. Plug surge strip into wall
4. Plug smart plugs into surge strip
5. Plug UPS into smart plug
6. Plug box into UPS **battery-protected outlet** (not just surge outlet)
7. Connect UPS USB cable to box USB port
8. Power on surge strip → smart plug → UPS → box

## Step 3: Install `apcupsd` on each box

On `raccoonnest-main`:
```bash
sudo apt install -y apcupsd
sudo vim /etc/apcupsd/apcupsd.conf
```

Set:
```
UPSNAME raccoonnest-main-ups
UPSCABLE usb
UPSTYPE usb
DEVICE
POLLTIME 60
BATTERYLEVEL 20
MINUTES 5
TIMEOUT 0
```

`BATTERYLEVEL 20` = shutdown at 20% remaining. `MINUTES 5` = shutdown after 5 min on battery as backup trigger.

```bash
sudo vim /etc/default/apcupsd
# Set: ISCONFIGURED=yes

sudo systemctl enable --now apcupsd
sudo apcaccess status
```

Should show `STATUS : ONLINE`, `LINEV`, `BCHARGE` etc.

Repeat on `raccoonnest-ai-1`.

## Step 4: Power control script

On `raccoonnest-main` (`/root/scripts/power.sh`):

```bash
#!/bin/bash
SHELLY_MAIN="192.168.1.60"
SHELLY_AI_1="192.168.1.61"

case "$1" in
    main-cycle)
        curl -s -X POST "http://$SHELLY_MAIN/relay/0?turn=off"
        sleep 15
        curl -s -X POST "http://$SHELLY_MAIN/relay/0?turn=on"
        ;;
    ai-1-off)
        curl -s -X POST "http://$SHELLY_AI_1/relay/0?turn=off"
        ;;
    ai-1-on)
        curl -s -X POST "http://$SHELLY_AI_1/relay/0?turn=on"
        ;;
    ai-1-cycle)
        curl -s -X POST "http://$SHELLY_AI_1/relay/0?turn=off"
        sleep 15
        curl -s -X POST "http://$SHELLY_AI_1/relay/0?turn=on"
        ;;
    status)
        echo "=== main ==="
        curl -s "http://$SHELLY_MAIN/status" | jq .relays[0]
        echo "=== ai-1 ==="
        curl -s "http://$SHELLY_AI_1/status" | jq .relays[0]
        ;;
    *)
        echo "Usage: $0 {main-cycle|ai-1-off|ai-1-on|ai-1-cycle|status}"
        echo "(no main-off — cycling main kills this script's host)"
        ;;
esac
```

```bash
sudo chmod +x /root/scripts/power.sh
```

Usage (from anywhere with Tailscale):
```bash
ssh tim@raccoonnest-main "sudo /root/scripts/power.sh status"
ssh tim@raccoonnest-main "sudo /root/scripts/power.sh ai-1-cycle"
```

## Step 5: ntfy alerts for UPS events

apcupsd runs scripts on UPS events. Edit `/etc/apcupsd/apccontrol` or add handler scripts for:
- `onbattery` — UPS switched to battery (power outage started)
- `offbattery` — UPS returned to line power (outage ended)
- `lowbattery` — battery is low, shutdown imminent
- `battattach` / `battdetach` — battery replaced or disconnected

Example `/etc/apcupsd/onbattery`:
```bash
#!/bin/bash
curl -s -d "[$(hostname)] UPS on battery — power outage" "https://ntfy.sh/$(cat /root/.ntfy-topic)"
```

```bash
sudo chmod +x /etc/apcupsd/onbattery
```

Do the same for `offbattery` ("Power restored") and `lowbattery` ("UPS battery low, shutdown soon").

## Step 6: BIOS AC Power Recovery

Verify both boxes have **AC Power Recovery: Always On** in BIOS so they auto-boot after outages that exceed UPS runtime.

## Verification

- [ ] Both smart plugs respond to local API curl calls
- [ ] `apcaccess status` on both boxes shows ONLINE
- [ ] Pulling wall power triggers `onbattery` → ntfy alerts
- [ ] Restoring power triggers `offbattery` → ntfy alerts
- [ ] On simulated long outage (or actual low battery), box shuts down cleanly at 20%
- [ ] After simulated outage + return, boxes auto-boot (AC Power Recovery works)
- [ ] Power control script cycles ai-1 successfully

## Maintenance

- UPS battery life: 3-5 years. Replace when `apcaccess` shows warnings or runtime <5 min
- Test annually: unplug box from UPS, time how long it lasts under typical load
- Clean UPS vents of dust yearly

## Related

- [`full-setup-main.md`](./full-setup-main.md) — BIOS AC Power Recovery
- [`monitoring-setup.md`](./monitoring-setup.md) — ntfy configuration
