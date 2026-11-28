#!/bin/sh
set -eu
set -f   # exclude patterns must reach lftp literally, not expanded against the workspace

die() { echo "$1" >&2; exit 1; }

# Empty inputs reach us silently: the runner does not enforce `required`, an empty ${{ vars.X }} overrides the
# default, and lftp opens a dummy session for an empty host.
need() { [ -n "$2" ] || die "input '$1' is empty: check the with: block and the secret or variable it references"; }
need server "${INPUT_SERVER:-}"; need username "${INPUT_USERNAME:-}"; need password "${INPUT_PASSWORD:-}"
need port "${INPUT_PORT:-}"; need source "${INPUT_SOURCE:-}"; need destination "${INPUT_DESTINATION:-}"

bool() { case "$2" in true|false) ;; *) die "input '$1' must be true or false, got '$2'" ;; esac; }
bool delete "$INPUT_DELETE"; bool dry_run "$INPUT_DRY_RUN"

# These values are pasted into the lftp script inside double quotes; keep them from breaking out.
nl='
'
safe() { case "$2" in *'"'*|*\\*|*"$nl"*) die "input '$1' must not contain double quotes, backslashes or newlines" ;; esac; }
safe source "$INPUT_SOURCE"; safe destination "$INPUT_DESTINATION"

case "$INPUT_PROTOCOL" in
  ftp)  ssl='set ftp:ssl-allow no' ;;
  ftps) ssl='set ftp:ssl-force yes' ;;
  *)    die "protocol must be ftp or ftps, got '$INPUT_PROTOCOL'" ;;
esac

# lftp appends the source's base name to a target ending in "/" (except the root): /site/ would become /site/dist.
dest=$INPUT_DESTINATION
[ "$dest" = / ] || dest=${dest%/}

# .git/ is always excluded: it holds the checkout token and must never land in a web root.
flags='--reverse --verbose --exclude-glob .git/'
[ "$INPUT_DELETE" = true ] && flags="$flags --delete"
[ "$INPUT_DRY_RUN" = true ] && flags="$flags --dry-run"
for g in ${INPUT_EXCLUDE:-}; do safe exclude "$g"; flags="$flags --exclude-glob \"$g\""; done

# ponytail: --user takes the name whole (-u would split it at "," " " or ":"), so "@" and friends need no escaping;
# the password goes through the environment, never a URL or the argument list.
# ponytail: every run re-uploads all files (fresh checkout = fresh mtimes); add a state file if the site gets big.
export LFTP_PASSWORD="$INPUT_PASSWORD"
lftp --user "$INPUT_USERNAME" --env-password -p "$INPUT_PORT" "$INPUT_SERVER" <<LFTP
set cmd:fail-exit yes
set net:max-retries 3
set net:timeout 30
set net:reconnect-interval-base 5
$ssl
mirror $flags "$INPUT_SOURCE" "$dest"
LFTP
