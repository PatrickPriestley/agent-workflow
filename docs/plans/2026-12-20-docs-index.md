# Docs index: one generated page that lists every doc under docs/

## Goal

A reader can browse the repository's records, plans and design notes from one page on GitHub,
without a wiki or a hosted site. `docs/` holds 27 change records, 6 plans, 2 design notes and
1 other page, and no list of them. The index is generated from the files, so it cannot drift
without CI saying so.

Requested by Patrick Priestley, in chat on 2026-12-20: try the index in this repository first,
index page only, no Pages site.

## Probed facts (2026-12-20, this repository at 493fa8e, Linux, bash 5.2, mawk 1.3.4)

- Verified against the real files: all 27 records under `docs/changes/` start with a `---`
  frontmatter block that has `id`, `tier` and `status`; every record, plan, design note and
  top-level page has a first `# ` heading; none of those headings holds a `|`, and none sits
  inside a code fence before the real title.
- Verified: every record, plan and design note is named `YYYY-MM-DD-<slug>.md`, so the file
  name gives the date and a reverse sort of names is newest first.
- Probed (`gh api repos/PatrickPriestley/agent-workflow/readme/docs?ref=feat/docs-index`):
  GitHub returns `docs/README.md` as the README of `docs/` and renders its four tables.
  The folder page itself was not opened in a browser.
- Probed (CI run 50669319982, job `test (macos-latest)`): the `docs-index` suite and the
  `--check` step pass on macOS.

## Decisions

1. **A generated `docs/README.md`, read on GitHub.** Rejected: a hosted site (GitHub Pages
   from a personal repository is public, and a site needs its own access control), and the
   GitHub wiki (a second repository that anyone can edit with no review).
2. **`bin/docs-index` writes it, and `--check` fails when it is stale.** CI runs `--check`, so
   a pull request that adds a doc without regenerating the index is red. Rejected: a workflow
   that commits the index to `main` itself, which merges without asking (rule 4) and puts
   bot commits between people's.
3. **Records get a table of date, title, tier and status. Every other folder under `docs/`
   gets date and title**, under a heading made from the folder name, so `docs/intent/` and
   `docs/specs/` are listed the day they first appear. Rejected: a fixed list of folders,
   which would hide a new one.
4. **Stable output.** No timestamp, names sorted in the C locale, newest first. Running it
   twice changes nothing. Rejected: ordering by git commit date, which a shallow clone and a
   rename both change.
5. **The title is the first `# ` heading after the frontmatter, or the file name if there is
   none.** A `|` in a title is escaped so the table keeps its columns.
6. **A repository-local command, not installed by `install.sh`.** Rejected: installing it for
   every repository before it has been tried in one.

## Tasks (one pull request)

1. `bin/docs-index.test.sh`, tests: "lists change records newest first with title, tier,
   status and a link", "leaves README.md and TEMPLATE.md out", "lists every other folder under
   its own heading, and pages directly under docs/", "leaves out a folder with no pages",
   "reads tier and status only from the frontmatter", "a record with no frontmatter shows -",
   "a page with no heading is listed by its file name", "escapes | in a title", "running it
   twice changes nothing", "--check passes on a current index and writes nothing", "--check
   fails on a stale or missing index and names the command", "exits 2 without docs/ and on an
   unknown flag", "CI runs the suite and the check".
2. `bin/docs-index`.
3. `docs/README.md`, generated, in a commit of its own.
4. `.github/workflows/test.yml`: the suite and `docs-index --check`. `README.md`: the command.

## How it is checked

`bash bin/docs-index.test.sh` and `bin/mutate` on the branch. Then real use on this
repository: `bin/docs-index` writes the index, `bin/docs-index --check` passes, and after a
record's title is changed by hand `--check` fails and names the command. On GitHub, the
branch's `docs/` folder shows the rendered index.

## Not in this change

Intents and specs carry a `status` of their own. The index lists them by title only.
