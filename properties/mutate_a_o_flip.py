"""Properties of bin/mutate, checked with Hegel (https://hegel.dev).

  python3 properties/mutate_a_o_flip.py [PATH-TO-MUTATE]   # needs: pip install hegeltest==0.5.1

mutate's SHELL_SWAPS list flips the old test(1) logical-AND operator to
logical-OR: for any changed shell line that contains a lone " -a " token,
mutate must report a mutant whose code is that line with " -a " swapped for
" -o ", whatever variable names surround it and whatever directory the
script sits in. Each case builds a small git repository, adds a script and a
trivial always-passing test beside it, and reads mutate's --json report for
the mutant codes on that line.

Proposed by Property Scout; held on f25faa2 (15 cases).
"""
import json
import os
import string
import subprocess
import sys
import tempfile

import hegel
from hegel import generators as gs

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The script under test: the first argument, else $MUTATE, else this checkout's.
# Absolute, because each case runs it from a scratch repository.
MUTATE = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else
                         os.environ.get("MUTATE", os.path.join(ROOT, "bin", "mutate")))
ALPHA = string.ascii_lowercase


def git(cwd, *args):
    subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *args], cwd=cwd,
                   check=True, capture_output=True)


def write(d, path, content):
    full = os.path.join(d, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(content)


def mutants_for(path, files_main, files_feature):
    """mutate's --json report entry for `path` on a main..feature range."""
    with tempfile.TemporaryDirectory() as d:
        git(d, "init", "-q", "-b", "main")
        for p, content in files_main.items():
            write(d, p, content)
        git(d, "add", "-A")
        git(d, "commit", "-qm", "base")
        git(d, "checkout", "-qb", "feature")
        for p, content in files_feature.items():
            write(d, p, content)
        git(d, "add", "-A")
        git(d, "commit", "-qm", "change")
        out = subprocess.run(["python3", MUTATE, "main..feature", "--json"], cwd=d,
                             capture_output=True, text=True)
        report = json.loads(out.stdout)
        entry = next(e for e in report["files"] if e["file"] == path)
        assert entry["status"] == "mutated", (entry, out.stderr)
        return entry["mutants"]


@hegel.test(test_cases=15)
def test_lone_a_flips_to_o(tc):
    nested = tc.draw(gs.booleans())
    var1 = tc.draw(gs.text(alphabet=ALPHA, min_size=1, max_size=6))
    var2 = tc.draw(gs.text(alphabet=ALPHA, min_size=1, max_size=6))
    path = ("lib/sub/" if nested else "") + "script.sh"
    test_path = path + ".test.sh"
    line = f'  if [ "${var1}" -a "${var2}" ]; then'
    base = "#!/bin/bash\necho original\n"
    feature = f"#!/bin/bash\n{line}\n  echo original\n  fi\n"
    test_content = "#!/bin/bash\nexit 0\n"
    mutants = mutants_for(path, {path: base, test_path: test_content},
                         {path: feature, test_path: test_content})
    expected = line.replace(" -a ", " -o ", 1).strip()
    codes = [m["code"] for m in mutants]
    assert expected in codes, (expected, codes)


if __name__ == "__main__":
    test_lone_a_flips_to_o()
    print("mutate_a_o_flip: properties held")
