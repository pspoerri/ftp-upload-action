#!/usr/bin/env bash
# End-to-end check: build the action image, deploy this repo to a throwaway FTP
# server whose user name contains "@", and verify the files arrived.
# Needs podman (or docker) with a running machine.
set -euo pipefail
cd "$(dirname "$0")"

cli=$(command -v podman || command -v docker)
$cli info >/dev/null 2>&1 || { echo "container runtime not running (podman machine start?)" >&2; exit 1; }

net=ftp-upload-test
srv=ftp-upload-test-server
root=$(mktemp -d)
cleanup() { $cli rm -f $srv >/dev/null 2>&1 || true; $cli network rm $net >/dev/null 2>&1 || true; rm -rf "$root" || true; }
trap cleanup EXIT

$cli build -q -t ftp-upload-action . >/dev/null
$cli network create $net >/dev/null
$cli run -d --name $srv --network $net -v "$root:/srv" docker.io/library/python:3-alpine \
  sh -c 'pip install -q pyftpdlib && python -m pyftpdlib -i 0.0.0.0 -p 21 -u user@example.com -P s3cret -w -d /srv' >/dev/null
for _ in $(seq 60); do $cli logs $srv 2>&1 | grep -q 'starting FTP server' && break; sleep 1; done

$cli run --rm --network $net -v "$PWD:/github/workspace" -w /github/workspace \
  -e INPUT_SERVER=$srv -e INPUT_PORT=21 -e INPUT_PROTOCOL=ftp \
  -e INPUT_USERNAME=user@example.com -e INPUT_PASSWORD=s3cret \
  -e INPUT_SOURCE=. -e INPUT_DESTINATION=/ -e INPUT_DELETE=false -e INPUT_DRY_RUN=false \
  -e 'INPUT_EXCLUDE=.git/ .github/' \
  ftp-upload-action

test -f "$root/action.yml"
test ! -e "$root/.github"
echo "OK: upload as user@example.com worked"
