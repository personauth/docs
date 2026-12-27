# Security and limits

personauth removes the most common account risk — there is no password to reuse,
phish or crack. Everything else is bounded by explicit limits.

## One-time e-mail codes

| Property | Value |
| --- | --- |
| Code length | **8 digits** (100 000 000 combinations per code) |
| Lifetime | **900 s** (15 min) |
| Codes per e-mail address per hour | **3** |
| Codes per client IP per hour | **5** |
| Wrong attempts per code before it burns | **5** |
| Failed attempts per IP in a 900 s window | **20** |
| Comparison | constant-time (`hash_equals`) |
| Storage | SHA-256 of `email:code` — the store itself is a secret and must never be exposed |

Only the newest unused, unexpired code for an address is accepted. A correct
code is consumed exactly once.

## Device grant

| Property | Value |
| --- | --- |
| Device code lifetime | **600 s** |
| Poll interval | **5 s** |
| Device flows per IP per hour | **10** |
| User-code alphabet | `BCDFGHJKLMNPQRSTVWXZ23456789` (no `0/O`, `1/I`, no vowels) |
| Client authentication | `none` (public client) |

## Tokens and codes

```mermaid
stateDiagram-v2
    [*] --> code_issued: authorization request approved (120 s)
    code_issued --> token_issued: POST /oauth/token with code_verifier
    code_issued --> expired: 120 s pass
    token_issued --> userinfo: GET /oauth/userinfo
    token_issued --> revoked: POST /oauth/revoke
    token_issued --> expired: up to 3600 s (web) / 2592000 s (device)
    revoked --> [*]
    expired --> [*]
```

| Artifact | Lifetime | Replay protection |
| --- | --- | --- |
| Authorization code | 120 s | single use (`used` flag) |
| Web access token | at most 3 600 s from the approval | revocable, `aud` names the client |
| Service token | 900 s by default, at most 3 600 s | revocable, `sub` starts with `service:` |
| Device access token | 2 592 000 s (30 days), or less for a client with a lower limit | revocable, `aud` names the client |
| Portal session cookie | 2 592 000 s (30 days) | server-side session record |

Access tokens are opaque and stored only as a SHA-256 hash. `/oauth/userinfo`
rejects a token that is revoked or expired. It does **not** know which application
is asking, so it answers for a token issued to another client too. The
application has to compare `aud` with its own `client_id`.

## Revocation

```http
POST /oauth/revoke
Content-Type: application/x-www-form-urlencoded

token=<access token>&client_id=lockerless-cli
```

Revocation marks the token unusable immediately. To cut off a lost CLI or agent without
its token, sign in at [personauth.com](https://personauth.com/) and press **Odetnij** next to it
in the list of applications and agents. This ends all its tokens for your account.

## Transport and exposure

- Serve everything over HTTPS. personauth.com terminates TLS for
  `personauth.com` and `docs.personauth.com`.
- `robots.txt` disallows `/oauth/` and `/device`, so crawlers stay out of the
  protocol and approval pages.
- The client secret exists only in a confidential client's environment; public
  clients and device grants never use one.

## What you must do on your side

| Requirement | Reason |
| --- | --- |
| Compare `state` before exchanging the code | blocks login CSRF |
| Send the exact registered `redirect_uri` | prevents an open redirect |
| Keep the `code_verifier` server-side or in `sessionStorage` | PKCE is the only proof of possession for public clients |
| Refuse a token whose `aud` is not your `client_id` | another application's token must not sign anyone in to yours |
| Never print or log `device_code`, `code_verifier` or an access token | whoever reads the log can finish the login or use the token |
| Store access tokens with owner-only permissions or in the keychain | a bearer token is as sensitive as a password |
| Call `/oauth/revoke` on logout | tokens live up to 30 days |
| Reject a response whose `iss` is not `https://personauth.com` | prevents issuer mix-up |

## Reporting a problem

Send security reports to the personauth operator (see the organisation profile at
[github.com/personauth](https://github.com/personauth)) rather than opening a
public issue with exploit details.
