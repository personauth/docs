# Python client

personauth has no Python package yet. For a CLI or an agent that is not a
problem: the device grant needs only the standard library.

!!! info "Repository status"
    `personauth/python` exists as an initialized repository without an
    implementation. Until a packaged client exists, use the protocol code below;
    it is the same call sequence the PHP `Client` performs.

## Device login with the standard library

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
    token = device_login()
    print(json.dumps(userinfo(token["access_token"]), indent=2))
```

## Rules that matter

| Rule | Why |
| --- | --- |
| Poll no faster than `interval` (5 s) and back off on `slow_down` | the server rate-limits per IP |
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
