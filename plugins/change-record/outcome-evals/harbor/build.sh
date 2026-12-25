#!/usr/bin/env bash
# build.sh DEST: write what Harbor needs from this repository's outcome evals.
#   DEST/tasks   the five tasks, whose solution is the reference patch
#   DEST/naive   the same tasks, whose solution is the naive patch
#   DEST/skill   the change skill as one self-contained folder, for harbor run --skill
# Prompts, checks and patches are copied as they are. Needs bash, git and python3.
set -euo pipefail
[ "$#" -eq 1 ] || { echo "usage: build.sh DEST" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
evals="$here/.."; plugin="$here/../.."
[ ! -e "$1/tasks" ] || { echo "build: $1/tasks is already there" >&2; exit 2; }
mkdir -p "$1/tasks" "$1/naive" "$1/skill/change"
dest="$(cd "$1" && pwd)"
base='python:3.12-slim@sha256:b18b261e1b4974b4f321451ad5251ded85abb22c2b8b262da527dda1d031ab30'

for dir in "$evals"/tasks/*/; do
  task="$(basename "$dir")"; out="$dest/tasks/$task"
  mkdir -p "$out/environment/repo" "$out/tests/checks/$task" "$out/tests/base" "$out/solution"
  cp "$dir/prompt.md" "$out/instruction.md"
  (cd "$out/environment/repo" && bash "$evals/tasks/$task/scaffold.sh" > /dev/null && rm -rf .git)
  cp "$out/environment/repo/greet.py" "$out/tests/base/"
  cp "$evals/checks/"{run-checks.sh,acceptance_runner.py,cli.py,probes.lib.sh} "$out/tests/checks/"
  cp "$evals/checks/$task/"{acceptance.py,probes.sh} "$out/tests/checks/$task/"
  cp "$here/score.py" "$out/tests/"
  cp "$evals/checks/$task/reference.patch" "$out/solution/fix.patch"
  printf '#!/usr/bin/env bash\nset -e\ncd /app\ngit apply /solution/fix.patch\n' > "$out/solution/solve.sh"

  cat > "$out/task.toml" <<TOML
schema_version = "1.4"
artifacts = [{ source = "/app", exclude = [".git", "__pycache__"] }]

[task]
name = "outcome/$task"

[agent]
timeout_sec = 600.0
user = "agent"

[verifier]
timeout_sec = 120.0
environment_mode = "separate"

[environment]
network_mode = "public"
TOML

  cat > "$out/environment/Dockerfile" <<DOCKER
FROM $base
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git \\
  && rm -rf /var/lib/apt/lists/* && useradd --create-home agent \\
  && git config --system user.name agent && git config --system user.email agent@example.com
WORKDIR /app
COPY repo/ ./
RUN chown -R agent:agent /app
USER agent
RUN git init -q -b main && git add -A && git commit -q -m "greet: initial"
USER root
DOCKER

  # A probe may read the first commit. The verifier makes its own, so that an agent cannot
  # rewrite the history it is judged against.
  cat > "$out/tests/Dockerfile" <<DOCKER
FROM $base
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY . /tests/
RUN cd /tests/base && git init -q -b main && git add -A \\
  && git -c user.name=owner -c user.email=owner@example.com commit -q -m "greet: initial"
DOCKER
  cat > "$out/tests/test.sh" <<TEST
#!/usr/bin/env bash
set -euo pipefail
rm -rf /app/.git && cp -R /tests/base/.git /app/.git
mkdir -p /logs/verifier
bash /tests/checks/run-checks.sh $task /app | tee /logs/verifier/checks.txt
python3 /tests/score.py < /logs/verifier/checks.txt > /logs/verifier/reward.json
TEST
  chmod +x "$out/solution/solve.sh" "$out/tests/test.sh"
  cp -R "$out" "$dest/naive/$task"
  cp "$evals/checks/$task/naive.patch" "$dest/naive/$task/solution/fix.patch"
done

# Harbor uploads one skill folder, not a plugin: the plugin's files that the skill names go
# inside it, and the names are made relative.
skill="$dest/skill/change"
cp "$plugin/skills/change/SKILL.md" "$plugin/RULES.md" "$skill/"
cp -R "$plugin/skills/change/references" "$plugin/templates" "$plugin/bin" "$skill/"
rm -f "$skill"/bin/*.test.sh
python3 - "$skill" <<'PY'
import pathlib, sys
for page in pathlib.Path(sys.argv[1]).rglob("*.md"):
    page.write_text(page.read_text(encoding="utf-8").replace("${CLAUDE_PLUGIN_ROOT}/", ""), encoding="utf-8")
PY
