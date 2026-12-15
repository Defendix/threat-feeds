# threat-feeds

Plain-text IP threat feeds for **WatchGuard custom dynamic aliases** (Fireware v2026.4+), used in the Defendix WatchGuard Cloud templates.

WatchGuard feed aliases need plain text with one entry per line (`#` starts a comment). Spamhaus now publishes DROP only as JSON lines, so a daily GitHub Action converts it.

## Feeds

| Feed | Raw URL for the WatchGuard alias |
|---|---|
| Spamhaus DROP IPv4 | `https://raw.githubusercontent.com/Defendix/threat-feeds/main/feeds/spamhaus-drop-v4.txt` |
| Spamhaus DROP IPv6 | `https://raw.githubusercontent.com/Defendix/threat-feeds/main/feeds/spamhaus-drop-v6.txt` |

Recommended alias refresh interval: **1440 minutes** (once a day).

## How it works

- `.github/workflows/update-feeds.yml` runs daily at 04:23 UTC, on manual dispatch, and when the script or workflow changes.
- `scripts/build-spamhaus-drop.sh` downloads `drop_v4.json` / `drop_v6.json`, keeps only valid CIDRs and writes the files in `feeds/`.
- A file is only committed when Spamhaus publishes new data (the header holds Spamhaus' own timestamp, not the run time).
- If a list comes back suspiciously small (IPv4 < 500, IPv6 < 5 entries), the run fails and the previous file stays published. Failed runs show up in the Actions tab.

## Licence / attribution

DROP data © The Spamhaus Project SLU, used under the [DROP terms](https://www.spamhaus.org/drop/terms/). Each feed file keeps the Spamhaus copyright and list timestamp in its header, as Spamhaus requires.
