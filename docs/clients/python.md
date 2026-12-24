# Python client

[`personauth/python`](https://github.com/personauth/python) (`personauth` `0.1.0`)
is the official Python client library and CLI for PersonAuth. It requires
Python 3.11+ and has **zero runtime dependencies** (standard library only).

## Install

Install from the private repository (`pip install` with VCS/SSH access):

```bash
pip install "personauth @ git+ssh://git@github.com/personauth/python.git"
```

## Public API

| Symbol | Purpose |
| --- | --- |
| `PersonAuthClient(client_id, redirect_uri="", scopes="openid email", issuer="https://personauth.com")` | Stateful OIDC + PKCE and RFC 8628 device-grant client for one portal. |
| `authorize_url(state=None)` | Generates a `S256` PKCE pair and returns `{"url", "state", "verifier"}`. |
| `exchange_code(code, verifier, state, returned_state)` | Verifies `state` and exchanges an authorization code at `/oauth/token`. |
| `userinfo(access_token)` | Fetches claims from `/oauth/userinfo` and requires `sub`. |
| `device_start()` / `device_poll(device_code, interval=5, timeout=610.0)` | Starts and polls the RFC 8628 device grant, backing off on `slow_down`. |
| `revoke(access_token)` | Revokes an access token at `/oauth/revoke`. |
| `discover(issuer="https://personauth.com")` | Fetches `/.well-known/openid-configuration`, checks `iss` and `S256`. |
| `PersonAuthError` | Typed error carrying `.code` and `.detail` from OAuth/HTTP responses. |
| `Portal` / `PortalRegistry` | Local non-secret portal registry under `$XDG_CONFIG_HOME/personauth/portals.json`. |
| `personauth` CLI | Console entry point (`personauth --version`, `doctor`, `portals`, `authorize-url`, `device-login`, `whoami`, `webui`). |

!!! warning "Issuer guard: never configure `api.personauth.com` as issuer"
    `discover()` and `Portal` explicitly reject `api.personauth.com`
    (`issuer_must_be_personauth_com`). `https://api.personauth.com` only
    publishes the OpenAPI reference (`/openapi.json`); `https://personauth.com`
    is the sole OIDC issuer.

### Device grant with `PersonAuthClient`

```python
from personauth import PersonAuthClient

client = PersonAuthClient(client_id="lockerless-cli", scopes="openid email")
start = client.device_start()
print(f"Open {start['verification_uri']} and enter {start['user_code']}")

token_response = client.device_poll(start["device_code"], interval=int(start.get("interval", 5)))
claims = client.userinfo(token_response["access_token"])
```

### Web OIDC + PKCE with `PersonAuthClient`

```python
from personauth import PersonAuthClient

client = PersonAuthClient(
    client_id="lockerless-com",
    redirect_uri="https://lockerless.com/auth/callback",
    scopes="openid email",
)
start = client.authorize_url()
# Save start["state"] and start["verifier"] in the session and redirect to start["url"].

# On the callback:
token_response = client.exchange_code(
    code=request_params["code"],
    verifier=session["pa_verifier"],
    state=session["pa_state"],
    returned_state=request_params["state"],
)
claims = client.userinfo(token_response["access_token"])
```

!!! warning "The client does not compare the audience"
    `userinfo()` requires only `sub`. When someone sends you a token, check it
    yourself: `claims.get("aud") == client.client_id` and
    `claims.get("iss") == "https://personauth.com"`. Refuse it otherwise.

## Device login with the standard library

If you cannot install `personauth/python` in a minimal container, the protocol-only
script below implements the same RFC 8628 call sequence using only Python's standard
library:

```python
import json
import time
import urllib.parse
import urllib.request

ISSUER = "https://personauth.com"
CLIENT_ID = "lockerless-cli"
SCOPE = "openid email"


def _post(path: str, data: dict) -> tuple[int, dict]:
    body = urllib.parse.urlencode(data).encode()
    request = urllib.request.Request(
        ISSUER + path, data=body,
        headers={"Content-Type": "application/x-www-form-urlencoded", "Accept": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            return response.status, json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        return error.code, json.loads(error.read() or b"{}")


def device_login() -> dict:
    status, start = _post("/oauth/device", {"client_id": CLIENT_ID, "scope": SCOPE})
    if status != 200:
        raise RuntimeError(start)

    print(f"Open {start['verification_uri']} and enter {start['user_code']}")
    interval = int(start.get("interval", 5))
    deadline = time.monotonic() + int(start.get("expires_in", 600))

    while time.monotonic() < deadline:
        time.sleep(interval)
        status, result = _post("/oauth/token", {
            "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
            "device_code": start["device_code"],
            "client_id": CLIENT_ID,
        })
        if status == 200:
            return result
        error = result.get("error")
        if error == "slow_down":
            interval += 5
        elif error != "authorization_pending":
            raise RuntimeError(f"{error}: {result.get('error_description', '')}")

    raise TimeoutError("device code expired")


def userinfo(access_token: str) -> dict:
    request = urllib.request.Request(
        ISSUER + "/oauth/userinfo",
        headers={"Authorization": f"Bearer {access_token}", "Accept": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=15) as response:
        return json.loads(response.read())


if __name__ == "__main__":
    result = device_login()
    print(json.dumps(userinfo(result["access_token"]), indent=2))
```

## Rules that matter

| Rule | Why |
| --- | --- |
| Poll no faster than `interval` (5 s) and back off on `slow_down` | the server rate-limits per IP |
| Never print or log `device_code` or the token | whoever reads it can collect or use the token |
| Refuse claims whose `aud` is not your `client_id` | userinfo also answers for tokens of other applications |
| Store the access token with owner-only permissions (`0600`) or in the keychain | it is a 30-day bearer credential |
| Call `/oauth/revoke` on logout | the device token cannot be shortened otherwise |
| Treat the token as opaque | resolve the identity through `/oauth/userinfo` |

## Web flow in Python

For a server-side web app, follow [OIDC provider](../oidc.md): generate a
`code_verifier` with `secrets.token_urlsafe(48)`, derive
`code_challenge = base64url(sha256(verifier))`, keep both on the server session,
and exchange the code at `/oauth/token` with the same `redirect_uri`.

```python
import base64, hashlib, secrets

verifier = secrets.token_urlsafe(48)
challenge = base64.urlsafe_b64encode(
    hashlib.sha256(verifier.encode()).digest()
).rstrip(b"=").decode()
```
