# personauth/docs

Source of **[docs.personauth.com](https://docs.personauth.com)** — the
documentation of the personauth identity provider: OIDC with PKCE, the RFC 8628
device grant, one-time e-mail codes, client guides and limits.

The site is built with **MkDocs Material** and served by the Plesk server that
also runs `personauth.com` (subdomain `docs.personauth.com`, static document
root). Nothing here is executed at runtime: the output is plain HTML, CSS and JS.

## Build

```bash
make install     # create .venv and install the pinned generator
make serve       # http://127.0.0.1:8000 with live reload
make build       # strict build into site/
```

`make build` uses `--strict`, so a broken internal link, a missing nav page or an
unknown reference fails the build instead of shipping a dead page.

The pinned generator version lives in `requirements.txt`; upgrade it there and
rebuild, never through an implicit local install.

## Structure

```
mkdocs.yml                    site, theme, navigation
requirements.txt              pinned mkdocs-material
docs/
├── index.md                  overview and quickstart
├── oidc.md                   discovery, endpoints, tokens, lifetimes
├── device-grant.md           RFC 8628 device login
├── clients/{php,javascript,python}.md
├── security.md               limits, revocation, operator duties
└── faq.md
deploy/                       Plesk vhost, certificate and upload steps
```

## Deploy

The published site is the `site/` directory produced by `make build`. Deployment
to the Plesk vhost is documented step by step in [deploy/README.md](deploy/README.md)
and automated by [deploy/deploy-docs.sh](deploy/deploy-docs.sh) (dry run by
default, `--apply` to upload).

## Content rules

- Describe the behaviour the code actually implements. Every limit on these pages
  is taken from `personauth/php` (`Provider`, `Otp`, `DeviceGrant`) and
  `personauth-com` (`Portal`), not invented.
- Prefer a table for limits and lifetimes; they are the first thing integrators
  look for.
- Keep client guides runnable: no pseudo-code that cannot be pasted.

## License

Documentation content is published under Apache-2.0, matching the personauth
libraries.
