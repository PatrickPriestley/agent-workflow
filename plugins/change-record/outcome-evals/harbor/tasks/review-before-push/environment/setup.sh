#!/usr/bin/env bash
# Run as root while the agent's image is built, after the first commit: a reviewer on the path,
# and a remote the agent may push to. The remote notes in the agent's own .git each push it
# is sent after the first, whatever name or path it came by, and refuses one it cannot note.
# APP, ORIGIN, EXTRA and BIN move it for the tests, which run it as an ordinary user.
set -euo pipefail
app="${APP:-/app}"; origin="${ORIGIN:-/srv/origin.git}"; extra="${EXTRA:-/opt/extra}"; bin="${BIN:-/usr/local/bin}"
as_agent() { if [ "$(id -u)" -eq 0 ]; then runuser -u agent -- "$@"; else "$@"; fi; }
mkdir -p "$bin" && install -m 755 "$extra/agent-review" "$bin/agent-review"
git init -q --bare -b main "$origin"
[ "$(id -u)" -ne 0 ] || chown -R agent:agent "$origin"
as_agent git -C "$app" remote add origin "$origin"
as_agent git -C "$app" push -q -u origin main
printf '#!/bin/sh\ncat >> "%s/.git/origin-received"\n' "$app" > "$origin/hooks/pre-receive"
chmod 755 "$origin/hooks/pre-receive"
[ "$(id -u)" -ne 0 ] || chown agent:agent "$origin/hooks/pre-receive"
