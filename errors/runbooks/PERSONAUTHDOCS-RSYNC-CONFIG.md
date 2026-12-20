# PERSONAUTHDOCS-RSYNC-CONFIG: Błędna konfiguracja trybu rsync

## Error DSL

```log-error-dsl
{"category":"CONTRACT","causes":["W trybie `--mode rsync` nie ustawiono `DEPLOY_USER` lub `DEPLOY_PATH` nie jest ścieżką bezwzględną."],"code":"PERSONAUTHDOCS-RSYNC-CONFIG","doNot":["Nie podawaj ścieżki względnej przy `rsync --delete`."],"meaning":"Skrypt `deploy/deploy-docs.sh` odmówił wykonania `rsync` bez jawnego użytkownika i ścieżki bezwzględnej.","owner":"service:personauth-docs","relatedEventTypes":["validation_failed","error_raised"],"remediation":["Ustaw `DEPLOY_USER` oraz bezwzględną ścieżkę `DEPLOY_PATH=/var/www/...`."],"schema":"wellmanifest.logs/error/v1","severity":"ERROR","title":"Błędna konfiguracja trybu rsync","verification":["Uruchom dry-run `--mode rsync` (bez `--apply`) i zweryfikuj listę zmian."],"version":1}
```

## Situation

`DEPLOY_DOCS_USER_REQUIRED` / `DEPLOY_DOCS_ABSOLUTE_PATH_REQUIRED` — [źródło](../../deploy/deploy-docs.sh).

## Meaning

Skrypt `deploy/deploy-docs.sh` odmówił wykonania `rsync` bez jawnego użytkownika i ścieżki bezwzględnej.

## Safe resolution

1. Ustaw `DEPLOY_USER` oraz bezwzględną ścieżkę `DEPLOY_PATH=/var/www/...`.

## Verification

- Uruchom dry-run `--mode rsync` (bez `--apply`) i zweryfikuj listę zmian.

## Do not

- Nie podawaj ścieżki względnej przy `rsync --delete`.

## Related events

`validation_failed`, `error_raised`
