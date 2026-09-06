#!/bin/sh
set -eu

# Empty inputs reach us silently: the runner does not enforce `required`, and lftp opens a dummy session for an empty host.
need() { [ -n "$2" ] || { echo "input '$1' is empty: check the with: block and the secret it references" >&2; exit 1; }; }
need server "${INPUT_SERVER:-}"; need username "${INPUT_USERNAME:-}"; need password "${INPUT_PASSWORD:-}"

case "$INPUT_PROTOCOL" in
  ftp)  ssl='set ftp:ssl-allow no' ;;
  ftps) ssl='set ftp:ssl-force yes' ;;
  *)    echo "protocol must be ftp or ftps, got '$INPUT_PROTOCOL'" >&2; exit 1 ;;
esac

flags='--reverse --verbose'
[ "$INPUT_DELETE" = true ] && flags="$flags --delete"
[ "$INPUT_DRY_RUN" = true ] && flags="$flags --dry-run"
for g in $INPUT_EXCLUDE; do flags="$flags --exclude-glob $g"; done

# ponytail: credentials go in as arguments, never in a URL, so "@" in the username needs no escaping.
# ponytail: every run re-uploads all files (fresh checkout = fresh mtimes); add a state file if the site gets big.
lftp -u "$INPUT_USERNAME,$INPUT_PASSWORD" -p "$INPUT_PORT" "$INPUT_SERVER" <<LFTP
set cmd:fail-exit yes
$ssl
mirror $flags "$INPUT_SOURCE" "$INPUT_DESTINATION"
LFTP
