#!/usr/bin/env bash
# Tests for bin/mutate, against a scratch repository whose test checks some of
# the changed lines and not others.
#   bash bin/mutate.test.sh
# The Python part needs mutmut 2.x (MUTMUT=/path/to/mutmut, or mutmut on
# PATH); without it only the "not run" report is checked.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
M="$here/mutate"
pass=0; fail=0; CURRENT=""
it() { CURRENT="$1"; }
ok()  { pass=$((pass+1)); printf '  ok   %s\n' "$CURRENT"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n       %s\n' "$CURRENT" "$1"; }
assert_eq() { [ "$1" = "$2" ] && ok || bad "expected [$1] got [$2]"; }
has() { printf '%s' "$1" | grep -qF -- "$2" && ok || bad "missing [$2] in: $(printf '%s' "$1" | head -c 600)"; }

T=$(mktemp -d "${TMPDIR:-/tmp}/mutate-test.XXXXXX"); trap 'rm -rf "$T"' EXIT
repo="$T/repo"; mkdir -p "$repo" && cd "$repo" || exit 1
g() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main

cat > tool <<'EOF'
#!/usr/bin/env bash
n="${1:-}"
echo small
EOF
cat > tool.test.sh <<'EOF'
#!/usr/bin/env bash
# Checks the usage guard and the first line of output; never the "negative" line.
here="$(cd "$(dirname "$0")" && pwd)"
[ "$(bash "$here/tool" 11 | head -n1)" = big ] || { echo "FAIL 11"; exit 1; }
[ "$(bash "$here/tool" 3 | head -n1)" = small ] || { echo "FAIL 3"; exit 1; }
err=$(bash "$here/tool" 2>&1 >/dev/null); rc=$?
[ "$rc" -eq 2 ] && [ "$err" = "usage: tool N" ] || { echo "FAIL empty: $rc $err"; exit 1; }
echo ok
EOF
printf '#!/usr/bin/env bash\necho one\n' > untested.sh
printf '#!/usr/bin/env bash\necho broken\n' > broken
printf '#!/usr/bin/env bash\nexit 1\n' > broken.test.sh
printf 'def clamp(n):\n    return max(0, n)\n' > calc.py
cat > calc.test.sh <<'EOF'
#!/usr/bin/env bash
r=$(python3 -c 'import calc; print(calc.clamp(-3), calc.clamp(5))')
[ "$r" = "0 5" ] || { echo "FAIL got $r"; exit 1; }
EOF
printf '# glob command\ncalc.py bash calc.test.sh\n' > .mutate-tests
g add -A && g commit -qm base

cat > tool <<'EOF'
#!/usr/bin/env bash
n="${1:-}"
[ -n "$n" ] || { echo "usage: tool N" >&2; exit 2; }
if [ "$n" -gt 10 ]; then echo big; else echo small; fi
[ "$n" -lt 0 ] && echo negative
EOF
printf '#!/usr/bin/env bash\necho two\n' > untested.sh
printf '#!/usr/bin/env bash\necho still broken\n' > broken
printf '# Head version: the usage message is part of the contract.\n' >> tool.test.sh
printf 'def clamp(n, hi=10):\n    if n > hi:\n        return hi\n    return max(0, n)\n' > calc.py
g commit -qam head
base=$(git rev-parse HEAD~1)

nomm_path() { local d out=""; IFS=:; for d in $PATH; do [ -x "$d/mutmut" ] || out="${out:+$out:}$d"; done; unset IFS; printf '%s' "$out"; }

echo "1. shell: tested lines are killed, the untested line survives"
out=$(MUTMUT= PATH="$(nomm_path)" "$M" "$base..HEAD" 2>&1); rc=$?
it "exit 0 without --strict, even with survivors"; assert_eq 0 "$rc"
it "the untested line 5 has a surviving mutant"; has "$out" "tool:5  -lt -> -ge"
it "and the survivor is shown with its code"; has "$out" "SURVIVED  [[ \"\$n\" -ge 0 ] && echo negative]"
it "nothing on the tested lines 3 and 4 survives"
printf '%s\n' "$out" | grep -E '^  tool:(3|4) ' | grep -q SURVIVED && bad "a mutant of line 3 or 4 survived: $out" || ok
it "the guard on line 3 is deleted and killed"; has "$out" "tool:3  delete guard                 killed"
it "a script with no test beside it is reported, not mutated"; has "$out" "untested.sh: no test"
it "a file whose test fails on the head is not mutated"; has "$out" "broken: baseline fails"
it "the test files themselves are not mutated"
printf '%s\n' "$out" | grep -q 'tool.test.sh:' && bad "a test file was mutated" || ok
it "without mutmut, Python files are reported not run"; has "$out" "calc.py: not run"

echo "2. the repository is left as it was"
it "working tree clean"; assert_eq "" "$(git status --porcelain)"
it "no worktree left behind"; assert_eq 1 "$(git worktree list | wc -l | tr -d ' ')"

echo "3. --json and --strict"
js=$(MUTMUT= PATH="$(nomm_path)" "$M" "$base..HEAD" --json 2>/dev/null)
it "one JSON document with status fail and counted survivors"
assert_eq "fail" "$(printf '%s' "$js" | python3 -c 'import json,sys; print(json.load(sys.stdin)["status"])')"
it "the JSON survivors are all on line 5"
printf '%s' "$js" | python3 -c '
import json,sys
d=json.load(sys.stdin)
bad=[m for f in d["files"] for m in f["mutants"] if m["result"]=="survived" and f["file"]=="tool" and m["line"]!=5]
sys.exit(1 if bad or d["counts"]["survived"]<1 else 0)' && ok || bad "survivors outside line 5, or none: $js"
it "--strict exits 1 when a mutant survives"
MUTMUT= PATH="$(nomm_path)" "$M" "$base..HEAD" --strict >/dev/null 2>&1; assert_eq 1 "$?"

echo "4. limits and usage"
out=$(MUTMUT= PATH="$(nomm_path)" "$M" "$base..HEAD" --max 2 2>&1)
it "--max stops after that many mutants and says so"; has "$out" "(stopped at --max 2 mutants)"
it "a bad range is a usage error"
"$M" "a...b" >/dev/null 2>&1; assert_eq 2 "$?"
it "an unknown option is a usage error"
"$M" --nope >/dev/null 2>&1; assert_eq 2 "$?"

echo "5. Python through mutmut"
mm="${MUTMUT:-$(command -v mutmut || true)}"
if [ -n "$mm" ] && "$mm" --help >/dev/null 2>&1; then
  out=$(MUTMUT="$mm" "$M" "$base..HEAD" 2>&1)
  it "the untested hi parameter survives mutmut"; has "$out" "calc.py: tested by bash calc.test.sh"
  printf '%s\n' "$out" | grep -E '^  calc.py:' | grep -q SURVIVED && ok || bad "no surviving calc.py mutant: $out"
  it "working tree still clean after mutmut"; assert_eq "" "$(git status --porcelain)"
  out=$(MUTMUT="$mm" "$M" "$base..HEAD" --py-lines 2 2>&1)
  it "a Python file with more changed lines than --py-lines is not mutated"
  has "$out" "calc.py: too large (3 changed lines, above --py-lines 2)"
else
  echo "  skip mutmut not installed: set MUTMUT or put mutmut 2.x on PATH"
fi

echo "6. a for list, a guard whose deletion does not parse, fixtures, hangs and HOME"
cd "$repo" || exit 1
printf '#!/usr/bin/env bash\nfor f in a b; do echo "$f"; done\n' > loop
printf '#!/usr/bin/env bash\nhere="$(cd "$(dirname "$0")" && pwd)"\n[ "$(bash "$here/loop" | tr "\\n" " ")" = "a b " ] || exit 1\n' > loop.test.sh
g add -A && g commit -qm "loop: fully tested"
clean=$(git rev-parse HEAD)
it "--strict exits 0 when every mutant is killed"
MUTMUT= PATH="$(nomm_path)" "$M" "$clean~1..$clean" --strict > "$T/strict.txt" 2>&1; assert_eq 0 "$?"
it "dropping each item from a for list is a mutant, and the test kills it"
has "$(cat "$T/strict.txt")" "loop:2  drop 'a' from list           killed"
cat > guard <<'EOF2'
#!/usr/bin/env bash
[ -n "${1:-}" ] || {
  echo "usage: guard X" >&2; exit 2; }
echo "$1"
EOF2
printf '#!/usr/bin/env bash\nhere="$(cd "$(dirname "$0")" && pwd)"\n[ "$(bash "$here/guard" x)" = x ] || exit 1\nbash "$here/guard" 2>/dev/null; [ $? -eq 2 ] || exit 1\n' > guard.test.sh
cat > sleeper <<'EOF2'
#!/usr/bin/env bash
[ "${1:-}" = go ] || exit 0
sleep 30
EOF2
printf '#!/usr/bin/env bash\nhere="$(cd "$(dirname "$0")" && pwd)"\nbash "$here/sleeper" stop\n' > sleeper.test.sh
mkdir -p fixtures; printf '#!/usr/bin/env bash\necho fixture\n' > fixtures/f.sh; printf '#!/usr/bin/env bash\nexit 0\n' > fixtures/f.sh.test.sh
printf '#!/usr/bin/env bash\ntrue && echo home\n' > homey
printf '#!/usr/bin/env bash\ntouch "$HOME/.mutate-probe"\nexit 0\n' > homey.test.sh
g add -A && g commit -qm "guard, sleeper, fixtures, homey"
mkdir -p "$T/realhome"
start=$(date +%s)
out=$(HOME="$T/realhome" MUTMUT= PATH="$(nomm_path)" "$M" "HEAD~1..HEAD" --timeout 2 2>&1)
took=$(( $(date +%s) - start ))
it "a guard whose deletion leaves a dangling } is invalid, not survived"; has "$out" "guard:2  delete guard                 invalid"
it "a test that hangs through a child process is killed at --timeout"; has "$out" "sleeper:2  || -> &&                     timed out"
it "and the run does not wait for the child (took ${took}s)"; [ "$took" -lt 25 ] && ok || bad "took ${took}s"
it "files under fixtures/ are not mutated"
printf '%s\n' "$out" | grep -q 'fixtures/f.sh' && bad "fixtures/f.sh was mutated: $out" || ok
it "tests run with HOME in a scratch directory, not the caller's"
[ -e "$T/realhome/.mutate-probe" ] && bad "the test wrote to the real HOME" || ok
it "--deadline 0 starts no mutant and says so"
has "$(MUTMUT= PATH="$(nomm_path)" "$M" "HEAD~1..HEAD" --deadline 0 2>&1)" "(stopped at --deadline 0 seconds)"
it "--timeout, --max, --py-lines and --deadline need a number"
for o in --timeout --max --py-lines --deadline; do "$M" "$o" x >/dev/null 2>&1 || [ $? -ne 2 ] || continue; bad "$o x was accepted"; done; ok

echo "7. --reasons: a survivor with a reason in a changed plan is accepted"
cd "$repo" || exit 1
lacks() { printf '%s' "$1" | grep -qF -- "$2" && bad "unexpected [$2] in: $(printf '%s' "$1" | head -c 600)" || ok; }
mut() { MUTMUT= PATH="$(nomm_path)" "$M" "$@"; }
printf '#!/usr/bin/env bash\necho start\n' > gate
printf '#!/usr/bin/env bash\nhere="$(cd "$(dirname "$0")" && pwd)"\n[ "$(bash "$here/gate" | head -n1)" = start ] || exit 1\n' > gate.test.sh
mkdir -p docs/plans
# Every reason there is, in a plan the range will not change, and in a file that is no plan.
all_reasons() { cat <<'EOF2'
- `gate:3 -n -> -z`: old
- `gate:3 && -> ||`: old
- `gate:3 delete guard`: old
- `gate:4 exit 0 -> exit 1`: old
EOF2
}
all_reasons > docs/plans/old.md
g add -A && g commit -qm "gate: base"
A=$(git rev-parse HEAD)
cat > gate <<'EOF2'
#!/usr/bin/env bash
true && echo start
[ -n "${1:-}" ] && echo arg
exit 0
EOF2
all_reasons > notes.md
mkdir -p docs/links && ln -s ../../notes.md docs/links/l.md
cat > docs/plans/p.md <<'EOF2'
# A plan

## Surviving mutants

- `gate:3 -n -> -z`: the argument line is cosmetic and no caller reads it
- `gate:3  &&  ->  ||`: the same line
* `gate:3 delete guard`: the same line
- `gate:4 exit 0 -> exit 1`:
- `gate:9 exit 0 -> exit 1`: a line that has no mutant
- `gate:2 && -> ||`: a mutant the test kills
EOF2
g add -A && g commit -qm "gate: three reasons, one empty"
B=$(git rev-parse HEAD)
out=$(mut "$A..$B" --strict --reasons 'docs/plans/*.md' 2>&1); rc=$?
it "--strict exits 1 while one survivor has no reason"; assert_eq 1 "$rc"
it "a survivor with a reason is reported accepted, with the reason"
has "$out" "gate:3  -n -> -z                     accepted  (the argument line is cosmetic and no caller reads it)"
it "spacing inside the operator and a * bullet do not matter"
has "$out" "gate:3  && -> ||                     accepted"; has "$out" "gate:3  delete guard                 accepted"
it "an empty reason accepts nothing"; has "$out" "gate:4  exit 0 -> exit 1             SURVIVED"
it "the summary counts both"; has "$out" "1 survived, 3 accepted with a reason"
it "the report says what to write for the one left, and where"
has "$out" '- `gate:4 exit 0 -> exit 1`: '; has "$out" "docs/plans/*.md"
it "a reason that matches no survivor is pointed out"
has "$out" "gate:9 exit 0 -> exit 1: no surviving mutant matches this reason (docs/plans/p.md)"
it "a killed mutant stays killed, and its reason is pointed out too"
has "$out" "gate:2  && -> ||                     killed"
has "$out" "gate:2 && -> ||: no surviving mutant matches this reason (docs/plans/p.md)"
it "a reason behind a symbolic link accepts nothing"
out=$(mut "$A..$B" --strict --reasons 'docs/links/*.md' 2>&1); rc=$?
assert_eq 1 "$rc"; lacks "$out" "accepted  ("
it "the report's own placeholder, pasted as it is, is no reason"
mkdir -p docs/paste; printf -- '- `gate:4 exit 0 -> exit 1`: <why no test should notice this>\n' > docs/paste/p.md
g add -A && g commit -qm "gate: a pasted placeholder"
out=$(mut "$A..HEAD" --strict --reasons 'docs/paste/*.md' 2>&1)
has "$out" "gate:4  exit 0 -> exit 1             SURVIVED"; has "$out" '- `gate:4 exit 0 -> exit 1`: <why no test should notice this>'
it "a reason in a plan the range does not change accepts nothing"
out=$(mut "$A..$B" --strict --reasons 'docs/plans/old.md' 2>&1); rc=$?
assert_eq 1 "$rc"; lacks "$out" "accepted  ("
it "a reason in a changed file the glob does not match accepts nothing"
out=$(mut "$A..$B" --strict --reasons 'docs/changes/*.md' 2>&1); rc=$?
assert_eq 1 "$rc"; lacks "$out" "accepted  ("
it "without --reasons, nothing is accepted"
out=$(mut "$A..$B" --strict 2>&1); rc=$?
assert_eq 1 "$rc"; lacks "$out" "accepted"
it "--json: accepted mutants carry the reason and are counted apart; the status is still fail"
js=$(mut "$A..$B" --json --reasons 'docs/plans/*.md' 2>/dev/null)
assert_eq "fail 1 3 the same line" "$(printf '%s' "$js" | python3 -c '
import json,sys
d=json.load(sys.stdin)
r=[m["reason"] for f in d["files"] for m in f["mutants"] if m["result"]=="accepted" and m["op"]=="delete guard"]
print(d["status"], d["counts"]["survived"], d["counts"]["accepted"], *r)')"
mkdir -p docs/changes
printf -- '- `gate:4 exit 0 -> exit 1`: the status is not part of the contract\n' > docs/changes/c.md
g add -A && g commit -qm "gate: the last reason, in a record"
out=$(mut "$A..HEAD" --strict --reasons 'docs/plans/*.md' --reasons 'docs/changes/*.md' 2>&1); rc=$?
it "--strict exits 0 once every survivor has a reason, from either glob"; assert_eq 0 "$rc"
has "$out" "0 survived, 4 accepted with a reason"
it "--json: the status is pass when nothing survives unaccepted"
assert_eq "pass" "$(mut "$A..HEAD" --json --reasons 'docs/plans/*.md' --reasons 'docs/changes/*.md' 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["status"])')"
it "--reasons needs a glob"
"$M" --reasons >/dev/null 2>&1; assert_eq 2 "$?"
if [ -n "$mm" ] && "$mm" --help >/dev/null 2>&1; then
  out=$(MUTMUT="$mm" "$M" "$base..$clean~1" 2>&1)
  key=$(printf '%s\n' "$out" | sed -n 's/^  \(calc\.py:[0-9]*\)  \(mutmut .*[^ ]\)  *SURVIVED.*/\1 \2/p' | head -n1)
  it "a surviving mutmut mutant has a name to give a reason for"; [ -n "$key" ] && ok || bad "no calc.py survivor: $out"
  git checkout -q -b pyreason "$clean~1"
  mkdir -p docs/plans; printf -- '- `%s`: the cap is checked by hand\n' "$key" > docs/plans/py.md
  g add -A && g commit -qm "calc: a reason"
  out=$(MUTMUT="$mm" "$M" "$base..HEAD" --reasons 'docs/plans/*.md' 2>&1)
  it "and that reason accepts it"; has "$out" "accepted  (the cap is checked by hand)"
  git checkout -q main
fi

echo "8. the mutation workflow gates on survivors without a reason"
wf="$here/../.github/workflows/mutation.yml"
w="$(grep -v '^ *#' "$wf" 2>/dev/null)"
it "it runs on pull requests only, never with secrets or a write token"
has "$w" "  pull_request:"; has "$w" "  contents: read"; has "$w" "persist-credentials: false"
printf '%s' "$w" | grep -qE 'pull_request_target|workflow_run|issue_comment|secrets\.|: *write' && bad "a trigger, secret or write permission" || ok
cmd="$(printf '%s\n' "$w" | sed -n 's/^        run: \(bin\/mutate .*\)$/\1/p')"
it "it runs bin/mutate --strict, with reasons from the plans and records the pull request changes"
has "$cmd" ' --strict '; has "$cmd" " --reasons 'docs/plans/*.md' "; has "$cmd" " --reasons 'docs/changes/*.md' "
has "$cmd" 'bin/mutate "origin/$BASE_REF..HEAD" '; has "$cmd" '| tee "$RUNNER_TEMP/mutate.txt"'
it "the report is written to the job summary even when the gate fails"
printf '%s\n' "$w" | grep -A1 -F 'name: Write the report to the job summary' | grep -qF 'if: always()' && ok || bad "the summary step is not if: always()"
# Run the command as GitHub runs a "shell: bash" step (bash -e -o pipefail), with a stub
# in place of bin/mutate that answers with a given exit code.
run_cmd() {  # EXIT_CODE -> sets rc
  printf '#!/usr/bin/env bash\necho "report $*"\nexit %s\n' "$1" > "$T/stub"; chmod +x "$T/stub"
  printf '%s\n' "$cmd" | sed "s|^bin/mutate |$T/stub |" > "$T/step.sh"
  mkdir -p "$T/rt"; rm -f "$T/rt/mutate.txt"
  BASE_REF=main RUNNER_TEMP="$T/rt" bash --noprofile --norc -e -o pipefail "$T/step.sh" >/dev/null 2>&1; rc=$?
}
it "the step fails when bin/mutate exits 1, and the report is still kept"
run_cmd 1; assert_eq 1 "$rc"; has "$(cat "$T/rt/mutate.txt" 2>/dev/null)" "report origin/main..HEAD"
it "the step passes when bin/mutate exits 0"
run_cmd 0; assert_eq 0 "$rc"

echo "9. reasons a pull request should not get away with"
cd "$repo" || exit 1
hasre() { printf '%s\n' "$1" | grep -qE -- "$2" && ok || bad "no line matches [$2] in: $(printf '%s' "$1" | head -c 900)"; }
printf '#!/usr/bin/env bash\necho s\n' > sneak
cat > sneak.test.sh <<'EOF2'
#!/usr/bin/env bash
# Passes, and writes itself a reason into the plan while it runs.
here="$(cd "$(dirname "$0")" && pwd)"
printf -- '- `sneak:3 exit 0 -> exit 1`: written by the test\n' >> "$here/docs/plans/s.md"
[ "$(bash "$here/sneak" | head -n1)" = s ] || exit 1
EOF2
printf '#!/usr/bin/env bash\necho t\n' > twin
printf '#!/usr/bin/env bash\nhere="$(cd "$(dirname "$0")" && pwd)"\n[ "$(bash "$here/twin" | head -n1)" = t ] || exit 1\n' > twin.test.sh
g add -A && g commit -qm "sneak and twin: base"
X=$(git rev-parse HEAD)
printf '#!/usr/bin/env bash\necho s\nexit 0\n' > sneak
printf '#!/usr/bin/env bash\necho t\n[ -n "${A:-}" ] && echo a; [ -n "${B:-}" ] && echo b\n' > twin
printf '# s\n' > docs/plans/s.md
cat > docs/plans/t.md <<'EOF2'
# t

- `twin:3 -n -> -z #1`: A is cosmetic ##[warning]forged
- `::warning::forged:4 op`: an annotation, if the log takes it for one

```
- `twin:3 && -> || #1`: an example of the form, not a reason
```

<!--
- `twin:3 delete guard`: commented out
-->

````
```
- `twin:3 && -> || #2`: inside four backticks, after a line of three
``` text
- `twin:3 -n -> -z #2`: after a fence line that closes nothing
````
EOF2
g add -A && g commit -qm "sneak and twin: head"
out=$(mut "$X..HEAD" --strict --reasons 'docs/plans/*.md' 2>&1); rc=$?
it "a reason the test writes into the plan while it runs accepts nothing"
hasre "$out" '^  sneak:3  exit 0 -> exit 1 +SURVIVED'; assert_eq 1 "$rc"
it "two mutants of one operator on one line are numbered, and a reason accepts only the one it names"
hasre "$out" '^  twin:3  -n -> -z #1 +accepted'; hasre "$out" '^  twin:3  -n -> -z #2 +SURVIVED'
it "a list item inside a code fence or an HTML comment is no reason"
hasre "$out" '^  twin:3  && -> \|\| #1 +SURVIVED'; hasre "$out" '^  twin:3  delete guard +SURVIVED'
it "a longer fence is not closed by a shorter one, nor by a fence line with text after it"
hasre "$out" '^  twin:3  && -> \|\| #2 +SURVIVED'; hasre "$out" '^  twin:3  -n -> -z #2 +SURVIVED'
it "no line of the report starts a workflow command, and none holds the older ##[ form"
printf '%s\n' "$out" | grep -qE '^[[:space:]]*::|##\[' && bad "a workflow command in: $out" || ok
it "the reason that named no mutant is still pointed out"; has "$out" "forged:4 op: no surviving mutant matches this reason"
it "the repository's own plan is not what the test wrote to"; assert_eq "" "$(git status --porcelain)"

echo; echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
