# personauth docs

**personauth** is the identity provider of the Heyasa ecosystem: people sign in once
with a one-time e-mail code (no passwords), and every site, CLI and agent trusts the
same identity instead of shipping its own login.

E-mail delivery, accounts, codes and tokens stay at `personauth.com`.
Your application keeps only its own session.

## Two ways to sign in

<div class="grid cards" markdown>

-   **Websites — OIDC with PKCE**

    Authorization code flow with `S256`, then `/oauth/userinfo`.
    Use it for lockerless.com, oqllm, tellmesh and any other web app.

    [:octicons-arrow-right-24: OIDC provider](oidc.md)

-   **CLIs and agents — device grant**

    RFC 8628: the terminal shows a short code, the human approves it at
    `https://personauth.com/device`.

    [:octicons-arrow-right-24: Device login](device-grant.md)
    [:octicons-arrow-right-24: Access for agents](agents.md)

</div>

## How the pieces fit

```mermaid
flowchart LR
    person["person"] -- "one-time e-mail code" --> PA["personauth.com"]
    PA -- "OIDC + PKCE" --> web["website session"]
    PA -- "device grant<br/>XXXX-XXXX approved once" --> cli["CLI / agent"]
    web -. "trusts sub + email" .-> app["application"]
    cli -. "bearer token (30 days)" .-> app
    PA -. "no passwords stored anywhere" .-> person
```

## Endpoints at a glance

| Purpose | URL |
| --- | --- |
| Issuer | `https://personauth.com` |
| Discovery (OIDC) | `https://personauth.com/.well-known/openid-configuration` |
| Discovery (RFC 8414) | `https://personauth.com/.well-known/oauth-authorization-server` |
| Authorization | `https://personauth.com/oauth/authorize` |
| Token | `https://personauth.com/oauth/token` |
| Userinfo | `https://personauth.com/oauth/userinfo` |
| Device authorization | `https://personauth.com/oauth/device` |
| Revocation | `https://personauth.com/oauth/revoke` |
| Device approval (human) | `https://personauth.com/device` |
| First-party portals catalog | `https://personauth.com/.well-known/personauth-portals` |
| Shared ecosystem navigation menu | `https://personauth.com/api/v1/portal/menu` |
| UriBus autonomy catalog | `https://personauth.com/api/v1/uribus/catalog` |
| Trusted-device enrollment ticket | `https://personauth.com/api/v1/trusted-devices/ticket` |
| OpenAPI reference (HTML) | `https://api.personauth.com/` |
| OpenAPI 3.1 machine description | `https://api.personauth.com/openapi.json` |

## Quickstart for a web application

1. Ask the personauth operator for a `client_id`, a `redirect_uri` and, for
   confidential clients, a client secret.
2. Send the user to `/oauth/authorize` with `response_type=code`,
   `code_challenge` and `code_challenge_method=S256`.
3. Exchange the code at `/oauth/token` with the matching `code_verifier`.
4. Read `sub`, `email` and `email_verified` from `/oauth/userinfo`.

The PHP library does steps 2–4 in two calls:

```php
$client = new Personauth\Client('https://personauth.com', 'lockerless-com',
    'https://lockerless.com/auth/callback', getenv('PERSONAUTH_CLIENT_SECRET'));

$start = $client->begin('openid email');            // redirect the user to $start['url']
$who   = $client->finish($_GET, $start['state'], $start['verifier']);
// $who = ['sub' => ..., 'email' => ..., 'email_verified' => true]
```

See [PHP client](clients/php.md) and [Python client](clients/python.md) for the official libraries, or [JavaScript](clients/javascript.md) for a protocol-level browser implementation.

## What personauth is not

- It is not a password store — there are no passwords to leak.
- It does not keep your application's session, data or secrets.
- It does not grant your services access to each other; each service keeps its own
  scoped tokens.

## Who uses it

| Consumer | How |
| --- | --- |
| [lockerless.com](https://lockerless.com) | console session as the `lockerless-com` client, plus its own device flow for the CLI |
| oqllm, tellmesh | web login through the same OIDC provider |

The same provider serves every consumer — shared client libraries ([personauth/php](https://github.com/personauth/php) and [personauth/python](https://github.com/personauth/python)),
no copies.
