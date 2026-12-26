"""packs: the steps and graders a skill supplies, found and loaded for `transcripts grade`.

A pack is a folder holding pack.py, which names:

    SKILLS   the skill names it grades; "change" also matches "<plugin>:change"
    GRADER   the grader id written on every row, bumped when a rule changes
    STEPS    the steps it grades, in the order they are shown
    grade(lines, ctx)  ->  (record or None, [(step, verdict, evidence), ...])

ctx carries what the tool knows about the session: `fields` (this plugin's transcript
reader), `root`, `repo`, and for the change skill `record_at_first`, `record_at_last` and
`record_check`.

A pack is code, and it runs with the grader's own access. So it is taken from two places
only: the plugins installed or checked out beside this one (<plugin>/pack and
<plugin>/skills/*/pack), and the folders the owner lists in AGENT_TRANSCRIPTS_PACKS. It is
never taken from the repository a session ran in.
"""
import glob
import importlib.util
import os

ENV = "AGENT_TRANSCRIPTS_PACKS"
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))  # this plugin's folder


class Context:
    def __init__(self, **known):
        self.__dict__.update(known)


def plugin_dirs():
    """The plugins beside this one: in a checkout of the marketplace, or among installed plugins."""
    up = os.path.dirname(ROOT)
    home = os.path.dirname(up)
    if os.path.isfile(os.path.join(home, ".claude-plugin", "marketplace.json")):
        return sorted(glob.glob(os.path.join(up, "*"))) + [home]  # <checkout>/plugins/<plugin>, and the plugin at its root
    return sorted(glob.glob(os.path.join(home, "*", "*")), reverse=True)  # <marketplace>/<plugin>/<version>, newest first


def folders():
    """Every folder to try, the owner's list first; (folder, listed) pairs, each folder once."""
    out = [(p, True) for p in os.environ.get(ENV, "").split(os.pathsep) if p]
    for d in plugin_dirs():
        out += [(p, False) for p in [os.path.join(d, "pack")] + sorted(glob.glob(os.path.join(d, "skills", "*", "pack")))]
    seen, res = set(), []
    for p, listed in out:
        real = os.path.realpath(p)
        if real not in seen and (listed or os.path.isfile(os.path.join(real, "pack.py"))):
            seen.add(real)
            res.append((p, listed))
    return res


def load(folder):
    """The pack in folder; raises ValueError saying what is wrong with it."""
    path = os.path.join(folder, "pack.py")
    if not os.path.isfile(path):
        raise ValueError(f"{folder}: no pack.py")
    try:
        spec = importlib.util.spec_from_file_location("transcripts_pack_" + str(abs(hash(os.path.realpath(path)))), path)
        pack = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(pack)
    except Exception as e:  # whatever the pack's own code raises
        raise ValueError(f"{path}: {type(e).__name__}: {e}")
    for name in ("SKILLS", "STEPS"):
        v = getattr(pack, name, None)
        if not isinstance(v, (list, tuple)) or not v or not all(isinstance(x, str) and x for x in v):
            raise ValueError(f"{path}: {name} is not a list of names")
    if not isinstance(getattr(pack, "GRADER", None), str) or not pack.GRADER:
        raise ValueError(f"{path}: no GRADER id")
    if not callable(getattr(pack, "grade", None)):
        raise ValueError(f"{path}: no grade function")
    pack.FOLDER = folder
    return pack


def found(note):
    """The packs that load; note(message) is told of each that does not."""
    packs = []
    for folder, _ in folders():
        try:
            packs.append(load(folder))
        except ValueError as e:
            note(str(e))
    return packs


def match(packs, entry):
    """(pack, skill) for the first of the session's skills a pack grades, or (None, None)."""
    for sk in (entry or {}).get("skills") or []:
        name = str(sk.get("name") or "")
        for pack in packs:
            if any(name == s or name.endswith(":" + s) for s in pack.SKILLS):
                return pack, sk
    return None, None


def grade(pack, lines, ctx):
    """The pack's verdicts, checked against what it declared; raises ValueError naming the pack."""
    try:
        record, verdicts = pack.grade(lines, ctx)
        verdicts = [(s, v, ev) for s, v, ev in verdicts]
    except (LookupError, OSError, ctx.fields.Unparsable):
        raise  # the session cannot be graded, which the tool already reports
    except Exception as e:  # the pack's own fault
        raise ValueError(f"the pack {pack.FOLDER} failed: {type(e).__name__}: {e}")
    for step, verdict, _ in verdicts:
        if step not in pack.STEPS:
            raise ValueError(f"the pack {pack.FOLDER} graded a step it does not declare: {step}")
    return record, verdicts
