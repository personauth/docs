# docs.personauth.com

Static documentation for **Personauth** — the OIDC provider and RFC 8628 device grant for the Heyasa
ecosystem. Every fact here is taken from the provider implementation (`Provider`, `DeviceGrant`,
`Client`), not from prose.

```
index.html             what it is, endpoints, lifetimes, two ways in
assets/style.css       one stylesheet, no JavaScript, no build step
docs/oidc.html         endpoints, discovery metadata, authorization code + PKCE
docs/device.html       device grant: 600 s, interval 5 s, 10/IP/hour, error handling
docs/clients.html      PHP client, JavaScript PKCE, Python device grant, client config
```

## Publishing

```bash
DOCS_OWNER=personauth.com_q84skh7dtn8 \
DOCS_ROOT=/var/www/vhosts/personauth.com/docs.personauth.com \
DOCS_DOMAIN=docs.personauth.com ./scripts/publish.sh
```

This site is written by hand from the provider implementation (`Provider`, `DeviceGrant`, `Client`), so
there is no contract to sync — review `<code>Provider::ENDPOINTS</code>`/TTLs and the device constants when
the implementation changes.

> This vhost has a **non-standard DocumentRoot**: the domain directory itself, not `httpdocs`.

## Serving it

`docs.personauth.com` resolves to the Plesk host (`217.160.250.222`). Copy this site into the vhost's
document root and the domain serves it directly:

```bash
git clone https://github.com/personauth/docs.git /tmp/personauth-docs
rsync -a --delete /tmp/personauth-docs/ /var/www/vhosts/personauth.com/docs.personauth.com/httpdocs/
```

Cross-links: <https://docs.lockerless.com/> documents the consumer side (vault sessions, device login in
the CLI, leases).
