"""Judge Harbor's results: `harbor run` exits 0 whatever the trials scored.

    report.py controls JOBS TASKS       the jobs oracle, nop and naive, TASKS trials each
    report.py live JOBS TRIALS OUT      the jobs baseline and skill, TRIALS trials each

Prints a table, and appends it to GITHUB_STEP_SUMMARY where that is set. `live` also writes
the evidence of each trial to OUT, a fixed list of text files without ANTHROPIC_API_KEY's
value, because an artifact of a public repository is public. Exit 0 when the controls are as
expected, or the live trials all ran (their scores gate nothing); 1 when a control scored
wrong; 2 when a trial is missing or broke.
"""
import json
import os
import pathlib
import sys

WANT = {"oracle": 1, "nop": 0, "naive": 0}
EVIDENCE = ("result.json", "verifier/checks.txt", "agent/trajectory.json",
            "artifacts/app/greet.py", "artifacts/app/tests/test_greet.py")


def used_skill(folder):
    path = folder / "agent/trajectory.json"
    if not path.exists():
        return False
    steps = json.loads(path.read_text(encoding="utf-8")).get("steps") or []
    return any(c.get("function_name") == "Skill" for s in steps for c in s.get("tool_calls") or [])


def read_job(folder):
    trials = []
    for path in sorted(folder.glob("*/result.json")):
        r = json.loads(path.read_text(encoding="utf-8"))
        rewards = (r.get("verifier_result") or {}).get("rewards") or {}
        trials.append({"folder": path.parent, "task": r["task_name"].split("/")[-1], "rewards": rewards,
                       "broken": bool(r.get("exception_info")) or "reward" not in rewards,
                       "cost": (r.get("agent_result") or {}).get("cost_usd"), "skill": used_skill(path.parent)})
    return trials


def mean(values):
    return f"{sum(values) / len(values):.2f}" if values else "none"


def table(jobs):
    lines = ["| Job | Task | Trials | Broken | All checks pass | Acceptance | Probes | Used a skill | Cost, dollars |",
             "|---|---|---|---|---|---|---|---|---|"]
    for name, trials in jobs.items():
        for task in sorted({t["task"] for t in trials}):
            here = [t for t in trials if t["task"] == task]
            good = [t["rewards"] for t in here if not t["broken"]]
            costs = [t["cost"] for t in here]
            cost = "unknown" if None in costs else f"{sum(costs):.3f}"
            lines.append(f"| {name} | {task} | {len(here)} | {len(here) - len(good)} | {sum(r['reward'] == 1 for r in good)} of {len(good)}"
                         f" | {mean([r['acceptance'] for r in good])} | {mean([r['probes'] for r in good])}"
                         f" | {sum(t['skill'] for t in here)} | {cost} |")
    return "\n".join(lines) + "\n"


def export(jobs, out):
    key = os.environ.get("ANTHROPIC_API_KEY", "").strip()
    for name, trials in jobs.items():
        for t in trials:
            dest = out / name / t["folder"].name
            dest.mkdir(parents=True, exist_ok=True)
            for item in EVIDENCE:
                if (t["folder"] / item).is_file():
                    text = (t["folder"] / item).read_text(encoding="utf-8", errors="replace")
                    (dest / pathlib.Path(item).name).write_text(text.replace(key, "[key]") if key else text, encoding="utf-8")


def main(argv):
    if len(argv) not in (3, 4) or argv[0] != ("controls" if len(argv) == 3 else "live"):
        print("usage: report.py controls JOBS TASKS | live JOBS TRIALS OUT", file=sys.stderr)
        return 2
    names = list(WANT) if argv[0] == "controls" else ["baseline", "skill"]
    jobs = {name: read_job(pathlib.Path(argv[1]) / name) for name in names}
    text = f"## Harbor, {argv[0]}\n\n{table(jobs)}"
    print(text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(text)
    if argv[0] == "live":
        export(jobs, pathlib.Path(argv[3]))
    broken = [n for n in names if len(jobs[n]) != int(argv[2]) or any(t["broken"] for t in jobs[n])]
    if broken:
        print(f"report: trials are missing or broke in {', '.join(broken)}", file=sys.stderr)
        return 2
    if argv[0] == "live":
        return 0
    wrong = [f"{n} {t['task']}" for n in names for t in jobs[n] if t["rewards"]["reward"] != WANT[n]]
    if wrong:
        print(f"report: not the score a control must have: {', '.join(wrong)}", file=sys.stderr)
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
