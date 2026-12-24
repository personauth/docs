# OIDC provider

personauth is an OAuth 2.0 provider for the authorization code flow with PKCE,
with OIDC discovery and `/oauth/userinfo`. It publishes RFC 8414 / OIDC discovery
metadata and issues opaque bearer access tokens.

!!! warning "There is no ID token"
    `/oauth/token` never returns an `id_token`, and the access token is not a JWT.
    The identity comes only from `/oauth/userinfo`. A library that requires an ID
    token does not work here without that option turned off. A `nonce` sent to
    `/oauth/authorize` is not returned; `state` and PKCE bind the response instead.

## Discovery

Both documents are identical:

- `https://personauth.com/.well-known/openid-configuration`
- `https://personauth.com/.well-known/oauth-authorization-server`

```json
{
  "issuer": "https://personauth.com",
  "authorization_endpoint": "https://personauth.com/oauth/authorize",
  "token_endpoint": "https://personauth.com/oauth/token",
  "userinfo_endpoint": "https://personauth.com/oauth/userinfo",
  "device_authorization_endpoint": "https://personauth.com/oauth/device",
  "revocation_endpoint": "https://personauth.com/oauth/revoke",
  "response_types_supported": ["code"],
  "grant_types_supported": [
    "authorization_code",
    "urn:ietf:params:oauth:grant-type:device_code"
  ],
  "code_challenge_methods_supported": ["S256"],
  "token_endpoint_auth_methods_supported": ["none", "client_secret_post", "client_secret_basic"],
  "scopes_supported": ["openid", "email", "profile"],
  "claims_supported": ["iss", "sub", "aud", "tenant", "email", "email_verified", "exp"],
  "subject_types_supported": ["public"]
}
```

## Endpoints

| Endpoint | Path |
| --- | --- |
| Authorization | `/oauth/authorize` |
| Token | `/oauth/token` |
| Userinfo | `/oauth/userinfo` |
| Device authorization | `/oauth/device` |
| Revocation | `/oauth/revoke` |

## Authorization request

```mermaid
sequenceDiagram
    autonumber
    participant B as Browser
    participant App as Application
    participant PA as personauth.com
    B->>App: open /login
    App->>App: verifier = random 48 bytes · challenge = base64url(sha256(verifier))
    App-->>B: 302 to /oauth/authorize?code_challenge=…&code_challenge_method=S256&state=…
    B->>PA: authorize (client_id, redirect_uri, scope, state, challenge)
    PA->>PA: one-time e-mail code → the person signs in
    PA-->>B: 302 back to redirect_uri?code=…&state=…&iss=https://personauth.com
    B->>App: callback
    App->>PA: POST /oauth/token (code, code_verifier, redirect_uri, client_id)
    PA-->>App: access_token (120 s code, 3600 s token)
    App->>PA: GET /oauth/userinfo (Bearer)
    PA-->>App: sub, email, email_verified
    App-->>B: application session (personauth stays the only identity source)
```

```http
GET /oauth/authorize
  ?response_type=code
  &client_id=lockerless-com
  &redirect_uri=https%3A%2F%2Flockerless.com%2Fauth%2Fcallback
  &scope=openid%20email
  &state=<opaque>
  &code_challenge=<base64url(sha256(verifier))>
  &code_challenge_method=S256
```

`response_type=code` and `code_challenge_method=S256` are the only supported
values. Only `openid`, `email` and `profile` are accepted scopes.

The user authenticates at personauth with a one-time e-mail code and is then
redirected back to the registered `redirect_uri` with `code` and `state`.

## Token request

=== "Confidential client"

    ```http
    POST /oauth/token
    Content-Type: application/x-www-form-urlencoded

    grant_type=authorization_code
    &code=<authorization code>
    &redirect_uri=https%3A%2F%2Flockerless.com%2Fauth%2Fcallback
    &client_id=lockerless-com
    &code_verifier=<verifier>
    ```

    The client secret may be sent as `client_secret` in the body
    (`client_secret_post`) or with HTTP Basic (`client_secret_basic`), matching the
    published `token_endpoint_auth_methods_supported`.

=== "Public client"

    Send `client_id` without a secret (`token_endpoint_auth_method=none`).
    Public clients are expected for device grants and browser-side apps that
    cannot keep a secret.

Response:

```json
{
  "access_token": "<opaque bearer token>",
  "token_type": "Bearer",
  "expires_in": 3600,
  "scope": "openid email",
  "sub": "user identifier",
  "email": "person@example.com"
}
```

## Userinfo

```http
GET /oauth/userinfo
Authorization: Bearer <access_token>
```

```json
{
  "iss": "https://personauth.com",
  "sub": "user identifier",
  "aud": "lockerless-com",
  "tenant": "heyasa",
  "email": "person@example.com",
  "email_verified": true,
  "client_id": "lockerless-com",
  "scope": "openid email",
  "exp": 1790000000
}
```

`tenant` is `null` when the client has no tenant. `exp` is a Unix timestamp, so
the token's remaining life is visible without another round trip.

!!! danger "Check `aud` in your application"
    `/oauth/userinfo` answers for every valid token, also one issued to another
    client. If you accept a token that someone sends you, compare `aud` with your
    own `client_id` and refuse it when they differ. Otherwise a token from any
    other application signs its owner in to yours. Check `iss` and `exp` as well.

## Lifetimes

| Artifact | Lifetime |
| --- | --- |
| Authorization code | **120 s**, single use |
| Web access token (`authorization_code`) | **3600 s** |
| Device access token (`device_code`) | **2 592 000 s** (30 days) |
| Portal session cookie | **2 592 000 s** (30 days) |

## Errors

Errors follow the OAuth 2.0 error format at `/oauth/token` and the OIDC
`error` / `error_description` parameters on the redirect URI:

```json
{"error": "invalid_grant", "error_description": "Code expired or already used."}
```

`iss` is checked on the redirect response, so a response from a different issuer
must be rejected. See [security and limits](security.md) for the full list of
constraints.
