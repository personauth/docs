# docs.personauth.com

Dokumentacja dostawcy tożsamości **PersonAuth** ([personauth.com](https://personauth.com)) dla ekosystemu Heyasa, publikowana pod adresem [docs.personauth.com](https://docs.personauth.com/) za pomocą MkDocs Material.

- [Spis dokumentacji (`docs/README.md`)](docs/README.md)
- [Katalog błędów operacyjnych (`errors/README.md`)](errors/README.md)
- [Instrukcja wdrożenia na Plesk (`deploy/README.md`)](deploy/README.md)

## Budowanie i publikacja

```bash
make build
./deploy/deploy-docs.sh --ticket ticket-NNN
./deploy/deploy-docs.sh --ticket ticket-NNN --apply
```

Domyślny transport używa krótkotrwałego certyfikatu SSH (`personauth-ssh-cert` dla akcji `deploy-docs` na `deploy@prototypowanie.pl`), bez długotrwałych kluczy i bez zapisywania sekretów w repozytorium.
