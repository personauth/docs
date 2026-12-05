# OIDC provider

| Endpoint | Path |
| --- | --- |
| Authorization | `/oauth/authorize` |
| Token | `/oauth/token` |
| Userinfo | `/oauth/userinfo` |
| Device authorization | `/oauth/device` |
| Revocation | `/oauth/revoke` |

Discovery metadata declares `response_types_supported: [code]`,
`grant_types_supported: [authorization_code, urn:ietf:params:oauth:grant-type:device_code]`,
`code_challenge_methods_supported: [S256]`,
`token_endpoint_auth_methods_supported: [none, client_secret_post, client_secret_basic]`,
`scopes_supported: [openid, email, profile]`, `claims_supported: [sub, email, email_verified]`.

Lifetimes: authorization code **120 s**, web access token **3600 s**, device access token **2592000 s**.
A token minted for another client is rejected (`client_id` binding on `/oauth/userinfo`).
