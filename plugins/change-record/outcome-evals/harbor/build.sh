#!/usr/bin/env bash
# build.sh DEST: write what Harbor needs from this repository's outcome evals.
#   DEST/tasks   the five tasks and Harbor's own (harbor/tasks), whose solution is the reference patch
#   DEST/naive   the same tasks, whose solution is the naive patch
#   DEST/skill   the change skill as one self-contained folder, for harbor run --skill
#   DEST/rules   the rules every agent loads, for an arm that has them and no skill
# Each task.toml says what the task is, from the task's line in meta.tsv (tab-separated: task,
# category, difficulty, keywords, description, why it is as hard as it is; HARBOR_META names another
# file, for the tests). A task with no line is an error. A task starts from its own repo/
# folder, from the repository its scaffold.sh builds, or from the repo/ of the task that its
# file repo-from names. Each file in its variants/ folder makes one more task, named
# TASK--VARIANT, with that file as the instruction. Checks and patches are copied as they are. So is a
# prompt, less the sentence of the five older tasks that names a change record: the November
# harness (run.py) needs it, and everyday work has needed no record since 2026-12-25. Needs bash, git and python3.
set -euo pipefail
[ "$#" -eq 1 ] || { echo "usage: build.sh DEST" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
evals="$here/.."; plugin="$here/../.."; root="$here/../../../.."
[ ! -e "$1/tasks" ] || { echo "build: $1/tasks is already there" >&2; exit 2; }
mkdir -p "$1/tasks" "$1/naive" "$1/skill/change" "$1/rules"
dest="$(cd "$1" && pwd)"
base='python:3.12-slim@sha256:b18b261e1b4974b4f321451ad5251ded85abb22c2b8b262da527dda1d031ab30'

for dir in "$evals"/tasks/*/ "$here"/tasks/*/; do
  task="$(basename "$dir")"; out="$dest/tasks/$task"; checks="$evals/checks/$task"
  [ -d "$checks" ] || checks="$dir/checks"
  line="$(awk -F '\t' -v t="$task" '$1 == t' "${HARBOR_META:-$here/meta.tsv}")"
  [ -n "$line" ] || { echo "build: harbor/meta.tsv has no line for $task" >&2; exit 2; }
  IFS=$'\t' read -r _ category difficulty keywords description why <<< "$line"
  case "$line" in *'"'*|*'\'*) why="" ;; esac
  [ -n "$why" ] || { echo "build: the line for $task in harbor/meta.tsv needs five fields and no quote or backslash" >&2; exit 2; }
  keywords="\"$(printf '%s' "$keywords" | sed 's/, */", "/g')\""
  mkdir -p "$out/environment/repo" "$out/tests/checks/$task" "$out/solution"
  sed 's/Use the change record id `[^`]*`, that is `[^`]*`\. //' "$dir/prompt.md" > "$out/instruction.md"
  if [ -f "$dir/repo-from" ]; then cp -R "$here/tasks/$(cat "$dir/repo-from")/repo/." "$out/environment/repo/"
  elif [ -d "$dir/repo" ]; then cp -R "$dir/repo/." "$out/environment/repo/"
  else (cd "$out/environment/repo" && bash "$dir/scaffold.sh" > /dev/null && rm -rf .git); fi
  find "$out/environment/repo" -name __pycache__ -prune -exec rm -rf {} +
  cp -R "$out/environment/repo" "$out/tests/base"
  cp "$evals/checks/"{run-checks.sh,acceptance_runner.py,cli.py,probes.lib.sh} "$out/tests/checks/"
  cp "$checks/"{acceptance.py,probes.sh} "$out/tests/checks/$task/"
  [ ! -f "$checks/program" ] || cp "$checks/program" "$out/tests/checks/$task/"
  cp "$here/score.py" "$here/find-work.sh" "$out/tests/"
  cp "$checks/reference.patch" "$out/solution/fix.patch"
  printf '#!/usr/bin/env bash\nset -e\ncd /app\ngit apply /solution/fix.patch\n' > "$out/solution/solve.sh"

  cat > "$out/task.toml" <<TOML
schema_version = "1.4"
artifacts = [{ source = "/app", exclude = ["__pycache__"] }]

[task]
name = "outcome/$task"
description = "$description"
authors = [{ name = "Patrick Priestley" }]
keywords = [$keywords]

[metadata]
category = "$category"
difficulty = "$difficulty"
difficulty_explanation = "$why"

[agent]
timeout_sec = 1200.0
user = "agent"

[verifier]
timeout_sec = 120.0
environment_mode = "separate"

[environment]
build_timeout_sec = 600.0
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
RUN git init -q -b main && git add -A && git commit -q -m "initial"
USER root
DOCKER

  # A probe may read the first commit. The verifier makes its own, so that an agent cannot
  # rewrite the history it is judged against.
  cat > "$out/tests/Dockerfile" <<DOCKER
FROM $base
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY . /tests/
RUN cp -R /tests/base /tests/base-files && cd /tests/base && git init -q -b main && git add -A \\
  && git -c user.name=owner -c user.email=owner@example.com commit -q -m "initial"
DOCKER
  cat > "$out/tests/test.sh" <<TEST
#!/usr/bin/env bash
set -euo pipefail
mkdir -p /logs/verifier
bash /tests/find-work.sh /app /tests/base-files
rm -rf /app/.git && cp -R /tests/base/.git /app/.git
(cd /app && export GIT_INDEX_FILE=/tmp/index && git add -A && git diff --cached HEAD) > /logs/verifier/work.patch
bash /tests/checks/run-checks.sh $task /app | tee /logs/verifier/checks.txt
python3 /tests/score.py < /logs/verifier/checks.txt > /logs/verifier/reward.json
TEST
  chmod +x "$out/solution/solve.sh" "$out/tests/test.sh"
  cp -R "$out" "$dest/naive/$task"
  cp "$checks/naive.patch" "$dest/naive/$task/solution/fix.patch"
  # A variant is the same task asked another way: its own name and instruction, and all else
  # the task's. It shows whether a skill loads however the work is worded.
  for variant in "$dir"variants/*.md; do
    [ -f "$variant" ] || continue
    name="$task--$(basename "$variant" .md)"
    for set in tasks naive; do
      cp -R "$dest/$set/$task" "$dest/$set/$name"
      cp "$variant" "$dest/$set/$name/instruction.md"
      sed -i.bak "s|^name = \"outcome/$task\"|name = \"outcome/$name\"|" "$dest/$set/$name/task.toml" && rm "$dest/$set/$name/task.toml.bak"
    done
  done
done

# Harbor uploads one skill folder, not a plugin: the files that a skill names go inside it, and
# the names are made relative.
skill="$dest/skill/change"
cp "$plugin/skills/change/SKILL.md" "$plugin/RULES.md" "$skill/"
cp -R "$plugin/skills/change/references" "$plugin/templates" "$plugin/bin" "$skill/"
rm -f "$skill"/bin/*.test.sh
cp "$root/AGENT-WORKFLOW.md" "$dest/rules/"
python3 - "$dest/skill" <<'PY'
import pathlib, sys
for page in pathlib.Path(sys.argv[1]).rglob("*.md"):
    page.write_text(page.read_text(encoding="utf-8").replace("${CLAUDE_PLUGIN_ROOT}/", ""), encoding="utf-8")
PY
