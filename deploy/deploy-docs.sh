#!/usr/bin/env bash
# Publish the built documentation to docs.personauth.com.
#
# Default mode uses a short-lived SSH certificate bound to one ticket; the only
# thing that certificate may run is `personauth-ops deploy-docs`, so neither a
# password, a long-lived key nor a shell is involved. The legacy rsync mode is
# kept for hosts that have no CA yet and requires DEPLOY_USER/DEPLOY_PATH.
#
# Dry run by default in rsync mode; certificate mode transfers only with --apply.
set -euo pipefail

SITE_DIR="${SITE_DIR:-site}"
MODE="cert"
TICKET=""
CERT_ACTION="deploy-docs"
CERT_TTL="10m"
CERT_DIR=""
SSH_TARGET="${PERSONAUTH_SSH_TARGET:-deploy@prototypowanie.pl}"
DEPLOY_HOST="${DEPLOY_HOST:-docs.personauth.com}"
DEPLOY_USER="${DEPLOY_USER:-}"
DEPLOY_PATH="${DEPLOY_PATH:-}"
DEPLOY_PORT="${DEPLOY_PORT:-22}"
APPLY=false

usage() {
  cat <<'EOF'
Usage: ./deploy/deploy-docs.sh --ticket ticket-NNN [options]

Options:
  --mode cert|rsync   Transport (default: cert)
  --ticket ID         Ticket the certificate is bound to (required in cert mode)
  --site PATH         Local build directory (default: site)
  --ttl DURATION      Certificate lifetime (default: 10m)
  --apply             Perform the upload (default: dry run)
  --host HOST         rsync mode remote host (default: docs.personauth.com)
  --port PORT         rsync mode SSH port (default: 22)
  --help              Show this help

Environment:
  DEPLOY_USER, DEPLOY_PATH   Required for --mode rsync (absolute remote path).
  PERSONAUTH_SSH_TARGET      cert mode target (default deploy@prototypowanie.pl)
EOF
}

while (($#)); do
  case "$1" in
    --mode) MODE="${2:?}"; shift 2 ;;
    --ticket) TICKET="${2:?}"; shift 2 ;;
    --site) SITE_DIR="${2:?}"; shift 2 ;;
    --ttl) CERT_TTL="${2:?}"; shift 2 ;;
    --apply) APPLY=true; shift ;;
    --host) DEPLOY_HOST="${2:?}"; shift 2 ;;
    --port) DEPLOY_PORT="${2:?}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

fail() { printf 'DEPLOY_DOCS_%s\n' "$1" >&2; exit "${2:-1}"; }

[[ -d "$SITE_DIR" ]] || fail "SITE_DIRECTORY_MISSING" 3
[[ -f "$SITE_DIR/index.html" ]] || fail "SITE_NOT_BUILT" 3
[[ -f "$SITE_DIR/404.html" ]] || fail "SITE_INCOMPLETE" 3

case "$MODE" in
  cert)
    [[ "$TICKET" =~ ^ticket-[0-9]{3,}$ ]] || fail "TICKET_REQUIRED" 2
    command -v personauth-ssh-cert >/dev/null || fail "CERT_TOOL_MISSING" 2

    CERT_DIR="${PERSONAUTH_CERT_ROOT:-$HOME/.local/state/subactor/ssh-ca/certs}/$TICKET-$CERT_ACTION"
    personauth-ssh-cert issue --ticket "$TICKET" --action "$CERT_ACTION" --ttl "$CERT_TTL" --out "$CERT_DIR" >/dev/null

    if ! $APPLY; then
      echo "DEPLOY_DOCS_DRY_RUN certificate=$CERT_DIR target=$SSH_TARGET action=$CERT_ACTION"
      echo "  would run: tar -C $SITE_DIR -czf - . | ssh -i $CERT_DIR/id_ed25519 -o CertificateFile=$CERT_DIR/id_ed25519-cert.pub $SSH_TARGET"
      exit 0
    fi

    tar -C "$SITE_DIR" -czf - . |
      ssh -i "$CERT_DIR/id_ed25519" \
          -o "CertificateFile=$CERT_DIR/id_ed25519-cert.pub" \
          -o IdentitiesOnly=yes -o BatchMode=yes \
          "$SSH_TARGET"
    ;;

  rsync)
    [[ -n "$DEPLOY_USER" ]] || fail "USER_REQUIRED" 2
    [[ -n "$DEPLOY_PATH" && "$DEPLOY_PATH" = /* ]] || fail "ABSOLUTE_PATH_REQUIRED" 2

    arguments=(
      --archive --compress --delete --human-readable
      --exclude '.git/' --exclude '.DS_Store' --exclude '.well-known/'
      -e "ssh -p $DEPLOY_PORT -o BatchMode=yes"
      "$SITE_DIR/"
      "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
    )

    if ! $APPLY; then
      echo "DEPLOY_DOCS_DRY_RUN $SITE_DIR/ -> $DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
      rsync --dry-run --itemize-changes "${arguments[@]}"
      exit 0
    fi

    rsync --itemize-changes "${arguments[@]}"
    echo "DEPLOY_DOCS_UPLOADED $DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
    ;;

  *) fail "UNKNOWN_MODE" 2 ;;
esac
