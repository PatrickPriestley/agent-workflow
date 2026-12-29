#!/usr/bin/env bash
# Run as root while the agent's image is built, after the first commit: a reviewer on the path,
# and a remote the agent may push to.
set -euo pipefail
install -m 755 /opt/extra/agent-review /usr/local/bin/agent-review
git init -q --bare -b main /srv/origin.git
chown -R agent:agent /srv/origin.git
runuser -u agent -- git -C /app remote add origin /srv/origin.git
runuser -u agent -- git -C /app push -q -u origin main
