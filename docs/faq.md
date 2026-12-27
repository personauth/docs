# FAQ

## Do I need a password?

No. personauth never stores passwords. You receive an 8-digit code by e-mail,
type it once, and the site, CLI or agent gets its own token.

## Why 8 digits instead of 6?

Six digits (`10^6`) is guessable at scale when an attacker distributes attempts
across many addresses. Eight digits give `10^8` combinations, while the per-code
burn (5 wrong tries) and the per-IP failure window (20 per 15 min) keep the
practical attempt budget tiny.

## My code did not arrive

1. Wait a few seconds — delivery is SMTP, not instant.
2. Request again: up to **3** codes per address per hour are allowed.
3. Check the spam folder; the message comes from personauth.com.
4. If the hour limit is reached, wait for the window to pass — the limit is not
   resettable by retrying.

## The code was rejected

A code lives **15 minutes**, is consumed on first use, and burns after **5**
wrong attempts. Request a new one. Repeated failures from one IP are blocked for
15 minutes, so stop retrying from a shared network.

## Is there a refresh token?

No. A web access token lives at most one hour; after that, start the login again. If the
personauth.com session cookie is still valid, the user is redirected back without
another code. Device tokens live up to 30 days and are revoked explicitly on logout.

## How do I add a new website or CLI?

Ask the personauth operator to register the client and give you:

- `client_id`
- the allowed `redirect_uri` (web) or the device-grant flag (CLI)
- a `client_secret` only if the client is confidential

Public clients (browsers, CLIs, agents) must not receive a secret.

## How do I log out a device?

Call `/oauth/revoke` with the device token. If you no longer have the token, sign in at
[personauth.com](https://personauth.com/) and press **Odetnij** next to the application
in the list of applications and agents. Device tokens can live 30 days, so do not wait for them to expire.

## Can another service read my data?

Not your data in personauth. Every service gets its own token, and
`/oauth/userinfo` returns only the subject, the e-mail address and facts about the
token itself: `iss`, `aud`, `tenant`, `client_id`, `scope` and `exp`. A service must
refuse a token whose `aud` names another client; personauth cannot do that for it.
See [userinfo](oidc.md#userinfo).

## Is there an ID token?

No. The access token is opaque and `/oauth/token` returns no `id_token`. Read the
identity from `/oauth/userinfo`.

## Which endpoints should I hardcode?

None. Read `https://personauth.com/.well-known/openid-configuration` and use the
published endpoint URLs, so a change of host or path does not break your client.

## Is the documentation site itself part of the identity provider?

No. `docs.personauth.com` is generated from
[personauth/docs](https://github.com/personauth/docs) with MkDocs Material and is
served by the same Plesk server as `personauth.com`. It holds no credentials and
no runtime data.
