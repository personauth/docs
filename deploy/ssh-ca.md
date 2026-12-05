# SSH access to the Plesk server (certificates, no root)

`docs.personauth.com` lives on the Plesk host `prototypowanie.pl`. Nobody — human
or agent — should deploy with `root` and a long-lived key. The server instead
trusts a **local user CA**: every operation gets its own short-lived certificate,
bound to one ticket and one allowlisted action.

## What is installed on the server

| Path | Purpose |
| --- | --- |
| `/etc/ssh/personauth-user-ca.pub` | trusted user CA (`TrustedUserCAKeys`) |
| `/etc/ssh/personauth-krl` | key revocation list (`RevokedKeys`) |
| `/etc/ssh/sshd_config.d/60-personauth-ca.conf` | CA trust, KRL, `PermitRootLogin prohibit-password` |
| `Match User deploy` (end of `/etc/ssh/sshd_config`) | `publickey` only, no TTY, no forwarding, principals from `~/.ssh/authorized_principals` |
| `deploy` user | no password, cannot log in without a certificate |
| `/usr/local/bin/personauth-ops` | the only executable a certificate may run (`force-command`) |
| `/etc/sudoers.d/personauth-deploy` | `deploy` may run **only** `personauth-ops <allowlisted action>` |
| `/var/log/personauth-ops.log` | metadata-only record of every action (timestamp, action, ticket) |

Allowlisted actions: `deploy-docs`, `status`, `repair`, `reload`.

## Issue a certificate

The CA private key stays in `~/.config/lockerless/ssh-ca/ca_ed25519` (0600) and is
never copied to the server.

```bash
personauth-ssh-cert issue --ticket ticket-858 --action deploy-docs --ttl 10m
# CERT issued ticket=ticket-858 action=deploy-docs serial=… validBefore=…
```

The certificate carries `force-command sudo /usr/local/bin/personauth-ops deploy-docs ticket-858`,
so the session can neither open a shell nor run anything else:

```bash
C=~/.local/state/subactor/ssh-ca/current
ssh -i $C/id_ed25519 -o CertificateFile=$C/id_ed25519-cert.pub \
    -o IdentitiesOnly=yes deploy@prototypowanie.pl
```

## Deploy the site

```bash
make build
personauth-ssh-cert issue --ticket ticket-NNN --action deploy-docs --ttl 10m
tar -C site -czf - . | ssh -i $C/id_ed25519 -o CertificateFile=$C/id_ed25519-cert.pub \
    -o IdentitiesOnly=yes deploy@prototypowanie.pl
```

The wrapper validates the archive (no absolute or `..` members, `index.html`
required), caps the upload at 128 MiB, replaces the document root with
`rsync --delete`, normalizes ownership/modes back to the subscription user and
returns a receipt with the payload digest and file count:

```json
{"schema":"personauth.ops-receipt/v1","action":"deploy-docs","ticket":"ticket-863",
 "payloadSha256":"b8fd9541…","files":56,"docroot":"/var/www/vhosts/…"}
```

`deploy/deploy-docs.sh --ticket ticket-NNN` wraps those steps.

## Revoke

Certificates live minutes, but a leaked private key must die immediately:

```bash
personauth-ssh-cert revoke --dir ~/.local/state/subactor/ssh-ca/certs/t862
scp ~/.config/lockerless/ssh-ca/revoked_keys root@prototypowanie.pl:/etc/ssh/personauth-krl
ssh root@prototypowanie.pl 'sshd -t && systemctl reload ssh'
```

Verified behaviour: the revoked certificate is refused with
`Permission denied (publickey)`, a freshly issued one still works, and the
existing root key access is unaffected.

## Why not share credentials

| Approach | Verdict |
| --- | --- |
| Long-lived `root` key (previous state) | rejected: no expiry, no per-ticket audit, unlimited commands |
| Password or key handed to the agent | rejected: the consumer holds a reusable secret |
| **Certificate + `force-command` + sudo allowlist (this)** | **accepted**: 10-minute life, one ticket, one action, revocable, audited |
| Ops broker HTTP API (next step) | preferred end state: the consumer never gets SSH at all |

The broker variant is the planned successor: it wraps the same
`personauth-ops` allowlist behind a ticket-bound HTTP endpoint, so no key or
certificate leaves the vault.
