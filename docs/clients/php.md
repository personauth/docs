# PHP client

`personauth/php` is the shared library for Plesk applications: e-mail one-time
codes, sessions, the OIDC provider and a relying-party `Client`. PHP 8.1+,
no Composer required.

## Install

The library ships a Composer-free loader, so a vhost can keep a pinned copy of
`src/`:

```
your-app/
├── app/bin/vendor.php        # materializes app/vendor/personauth from the lock
├── app/vendor.lock.json      # pinned commit + sha256 per file
└── app/vendor/personauth/    # generated, never edited
```

`app/bin/vendor.php` copies the files listed in `app/vendor.lock.json` from the
pinned `personauth/php` commit and refuses any digest drift. Regenerate it after
bumping the pin; do not edit `app/vendor/personauth/` by hand.

```php
require __DIR__ . '/vendor/personauth/autoload.php';
```

## Relying-party login (authorization code + PKCE)

```php
use Personauth\Client;
use Personauth\AuthError;

$client = new Client(
    'https://personauth.com',                       // issuer
    'lockerless-com',                               // client_id
    'https://lockerless.com/auth/callback',         // registered redirect_uri
    getenv('PERSONAUTH_CLIENT_SECRET') ?: '',       // empty for a public client
);

// 1. start: keep state and verifier in your own session
$start = $client->begin('openid email');
$_SESSION['pa_state']    = $start['state'];
$_SESSION['pa_verifier'] = $start['verifier'];
header('Location: ' . $start['url'], true, 302);

// 2. finish on the redirect URI
try {
    $who = $client->finish($_GET, $_SESSION['pa_state'], $_SESSION['pa_verifier']);
    // ['sub' => '...', 'email' => '...', 'email_verified' => true]
} catch (AuthError $e) {
    // $e->error, $e->description; $e->body() is the OAuth error body
}
```

`finish()` verifies `state` with a constant-time comparison, rejects a response
whose `iss` is not the configured issuer, forwards `error` responses as
`AuthError`, exchanges the code with the stored verifier and returns the
`/oauth/userinfo` claims.

## API

| Method | Purpose |
| --- | --- |
| `new Client($issuer, $clientId, $redirectUri, $clientSecret = '', ?callable $transport = null, int $cacheSeconds = 60)` | Configure the client. `$transport` is injectable for tests. |
| `begin(string $scope = 'openid email'): array` | Returns `['url', 'state', 'verifier']`; redirect the user to `url`. |
| `finish(array $query, string $expectedState, string $verifier): array` | Completes the login and returns the identity. |
| `userinfo(string $accessToken): array` | Calls `/oauth/userinfo` for an existing token and refuses a token of another client. |
| `verify(string $accessToken): VerifiedIdentity` | Also requires `exp` and checks the issuer, audience and tenant. Use it for tokens that others send you. |

Userinfo responses are cached for `$cacheSeconds` (default 60) per token inside
the client instance.

## Server side (running personauth.com)

| Class | Responsibility |
| --- | --- |
| `Provider` | Discovery metadata, `/oauth/authorize`, `/oauth/token`, `/oauth/userinfo`, `/oauth/revoke`, token lifetimes |
| `Otp` | 8-digit e-mail codes, TTL 900 s, per-e-mail and per-IP hourly limits, burn-after-5-failures |
| `DeviceGrant` | RFC 8628 codes, TTL 600 s, poll interval 5 s, 10 flows per IP per hour |
| `Session` | 30-day portal session cookie |
| `Store` | SQLite persistence and token/code hashing |
| `Mailer` | SMTP delivery (`SmtpMailer`), with a `PhpMailMailer` fallback |

## Operational notes

- Keep `client_secret` out of the vhost document root and out of version
  control; read it from the environment.
- Store `state` and `verifier` in the application session, never in a cookie you
  hand back to the browser.
- Treat the access token as opaque — do not parse it, and call
  `/oauth/userinfo` to resolve the identity.
- The device-grant token lives 30 days: store it in the platform keychain and
  revoke it explicitly on logout.
