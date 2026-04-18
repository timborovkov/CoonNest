# Runbook: SSH Key Management

**Last updated:** 2026-04-18

Keep SSH access tidy across multiple devices. The reward for discipline here: when a device is lost or sold, you rotate cleanly without breaking everything else.

## The inventory

Master list lives in [`../50-credentials.md`](../50-credentials.md) under "SSH keys." Brief overview:

| Device | Key file | Type | Authorized on |
|---|---|---|---|
| Laptop (primary) | `~/.ssh/id_ed25519` | ed25519 | raccoonnest-main, raccoonnest-ai-1, Forgejo, all client VPSs |
| iPad / secondary device | `~/.ssh/id_ed25519` | ed25519 | raccoonnest-main, raccoonnest-ai-1, Forgejo |
| Phone | (Tailscale SSH — no user key) | — | (via Tailscale identity) |
| `root@raccoonnest-main` | `/root/.ssh/id_ed25519` | ed25519 | raccoonnest-ai-1 (for nightly rsync from main) |
| Coolify-managed | Coolify-internal | ed25519 | raccoonnest-ai-1 (for Coolify-orchestrated deploys) |

## Generating a new key

On the device that will hold it:

```bash
ssh-keygen -t ed25519 -C "tim@<device-shortname>-$(date +%Y%m)"
# Press Enter for default location (~/.ssh/id_ed25519)
# Set a passphrase — protects the key if device is stolen
# Save passphrase in Vaultwarden as "ssh-key-<device>-passphrase"
```

ed25519 is preferred over RSA — shorter, faster, modern.

## Authorizing the new key on a box

```bash
# Display the public key:
cat ~/.ssh/id_ed25519.pub
```

Copy the line. On the target box:
```bash
echo "ssh-ed25519 AAAA... tim@laptop-2026-04" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

Or shortcut:
```bash
ssh-copy-id tim@raccoonnest-main
# Prompts for password (only works if you still have password auth — typically you don't)
```

`ssh-copy-id` doesn't work after we've disabled password auth, so the manual append is the standard flow.

## Add to inventory

Update [`../50-credentials.md`](../50-credentials.md):
- New row under "SSH keys" with device + creation date
- Update `authorized on` columns of relevant boxes

Commit + push.

## Replacing a device (laptop replacement)

Do this BEFORE wiping the old laptop:

1. **Generate new key on new laptop**
2. **Authorize new key on every box** old laptop reached:
   ```bash
   # From old laptop, while it still works:
   for host in raccoonnest-main raccoonnest-ai-1; do
       cat ~/new-laptop-key.pub | ssh tim@$host "cat >> ~/.ssh/authorized_keys"
   done
   ```
3. **Test from new laptop:** `ssh tim@raccoonnest-main` works
4. **Remove old laptop's key everywhere:**
   ```bash
   # On each box:
   ssh tim@raccoonnest-main
   vim ~/.ssh/authorized_keys
   # Delete the line ending in "old-laptop-comment"
   ```
5. **Update Forgejo:** Settings → SSH/GPG Keys → Delete old key
6. **Update GitHub:** Settings → SSH and GPG keys → Delete old → Add new
7. **Update [`../50-credentials.md`](../50-credentials.md):** remove old laptop row, add new
8. **Wipe old laptop**

If the old laptop was lost/stolen (you can't use it to copy keys):
- Use [`box-down.md`](./box-down.md) physical-access fallback — log in via console with password
- Or use the Recovery USB if you must — nuclear option

## Losing a device (theft, irrecoverable)

Treat as compromised. Immediate action:

1. **From any other authorized device**, remove the lost device's key from EVERY `authorized_keys` (every box, Forgejo, GitHub)
2. **Generate new key** on a device you still have
3. **Re-authorize** that new key everywhere needed
4. If the lost device had any active SSH agent forwarding to other systems: rotate any session tokens or API keys those systems issued
5. **Postmortem** with action items — even if the device was passphrase-protected, assume the worst

If you used Tailscale SSH:
- Log into Tailscale admin
- Devices → find lost device → Disable / Remove
- Tailscale identity for that device is invalidated; SSH access via Tailscale fails immediately

## Rotating keys (every 2 years or on suspected compromise)

Same procedure as device replacement, but on the same device:

1. Generate new key with timestamp comment
2. Add new public key to every `authorized_keys`
3. Test new key works from a separate session
4. Delete old key, replace `~/.ssh/id_ed25519` with new
5. Remove old key from every `authorized_keys`
6. Update inventory in [`../50-credentials.md`](../50-credentials.md)
7. CHANGELOG entry

## SSH agent / key forwarding

For convenience without putting keys on every system:

```bash
# In ~/.ssh/config on laptop:
Host raccoonnest-main
    HostName raccoonnest-main
    User tim
    ForwardAgent yes
```

⚠️ **Don't** ForwardAgent to untrusted boxes — root on that box can use your laptop's keys.

For RaccoonNest itself (boxes you control), it's safe.

## SSH config aliases

Save typing:

```
# ~/.ssh/config

Host main
    HostName raccoonnest-main
    User tim

Host ai
    HostName raccoonnest-ai-1
    User tim

Host git
    HostName git.<primary-domain>
    User git
    Port 2222
```

Then `ssh main` instead of `ssh tim@raccoonnest-main`.

## Tailscale SSH

Per box, `tailscale up --ssh` enables Tailscale SSH. This bypasses normal `authorized_keys` — Tailscale itself authenticates the connection based on the device's tailnet identity.

When you access via Tailscale SSH:
- No SSH key from your device is used
- Your tailnet identity (from your Tailscale login) authenticates
- ACLs in Tailscale admin can restrict who can SSH to what

For phones: you don't have a usable SSH client + key on the phone. Tailscale SSH from Termius (or similar) works without managing phone-side keys. Practical solution.

You can have BOTH `authorized_keys` AND Tailscale SSH active simultaneously — they're independent layers. Belt-and-braces.

## Public key registry

In [`../50-credentials.md`](../50-credentials.md), under "SSH keys," for each key row, optionally include the public key value (it's safe to publish — only the private key is sensitive). Helpful for: comparing what's actually in `authorized_keys` against what should be.

```
| laptop-2026-04 | ssh-ed25519 AAAAC3Nz...comment | 2026-04-18 | active | main, ai-1, Forgejo, GitHub |
```

## Verification

- [ ] Every key in `~/.ssh/authorized_keys` on every box matches an entry in the inventory
- [ ] Inventory has no entries for retired devices
- [ ] Test SSH from each authorized device works
- [ ] Test SSH from a NON-authorized device fails (sanity check)
- [ ] Tailscale SSH access works from phone

## Related

- [`../50-credentials.md`](../50-credentials.md)
- [`replace-raccoonnest-main.md`](./replace-raccoonnest-main.md)
- Tailscale SSH docs: [tailscale.com/kb/1193/tailscale-ssh](https://tailscale.com/kb/1193/tailscale-ssh)
