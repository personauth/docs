# Błędy operacyjne `personauth/docs`

Katalog błędów emitowanych przez narzędzie wdrożeniowe [`deploy/deploy-docs.sh`](../deploy/deploy-docs.sh).
[Manifest](catalog.v1.json) przypisuje im identyfikatory `wellmanifest/logs`.

| Komunikat CLI | Instrukcja | Znaczenie |
| --- | --- | --- |
| `DEPLOY_DOCS_SITE_DIRECTORY_MISSING` / `SITE_NOT_BUILT` / `SITE_INCOMPLETE` | [`PERSONAUTHDOCS-SITE-MISSING`](runbooks/PERSONAUTHDOCS-SITE-MISSING.md) | Zbudowana witryna `site/` jest nieobecna lub niekompletna |
| `DEPLOY_DOCS_TICKET_REQUIRED` / `UNKNOWN_MODE` | [`PERSONAUTHDOCS-TICKET-REQUIRED`](runbooks/PERSONAUTHDOCS-TICKET-REQUIRED.md) | Brak poprawnego `--ticket ticket-NNN` lub nieznany tryb transportu |
| `DEPLOY_DOCS_CERT_TOOL_MISSING` | [`PERSONAUTHDOCS-CERT-MISSING`](runbooks/PERSONAUTHDOCS-CERT-MISSING.md) | Brak narzędzia `personauth-ssh-cert` w `PATH` |
| `DEPLOY_DOCS_USER_REQUIRED` / `ABSOLUTE_PATH_REQUIRED` | [`PERSONAUTHDOCS-RSYNC-CONFIG`](runbooks/PERSONAUTHDOCS-RSYNC-CONFIG.md) | Brak `DEPLOY_USER` lub bezwzględnej ścieżki `DEPLOY_PATH` w trybie rsync |
