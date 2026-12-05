# Clients

## Web application — authorization code + PKCE

```php
$client = new Personauth\Client('https://personauth.com', 'lockerless-com',
    'https://lockerless.com/auth/callback', getenv('PERSONAUTH_CLIENT_SECRET'));
$start = $client->begin('openid email');        // redirect to $start['url'], keep state + verifier
$who = $client->finish($_GET, $state, $verifier); // verified identity: sub, email
```

## CLI or agent — device grant (RFC 8628)

```
POST /oauth/device   -> { device_code, user_code, verification_uri, interval, expires_in }
show user_code, wait for the human, then poll
POST /oauth/token    grant_type=urn:ietf:params:oauth:grant-type:device_code
```

User codes use an unambiguous alphabet (no `0/O`, `1/I`), live **600 s**, poll every **5 s**, and a
single IP may start at most **10** flows per hour. Public clients authenticate with `none`; no client
secret is required for the device grant.
