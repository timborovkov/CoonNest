# Runbook: Use Recovery USB to Rehydrate a Box

**Last updated:** 2026-04-18
**Prerequisites:** Recovery USB built per [`recovery-usb-build.md`](./recovery-usb-build.md), fresh or replacement hardware, access to age private key

## When to use this

- Total loss of `raccoonnest-main` (theft, fire, hardware failure) — you're standing up replacement hardware
- Total loss of `raccoonnest-ai-1` — same
- Testing recovery (highly recommended annually)
- Cloning a box to spare hardware for a "hot spare" configuration (rare)

## The big picture

1. Install Ubuntu from USB (first partition — the bootable installer)
2. Boot into fresh Ubuntu
3. Mount the USB's data partition
4. Run `bootstrap.sh` → it decrypts config + secrets with your age key → installs + configures everything → restores from B2

End state: the box is back, usable, with all data from last night's backup.

## Prerequisites check (before recovery)

You need:
- [ ] Replacement hardware matching or exceeding original specs
- [ ] Recovery USB (either one — they're interchangeable via the `bootstrap.sh` dispatcher)
- [ ] age private key:
  - From Vaultwarden, OR
  - From VeraCrypt USB in your backpack, OR
  - From sealed paper envelope at home
- [ ] Network connectivity (ethernet; install won't need internet but bootstrap does)
- [ ] Ability to log into Cloudflare, Tailscale admin (for re-auth if needed)

## Step 1: Install Ubuntu

Plug Recovery USB. Power on hardware. Boot menu (F12/F10/F12 depending on brand) → UEFI USB.

Follow standard Ubuntu Server 24.04 install (see [`full-setup-main.md`](./full-setup-main.md) Step 1):
- Hostname: **same as before** (`raccoonnest-main` or `raccoonnest-ai-1`)
- Username: `tim`
- LUKS encryption on data partition: yes
- OpenSSH server: yes
- Import GitHub SSH keys: yes

Complete install, reboot, remove USB when prompted. Boot into fresh Ubuntu.

## Step 2: Log in and base prep

Console login. Then:
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install age (needed for decryption)
sudo apt install -y age

# Plug recovery USB back in
lsblk
# Identify the data partition (FAT32, labeled RACCOONNEST)
sudo mkdir -p /mnt/usb
sudo mount /dev/sdX3 /mnt/usb

ls /mnt/usb/raccoonnest-bootstrap/
```

## Step 3: Provide age private key

You have three places to get it from. Pick whichever is accessible:

### If from Vaultwarden (you have phone/laptop with working Vaultwarden)
On your phone or laptop, open Vaultwarden, find "age-private-key" note, copy the key. On the recovery box:
```bash
vim /tmp/age-key.txt
# Paste key (including the AGE-SECRET-KEY-1... line), save
chmod 600 /tmp/age-key.txt
```

### If from VeraCrypt USB in backpack
```bash
# Plug USB, mount VeraCrypt volume:
sudo apt install -y veracrypt
sudo veracrypt --mount /dev/sdY1 /mnt/veracrypt
# Enter VeraCrypt passphrase

cp /mnt/veracrypt/age-key.txt /tmp/
chmod 600 /tmp/age-key.txt

sudo umount /mnt/veracrypt
```

### If from paper (worst case)
Type it out carefully into `/tmp/age-key.txt`. The key is one long line. Double-check the first and last characters. `chmod 600`.

## Step 4: Run bootstrap

```bash
cd /mnt/usb/raccoonnest-bootstrap
sudo ./bootstrap.sh
```

Prompts:
1. **Which box?** → answer `main` or `ai-1` or whichever
2. **Path to age private key?** → `/tmp/age-key.txt`

The script:
- Decrypts `raccoonnest-config.json.age` → `/tmp/raccoonnest-config.json`
- Decrypts `secrets.env.age` → `/tmp/secrets.env`
- Dispatches to `bootstrap-main.sh` or `bootstrap-ai.sh`

Sub-script actions (roughly — see the actual scripts for exact order):
- Set hostname
- apt upgrade + install base packages
- Configure SSH (key auth, no passwords)
- UFW + fail2ban
- Install Tailscale with provided auth key (from secrets.env) — box rejoins the tailnet
- Install Docker
- LUKS-format and mount data drive (uses passphrase from secrets.env)
- Install Coolify (main only) or NVIDIA drivers + Ollama (ai)
- Configure restic with B2 credentials (from secrets.env)
- **Restore from B2**: `restic restore latest --target /` — pulls all `/mnt/data/*` contents
- Configure cron
- Apply motd from repo snapshot

Duration: 30-90 min for main depending on data size. AI box faster (smaller data set).

## Step 5: Manual post-bootstrap steps

Bootstrap prints these. Do them in order:

### a) Verify Tailscale
```bash
tailscale status
# Should show this box online
```

If not: `sudo tailscale up --ssh --auth-key=$TAILSCALE_AUTH_KEY` (re-use key from secrets.env).

### b) Update router DHCP reservations if MAC changed

New hardware = new MAC address. If the router had a DHCP reservation tied to the old MAC, reservations break.
- Log into router
- Update `raccoonnest-main` (or `raccoonnest-ai-1`) reservation to new MAC
- Verify box gets expected IP (e.g., `192.168.1.50`)

### c) Re-pair smart plugs (if P3)
Smart plugs were paired to your Wi-Fi, which they still are. But verify local API still reachable:
```bash
curl http://192.168.1.60/status
```

### d) Update Cloudflare tunnel (if hardware replaced, the cloudflared token regenerates)
If new hardware, old `cloudflared` credentials may not work. Generate a new tunnel on new hardware, OR reuse the tunnel UUID from config:
- Cloudflare Zero Trust → Networks → Tunnels → `raccoonnest-main` → Configure
- If tunnel shows "disconnected": click Install connector → rerun the install command on the new box

### e) Verify public subdomains resolve correctly
```bash
curl -I https://coolify.<primary-domain>
# Should return Cloudflare Access login page (not 502)
```

If 502: Coolify not yet running. Give it a few min.

### f) Coolify: log in and redeploy services
- Access `coolify.<primary-domain>`
- Coolify DB was restored, so apps should all appear as defined
- Click each app → Redeploy (Coolify may need to re-pull images)

### g) Verify backups work from new box
```bash
sudo /root/scripts/backup.sh
# Watch for errors. If it completes: you're fully back.
```

### h) Test backup restore from new box
```bash
# Do a quick test-restore to verify the new box can read B2:
sudo /root/scripts/test-restore.sh
```

### i) Clean up
```bash
shred -uvz /tmp/age-key.txt /tmp/raccoonnest-config.json /tmp/secrets.env
```

Don't leave decrypted keys on the recovery box.

## Step 6: Immediate security response

After a loss-of-box scenario:
- [ ] Rotate LUKS passphrases (old disk might be recoverable to attackers)
- [ ] Rotate Tailscale auth key
- [ ] Rotate Coolify admin password
- [ ] Rotate Vaultwarden admin token
- [ ] Rotate B2 application key
- [ ] Rotate OpenAI, Resend API keys
- [ ] Review Cloudflare Access logs for anything suspicious

These are documented in [`plan/60-runbooks/secret-rotation.md`](./secret-rotation.md) when you write it.

## Step 7: CHANGELOG + postmortem

```bash
cd ~/runbook
git pull
vim plan/80-postmortems/YYYY-MM-DD-recovery-of-<box>.md
```

Record:
- What failed
- When recovery started / completed
- Any issues during recovery (these become fixes to bootstrap scripts)
- Verification results
- Secrets rotated

Commit and push.

## Verification checklist

- [ ] Box boots to fresh Ubuntu
- [ ] Tailscale joined, SSH from phone works
- [ ] All `/mnt/data/*` restored from B2
- [ ] Coolify UI accessible
- [ ] All P1 services come up and respond
- [ ] Public subdomains return 200 (or auth prompt)
- [ ] Backup runs successfully
- [ ] Secrets rotated
- [ ] Postmortem written

## Troubleshooting

**age decrypt fails ("incorrect passphrase or corrupt file"):** wrong key. Double-check paper/Vaultwarden. The key must be the exact private key that was used to encrypt — no variations.

**B2 restore fails ("wrong password"):** `RESTIC_PASSWORD` in secrets.env doesn't match the repo's passphrase. Check against your Vaultwarden record.

**Tailscale auth key rejected:** auth key expired (they can be time-limited). Generate a new one in Tailscale admin, manually run `sudo tailscale up --ssh --auth-key=<new-key>`.

**Public DNS resolves but Cloudflare Tunnel 502s:** new cloudflared instance needed. Regenerate tunnel token in Zero Trust UI.

**Some services won't start:** restored image tags may point to deleted images. In Coolify: service → Settings → Image → re-pull `latest`.

## Related

- [`recovery-usb-build.md`](./recovery-usb-build.md)
- [`replace-raccoonnest-main.md`](./replace-raccoonnest-main.md) — full main loss scenario
- [`replace-raccoonnest-ai.md`](./replace-raccoonnest-ai.md) — full ai loss scenario
- [`restore-from-backup.md`](./restore-from-backup.md) — lower-level restic detail
