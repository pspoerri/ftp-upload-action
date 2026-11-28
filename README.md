# FTP Upload Action

Uploads a directory to your web host with `lftp mirror`. FTP user names like `user@example.com` work as-is.

```yaml
- uses: actions/checkout@v4
- uses: pspoerri/ftp-upload-action@v1
  with:
    server: ftp.example.com
    username: ${{ secrets.FTP_USERNAME }}   # may contain "@"
    password: ${{ secrets.FTP_PASSWORD }}
    source: dist
    destination: /public_html
    delete: true          # remove remote files that are gone locally (default false)
```

| Input | Default | Notes |
|---|---|---|
| `server` | | required |
| `username` | | required, `@` allowed |
| `password` | | required |
| `protocol` | `ftps` | `ftp` (plain) or `ftps` (explicit TLS, certificate verified) |
| `port` | `21` | |
| `source` | `.` | local path |
| `destination` | `/` | remote path; a trailing `/` is ignored |
| `delete` | `false` | delete remote files missing locally |
| `exclude` | `.github/` | space-separated globs; `.git/` is always excluded |
| `dry_run` | `false` | list transfers only |

Runs as a Docker container (Alpine + lftp), so it needs a Linux runner.

Local check (needs podman or docker running): `./test.sh`
