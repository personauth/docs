# PersonAuth Identity Provider — CQRS User Manual

- **Standard**: `wellmanifest/usermanual` (`urn:wellmanifest:spec:usermanual:v1`)
- **Service ID**: `personauth:idp`
- **Production Base URL**: `https://personauth.com`
- **Machine-Readable Specification**: [usermanual.yaml](./usermanual.yaml)

---

## 1. Environment Variables (`ENV VARIABLES`)

| Variable | Type | Required | Default | Security | Effect |
| --- | --- | --- | --- | --- | --- |
| `PERSONAUTH_CONFIG` | `path` | `false` | `/private/personauth.config.php` | `internal` | Overrides private runtime configuration file path for OIDC clients, issuer, and signing keys. |
| `SSO_URIBUS_URL` | `uri` | `false` | `""` | `internal` | Optional Uribus catalog URL consulted by SSO audit diagnostics. |
| `LOCKERLESS_SOURCES` | `path` | `false` | `$HOME/github` | `internal` | Root checkout path used by vendor packaging tooling. |
| `GITHUB_TOKEN` | `string` | `false` | `null` | `secret` | Optional GitHub credential used when refreshing vendored dependencies. |

---

## 2. Read Operations — CQRS Queries (`QUERIES`)

### Public Discovery & Catalog Queries

| Query ID | Method | Endpoint | UI Trigger | Description |
| --- | --- | --- | --- | --- |
| `personauth.oidc.discovery` | `GET` | `/.well-known/openid-configuration` | Client OIDC bootstrap | Returns OIDC provider metadata (`issuer`, `authorization_endpoint`, `token_endpoint`). |
| `personauth.oauth.metadata` | `GET` | `/.well-known/oauth-authorization-server` | RFC 8414 discovery | Returns OAuth 2.0 metadata including device-grant and revocation endpoints. |
| `personauth.portals.catalog` | `GET` | `/.well-known/personauth-portals` | Ecosystem portal switcher | Lists connected PersonAuth and ecosystem portals with TLS URLs. |
| `personauth.portals.menu` | `GET` | `/api/v1/portal/menu` | Global top-bar header | Returns shared portal navigation items rendered across connected UIs. |
| `personauth.uribus.catalog` | `GET` | `/api/v1/uribus/catalog` | Service catalog diagnostics | Exposes service reference metadata for ecosystem resolution. |

### Bearer-Authenticated Identity Query

- `GET /oauth/userinfo` — Requires a valid `Authorization: Bearer <access_token>` header; returns claims for the authenticated principal (`HTTP 401` JSON error when unauthenticated).

---

## 3. State-Changing Operations — CQRS Commands (`COMMANDS`)

| Command ID | Method | Endpoint | Idempotency | UI Trigger | Side Effects |
| --- | --- | --- | --- | --- | --- |
| `personauth.oauth.authorize` | `POST` | `/oauth/authorize` | Single-use PKCE auth code per submission | Approve sign-in form | Mints short-lived code bound to `code_challenge` and optional SSO memory. |
| `personauth.oauth.token` | `POST` | `/oauth/token` | Single-use code consumption; safe `slow_down` retries | OAuth client callback / CLI poll | Consumes code or device grant; issues an opaque access token; there is no ID token. |
| `personauth.oauth.device` | `POST` | `/oauth/device` | Client rate-limited grant creation | CLI device login start | Allocates short-lived `device_code` and `user_code`. |
| `personauth.oauth.revoke` | `POST` | `/oauth/revoke` | RFC 7009 idempotent revocation | `Wyloguj` / client sign-out | Revokes token so future lookups fail closed. |
| `personauth.devices.ticket` | `POST` | `/api/v1/trusted-devices/ticket` | Rate-limited single-use ticket | Trusted device / QR handoff | Issues single-use enrollment ticket for the same authenticated user. |

---

## 4. Process URIs (`PROCESS_URI`)

- `proc://personauth/idp/discover-configuration/v1` — Verifies `/.well-known/openid-configuration`, `/.well-known/oauth-authorization-server`, and `/api/v1/portal/menu` before client integration.
- `proc://personauth/idp/device-grant/v1` — Orchestrates RFC 8628 `/oauth/device` request, browser `user_code` confirmation, and `/oauth/token` exchange.
- `proc://personauth/idp/revoke-token/v1` — Calls `/oauth/revoke` and confirms revoked token rejection.

---

## 5. Domain DSL (`CAPITALIZE TOKENS`)

- Grammar: `<ACTION_TOKEN> [<TARGET>] [<PARAM>=<VALUE> ...]`
- Canonical tokens: `DISCOVER_OIDC`, `LIST_PORTALS`, `START_DEVICE_LOGIN`, `EXCHANGE_TOKEN`, `REVOKE_TOKEN`, `ISSUE_DEVICE_TICKET`.

Example mappings:

- `DISCOVER_OIDC issuer=https://personauth.com` -> `GET /.well-known/openid-configuration`
- `LIST_PORTALS catalog=menu` -> `GET /api/v1/portal/menu`
- `START_DEVICE_LOGIN flow=rfc8628` -> `POST /oauth/device`
- `EXCHANGE_TOKEN grant_type=authorization_code` -> `POST /oauth/token`
- `REVOKE_TOKEN scope=session` -> `POST /oauth/revoke`
- `ISSUE_DEVICE_TICKET channel=qr` -> `POST /api/v1/trusted-devices/ticket`

---

## 6. Web Application Interaction Map (`UI_COMPONENTS`)

- **Ecosystem Top Bar & Portal Menu** (`portal-topbar`): Displays signed-in identity, `Wyloguj` sign-out trigger, and links populated from `/api/v1/portal/menu`.
- **Unified Email OTP & Federated Sign-In** (`otp-and-oidc-login`): Guides users through OTP or external OIDC login and preserves validated same-origin `return_to` redirects.
- **RFC 8628 Device & QR Approval** (`device-approval-screen`): Approves pending device codes or issues trusted-phone QR handoff tickets.
- **Operator Portals** (`operator-portals`): Separate client registration UI at `https://set.personauth.com` and admin console at `https://admin.personauth.com` (API catalog at `https://api.personauth.com`).

---

## 7. Digital Twin Contract (`DIGITAL_TWIN`)

- **Twin URN**: `urn:twin:operator:identity:personauth:v1`
- **Persona**: *Wiktor Auth — Autonomous PersonAuth Identity Operator*
- **Routines**: Daily read-only verification of OIDC/OAuth discovery metadata and `/api/v1/portal/menu` link integrity, plus release-time availability checks on `/oauth/device`.
