#!/usr/bin/env bash
# Tests for docs-index: a docs/ tree built in a scratch directory, and the real CI workflow
# read as text (design note docs/plans/2026-12-20-docs-index.md).
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"
DI="$here/docs-index"
TMPROOT="$(mktemp -d)"; trap 'rm -rf "$TMPROOT"' EXIT
pass=0; fail=0; CURRENT=""
it() { CURRENT="$1"; }
ok()  { pass=$((pass+1)); printf '  ok   %s\n' "$CURRENT"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n       %s\n' "$CURRENT" "$1"; }
assert_eq()  { [ "$1" = "$2" ] && ok || bad "expected [$1] got [$2]"; }
has()  { printf '%s' "$1" | grep -qF -- "$2" && ok || bad "missing [$2] in: $(printf '%s' "$1" | head -c 700)"; }
lacks() { printf '%s' "$1" | grep -qF -- "$2" && bad "unexpected [$2] in: $(printf '%s' "$1" | head -c 700)" || ok; }

tree() { T="$TMPROOT/$1"; mkdir -p "$T/docs"; }  # an empty docs/ tree; T is its root
record() {  # record NAME TIER STATUS TITLE: a change record with frontmatter
  mkdir -p "$T/docs/changes"
  printf -- '---\nid: %s\ntier: %s\nstatus: %s\nrequester: someone\napprovers: []\n---\n# %s\n\n## Goal\n\ntext\n' \
    "${1%.md}" "$2" "$3" "$4" > "$T/docs/changes/$1"
}
page() { mkdir -p "$T/docs/$(dirname "$1")"; printf '# %s\n\ntext\n' "$2" > "$T/docs/$1"; }  # page PATH TITLE
run() { out="$(bash "$DI" --root "$T" "$@" 2>&1)"; rc=$?; idx="$(cat "$T/docs/README.md" 2>/dev/null)"; }
line_of() { printf '%s\n' "$idx" | grep -nF -- "$1" | head -n1 | cut -d: -f1; }

it "lists change records newest first with title, tier, status and a link"
tree records
record 2026-11-08-first.md 1 done "The first thing is true"
record 2026-11-17-later.md 2 approved "A later thing is true"
run
assert_eq 0 "$rc"
has "$idx" "## Change records (2)"
has "$idx" "| Date | Record | Tier | Status |"
has "$idx" "| 2026-11-17 | [A later thing is true](changes/2026-11-17-later.md) | 2 | approved |"
has "$idx" "| 2026-11-08 | [The first thing is true](changes/2026-11-08-first.md) | 1 | done |"
lacks "$idx" "## Changes"
newer="$(line_of "2026-11-17-later.md")"; older="$(line_of "2026-11-08-first.md")"
[ -n "$newer" ] && [ -n "$older" ] && [ "$newer" -lt "$older" ] && ok || bad "newest is not first: lines [$newer] [$older]"
it "says how many pages it wrote"
has "$out" "docs-index: wrote docs/README.md (2 pages)"

it "says 1 page, not 1 pages"
tree one
record 2026-11-08-first.md 1 done "The first thing is true"
run
has "$out" "docs-index: wrote docs/README.md (1 page)"

it "leaves README.md and TEMPLATE.md out, in every folder, and never lists the index itself"
tree skip
record 2026-11-08-first.md 1 done "The first thing is true"
page changes/README.md "Change records"; page changes/TEMPLATE.md "the outcome"
page plans/README.md "About plans"; page README.md "Old index"
run
has "$idx" "## Change records (1)"
lacks "$idx" "changes/README.md"; lacks "$idx" "TEMPLATE.md"; lacks "$idx" "plans/README.md"
lacks "$idx" "(README.md)"; lacks "$idx" "## Plans"; lacks "$idx" "## Other pages"

it "lists every other folder under a heading made from its name, with the date from the file name"
tree folders
page plans/2026-11-02-size.md "PR size"; page plans/2026-11-24-probe.md "Probe loop"
page design/2026-11-07-one-record.md "One record"
page intent/0001-test-gate.md "Intent: a gate"
run
has "$idx" "## Plans (2)"; has "$idx" "## Design (1)"; has "$idx" "## Intent (1)"
has "$idx" "| Date | Page |"
has "$idx" "| 2026-11-24 | [Probe loop](plans/2026-11-24-probe.md) |"
has "$idx" "| 2026-11-07 | [One record](design/2026-11-07-one-record.md) |"
it "a page whose name starts with no date shows - for it"
has "$idx" "| - | [Intent: a gate](intent/0001-test-gate.md) |"
it "puts change records first, the other folders in name order, and loose pages last"
tree order
page reusable.md "Reusable workflows"; page plans/2026-11-02-size.md "PR size"
page design/2026-11-07-one-record.md "One record"
record 2026-11-08-first.md 1 done "The first thing is true"
run
a="$(line_of "## Change records")"; b="$(line_of "## Design")"; c="$(line_of "## Plans")"; d="$(line_of "## Other pages (1)")"
[ -n "$a" ] && [ -n "$b" ] && [ -n "$c" ] && [ -n "$d" ] && [ "$a" -lt "$b" ] && [ "$b" -lt "$c" ] && [ "$c" -lt "$d" ] && ok || bad "order is [$a] [$b] [$c] [$d]"
has "$idx" "| - | [Reusable workflows](reusable.md) |"

it "leaves out a folder with no pages, and one that holds no markdown"
tree empty
record 2026-11-08-first.md 1 done "The first thing is true"
mkdir -p "$T/docs/plans" "$T/docs/assets"; printf 'x' > "$T/docs/assets/logo.bin"
run
lacks "$idx" "## Plans"; lacks "$idx" "## Assets"; lacks "$idx" "## Other pages"

it "a docs/ with loose pages and no folder lists the pages and no other heading"
tree loose
page notes.md "Some notes"
run
assert_eq 0 "$rc"; has "$idx" "## Other pages (1)"; has "$idx" "| - | [Some notes](notes.md) |"
assert_eq 1 "$(printf '%s\n' "$idx" | grep -c '^## ')"

it "reads tier and status from the frontmatter only, not from a later line of the record"
tree body
record 2026-11-08-first.md 1 done "The first thing is true"
printf 'tier: 9\nstatus: bogus\n' >> "$T/docs/changes/2026-11-08-first.md"
run
has "$idx" "(changes/2026-11-08-first.md) | 1 | done |"; lacks "$idx" "bogus"

it "a record with no frontmatter shows - for tier and status"
tree bare
page changes/2026-11-09-bare.md "A bare record"
run
has "$idx" "| 2026-11-09 | [A bare record](changes/2026-11-09-bare.md) | - | - |"

it "the title is the first heading after the frontmatter, not a heading-like line inside it"
tree fm
mkdir -p "$T/docs/changes"
printf -- '---\nid: x\n# not the title\ntier: 1\nstatus: open\n---\n\n# The real title\n\n# A second heading\n' > "$T/docs/changes/2026-11-10-fm.md"
run
has "$idx" "[The real title](changes/2026-11-10-fm.md) | 1 | open |"; lacks "$idx" "not the title"; lacks "$idx" "A second heading"

it "a page with no heading is listed by its file name"
tree untitled
mkdir -p "$T/docs/plans"; printf 'no heading here\n' > "$T/docs/plans/2026-11-11-untitled.md"
run
has "$idx" "| 2026-11-11 | [2026-11-11-untitled.md](plans/2026-11-11-untitled.md) |"

it "escapes | in a title, so the table keeps its columns"
tree pipe
page plans/2026-11-12-pipe.md "Either a | or b"
run
has "$idx" '| 2026-11-12 | [Either a \| or b](plans/2026-11-12-pipe.md) |'

it "running it twice changes nothing"
tree twice
record 2026-11-08-first.md 1 done "The first thing is true"; page plans/2026-11-02-size.md "PR size"
run; first="$idx"; run
assert_eq "$first" "$idx"
it "the index says it is generated and names the command"
has "$idx" "# Docs index"; has "$idx" 'Generated by `bin/docs-index`'

it "--check passes on a current index and writes nothing"
run --check
assert_eq 0 "$rc"; assert_eq "$first" "$idx"

it "--check fails on a stale index, names the command, and leaves the file as it was"
record 2026-11-17-later.md 2 approved "A later thing is true"
run --check
assert_eq 1 "$rc"; has "$out" "docs/README.md is out of date: run bin/docs-index and commit the result"
assert_eq "$first" "$idx"

it "--check fails on a missing index and does not create it"
tree missing
record 2026-11-08-first.md 1 done "The first thing is true"
run --check
assert_eq 1 "$rc"; has "$out" "docs/README.md is out of date"
[ ! -e "$T/docs/README.md" ] && ok || bad "--check wrote docs/README.md"

it "a page that cannot be read stops the run: exit 2, the page named, and no index written"
tree unreadable
record 2026-11-08-first.md 1 done "The first thing is true"; page plans/2026-11-02-unreadable.md "Cannot be read"
fake="$TMPROOT/fake-awk"; mkdir -p "$fake"; real_awk="$(command -v awk)"
printf '#!/usr/bin/env bash\nfor a in "$@"; do case "$a" in *unreadable.md) echo "awk: cannot open $a" >&2; exit 2 ;; esac; done\nexec "%s" "$@"\n' "$real_awk" > "$fake/awk"; chmod +x "$fake/awk"
out="$(PATH="$fake:$PATH" bash "$DI" --root "$T" 2>&1)"; rc=$?
assert_eq 2 "$rc"; has "$out" "docs-index: could not read $T/docs/plans/2026-11-02-unreadable.md"
[ ! -e "$T/docs/README.md" ] && ok || bad "an index with a missing row was written"
it "with --check a page that cannot be read is exit 2, not a stale index"
out="$(PATH="$fake:$PATH" bash "$DI" --root "$T" --check 2>&1)"; assert_eq 2 "$?"; lacks "$out" "out of date"

it "exits 2 and says so when the index cannot be written"
tree unwritable
record 2026-11-08-first.md 1 done "The first thing is true"
fake="$TMPROOT/fake-cp"; mkdir -p "$fake"; printf '#!/usr/bin/env bash\necho "cp: cannot create" >&2; exit 1\n' > "$fake/cp"; chmod +x "$fake/cp"
out="$(PATH="$fake:$PATH" bash "$DI" --root "$T" 2>&1)"; rc=$?
assert_eq 2 "$rc"; has "$out" "docs-index: could not write $T/docs/README.md"; lacks "$out" "wrote docs/README.md"

it "exits 2 where there is no docs/ directory, and says which directory it looked in"
mkdir -p "$TMPROOT/nodocs"; T="$TMPROOT/nodocs"
run
assert_eq 2 "$rc"; has "$out" "docs-index: no docs/ directory in $T"
it "exits 2 on an unknown flag, and on --root with no value"
tree flags
run --nope; assert_eq 2 "$rc"; has "$out" "usage: docs-index [--check] [--root DIR]"
out="$(bash "$DI" --root 2>&1)"; assert_eq 2 "$?"; has "$out" "usage: docs-index"

it "without --root it works on the repository it is run in"
r="$TMPROOT/repo"; mkdir -p "$r/docs/plans" "$r/sub"; ( cd "$r" && git init -q -b main ) || exit 1
printf '# In a repo\n' > "$r/docs/plans/2026-11-02-repo.md"
out="$(cd "$r/sub" && bash "$DI" 2>&1)"; assert_eq 0 "$?"
has "$(cat "$r/docs/README.md" 2>/dev/null)" "[In a repo](plans/2026-11-02-repo.md)"
it "without --root and outside a repository it exits 2 and says so"
out="$(cd "$TMPROOT" && GIT_CEILING_DIRECTORIES="$TMPROOT" bash "$DI" 2>&1)"; assert_eq 2 "$?"
has "$out" "docs-index: not inside a git repository (or pass --root DIR)"

it "CI runs this suite, and fails a pull request whose index is stale"
wf="$(grep -v '^ *#' "$root/.github/workflows/test.yml" 2>/dev/null)"
has "$wf" "run: bash bin/docs-index.test.sh"; has "$wf" "run: bash bin/docs-index --check"
it "this repository's own index is current"
out="$(bash "$DI" --root "$root" --check 2>&1)"; assert_eq 0 "$?"
has "$(cat "$root/docs/README.md" 2>/dev/null)" "## Change records ("

# docs-wiki: the same pages as wiki pages (plan docs/plans/2026-12-26-wiki-sync.md). Its tests
# are here, not in a file of their own: a new test file means recompiling the agents'
# allowlists, which this trial is not worth.
DW="$here/docs-wiki"
tree wiki; W="$TMPROOT/wikiout"; mkdir -p "$W/.git"; echo stale > "$W/old-page.md"; echo keep > "$W/.git/config"
record 2026-11-08-first.md 1 done "The first thing is true"
page plans/2026-11-02-plan.md "A plan"; page plans/2026-12-01-newer.md "A newer plan"; page notes.md "Notes"; page changes/TEMPLATE.md "Template"
printf '# Index\n\n[first](changes/2026-11-08-first.md) [dir](plans/) [web](https://example.com/a.md) [top](#index)\n' > "$T/docs/README.md"
printf '# A plan\n\nSee [the record](../changes/2026-11-08-first.md#goal), [the rules](../../AGENT-WORKFLOW.md) and [notes](../notes.md).\n\n```\n[not a link](../notes.md)\n```\n' > "$T/docs/plans/2026-11-02-plan.md"
wiki() { out="$(python3 -B "$DW" "$T/docs" "$W" --repo me/repo 2>&1)"; rc=$?; }
wiki
it "wiki: every page becomes one flat page, the index becomes Home, and a template is left out"
assert_eq 0 "$rc"
assert_eq "Home.md _Footer.md _Sidebar.md changes-2026-11-08-first.md notes.md plans-2026-11-02-plan.md plans-2026-12-01-newer.md" "$(ls -A "$W" | grep -v '^\.git$' | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
it "wiki: a page that is no longer in docs/ is removed, and the clone's .git is left alone"
[ ! -e "$W/old-page.md" ] && [ "$(cat "$W/.git/config")" = keep ] && ok || bad "$(ls -A "$W")"
it "wiki: a link to another page names its wiki page and keeps its anchor"
plan="$(cat "$W/plans-2026-11-02-plan.md")"
has "$plan" "[the record](changes-2026-11-08-first#goal)"; has "$plan" "[notes](notes)"; has "$(cat "$W/Home.md")" "[first](changes-2026-11-08-first)"
it "wiki: a link to anything that is not a page goes to the file in the repository"
has "$plan" "[the rules](https://github.com/me/repo/blob/main/AGENT-WORKFLOW.md)"; has "$(cat "$W/Home.md")" "[dir](https://github.com/me/repo/blob/main/docs/plans)"
it "wiki: a web link, an anchor and text in a code block are left as they are"
has "$(cat "$W/Home.md")" "[web](https://example.com/a.md) [top](#index)"; has "$plan" "[not a link](../notes.md)"
it "wiki: the sidebar lists Home, then each folder newest first by title"
side="$(cat "$W/_Sidebar.md")"
has "$side" "[Home](Home)"; has "$side" "**Plans**"; has "$side" "[The first thing is true](changes-2026-11-08-first)"
a="$(printf '%s\n' "$side" | grep -nF 'A newer plan' | cut -d: -f1)"; b="$(printf '%s\n' "$side" | grep -nF '[A plan]' | cut -d: -f1)"
[ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ] && ok || bad "newer=$a older=$b"
it "wiki: the footer says the pages are generated, and running twice changes nothing"
has "$(cat "$W/_Footer.md")" "Generated from"; has "$(cat "$W/_Footer.md")" "https://github.com/me/repo/tree/main/docs"
before="$(cd "$W" && cat ./*.md | cksum)"; wiki; assert_eq "$before" "$(cd "$W" && cat ./*.md | cksum)"
it "wiki: the sidebar shows a folder's own page and its five newest, then says how many there are and links to Home"
tree many; W3="$TMPROOT/wiki3"; mkdir -p "$W3"
for n in 1 2 3 4 5 6 7; do page "plans/2026-11-0$n-p.md" "Plan $n"; done; page plans/README.md "About plans"; page design/2026-11-01-d.md "A design"
printf '# Docs index\n\nGenerated by `bin/docs-index`. Do not edit this page: run `bin/docs-index` and commit the result.\n\n## Plans (7)\n' > "$T/docs/README.md"
python3 -B "$DW" "$T/docs" "$W3" --repo me/repo > /dev/null 2>&1; side="$(cat "$W3/_Sidebar.md")"
has "$side" "[About plans](plans)"; has "$side" "[Plan 7]"; has "$side" "[Plan 3]"; lacks "$side" "[Plan 2]"; lacks "$side" "[Plan 1]"
has "$side" "- [All 7, on Home](Home)"
it "wiki: a folder with five pages or fewer is listed whole, with no count"
has "$side" "[A design](design-2026-11-01-d)"; assert_eq 1 "$(printf '%s\n' "$side" | grep -c 'on Home')"
it "wiki: every page is still written, whatever the sidebar shows"
[ -f "$W3/plans-2026-11-01-p.md" ] && ok || bad "$(ls "$W3")"
it "wiki: Home drops the index's note on how to regenerate it, which the footer replaces, and keeps the rest"
home="$(cat "$W3/Home.md")"; lacks "$home" "Do not edit this page"; has "$home" "# Docs index"; has "$home" "## Plans (7)"
assert_eq 0 "$(printf '%s\n' "$home" | grep -c '^$' | awk '{print ($1>2)}')"

it "wiki: two pages that would share a name are an error, and nothing is written"
tree clash; page a/b.md "One"; page a-b.md "Two"; W2="$TMPROOT/wiki2"; mkdir -p "$W2"
out="$(python3 -B "$DW" "$T/docs" "$W2" --repo me/repo 2>&1)"; assert_eq 2 "$?"; has "$out" "docs-wiki: two pages would be named a-b"
assert_eq "" "$(ls -A "$W2")"
it "wiki: wrong arguments exit 2 with the usage"
out="$(python3 -B "$DW" "$T/docs" 2>&1)"; assert_eq 2 "$?"; has "$out" "usage: docs-wiki DOCS DEST --repo OWNER/NAME"
it "wiki: the workflow syncs on a push to main and by hand, with write access and nothing more"
ww="$(grep -v '^ *#' "$root/.github/workflows/docs-wiki.yml" 2>/dev/null)"
has "$ww" "    branches: [main]"; has "$ww" "  workflow_dispatch:"; has "$ww" "  contents: write"; lacks "$ww" "pull_request"
has "$ww" 'python3 -B bin/docs-wiki docs "$RUNNER_TEMP/wiki" --repo "$GITHUB_REPOSITORY"'
has "$ww" '${GITHUB_REPOSITORY}.wiki.git'; has "$ww" "::error::"

printf 'passed=%d failed=%d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
