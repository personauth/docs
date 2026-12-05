# Deploy docs.personauth.com (Plesk vhost)

Target: the Plesk server that already serves `personauth.com`
(`docs.personauth.com` → `217.160.250.222`). The documentation is a static site;
Plesk only has to serve files and hold a certificate.

## 1. Create the subdomain

Plesk → **Websites & Domains** → `personauth.com` → **Add Subdomain**:

| Field | Value |
| --- | --- |
| Subdomain | `docs` |
| Document root | `/var/www/vhosts/personauth.com/docs.personauth.com` (the vhost root, no `httpdocs` subdirectory) |
| PHP support | **none** (static site) |

The DNS record `docs.personauth.com → 217.160.250.222` already exists; do not
create a second one.

## 2. Serve clean URLs and cache assets

Plesk → `docs.personauth.com` → **Apache & nginx Settings** → *Additional nginx
directives*, then paste the contents of
[nginx-personauth-docs.conf](nginx-personauth-docs.conf) and apply, or write the
same file to `/var/www/vhosts/system/docs.personauth.com/conf/vhost_nginx.conf`
and run `plesk repair web docs.personauth.com -y` so the generated vhost includes
it.

nginx answers `/oidc` with a 301 to `/oidc/`, which is the directory MkDocs
generates, so no `try_files` rewrite is needed. The directives add the
`Cache-Control` headers for hashed assets.

**Known limitation.** The vhost proxies to Apache, which serves the files and
generates the 404 body. nginx `error_page` does not reach it, so a missing path
shows Plesk's `error_docs/not_found.html` instead of the generated `404.html`.
Replacing it requires swapping the subscription's error document (which is shared
with `personauth.com`) — intentionally not done.

## 3. Certificate

Plesk → `docs.personauth.com` → **SSL/TLS Certificates** →

1. **Install a free Let's Encrypt certificate** (the domain already resolves to
   this server, so the HTTP-01 challenge succeeds).
2. Enable **Redirect from HTTP to HTTPS**.
3. Optional: enable HSTS once the certificate renews automatically.

Verify:

```bash
curl -sI https://docs.personauth.com/ | head -3      # 200, not the Plesk default page
curl -s  https://docs.personauth.com/oidc | head -3  # clean URL works
```

## 4. Upload the built site

Preferred: a short-lived SSH certificate, no root and no shared key — see
[ssh-ca.md](ssh-ca.md) for the server side.

```bash
make build
./deploy/deploy-docs.sh --ticket ticket-NNN --apply
```

The script issues a certificate bound to that ticket, streams the archive to
`personauth-ops deploy-docs` and prints the receipt (payload digest, file count).
Without `--apply` it only prints the plan.

Legacy rsync mode (hosts without a CA, needs an absolute remote path):

```bash
DEPLOY_USER=<plesk-user> \
DEPLOY_PATH=/var/www/vhosts/personauth.com/docs.personauth.com \
./deploy/deploy-docs.sh --mode rsync --apply
```

## 5. Link from the portal

The menu entry on `personauth.com` is part of the `personauth-com` repository
(`app/lib/Portal.php`, href `https://docs.personauth.com`). It is deployed with the
portal, not with this repository.

## Rollback

The previous upload stays in place until the next `--apply`. To roll back, check
out the previous commit of `personauth/docs`, run `make build` and upload again.
There is no runtime state on the server to restore.
