"""Judge Harbor's results: `harbor run` exits 0 whatever the trials scored.

    report.py controls JOBS TASKS       the jobs oracle, nop and naive, TASKS trials each
    report.py live JOBS TRIALS OUT ARM...    one job for each ARM, TRIALS trials each
    report.py gate JOBS TRIALS OUT ARM...    the same, and the scores gate

Prints a table, and one of the checks that failed, and appends both to GITHUB_STEP_SUMMARY where that is set. `live` also writes
the evidence of each trial to OUT, a fixed list of text files without ANTHROPIC_API_KEY's
value, because an artifact of a public repository is public. Exit 0 when the controls are as
expected, or the live trials all ran (with `live` their scores gate nothing); 1 when a control
scored wrong, or with `gate` when an arm passes fewer trials of a task than the first ARM, which
is Claude Code as it comes; 2 when a trial is missing or broke.
"""
import collections
import datetime
import json
import os
import pathlib
import sys

WANT = {"oracle": 1, "nop": 0, "naive": 0}
EVIDENCE = ("result.json", "verifier/checks.txt", "verifier/work.patch", "agent/trajectory.json")


def used_skills(folder):
    path = folder / "agent/trajectory.json"
    steps = json.loads(path.read_text(encoding="utf-8")).get("steps") or [] if path.exists() else []
    return {str((c.get("arguments") or {}).get("skill")) for s in steps for c in s.get("tool_calls") or []
            if c.get("function_name") == "Skill"}


def failed_checks(folder):
    path = folder / "verifier/checks.txt"
    lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []
    return [line.split()[2] for line in lines if line.endswith(" fail")]


def seconds(result):
    """How long the agent worked: not the image, the install or the checks."""
    times = result.get("agent_execution") or {}
    if not times.get("started_at") or not times.get("finished_at"):
        return None
    start, end = (datetime.datetime.fromisoformat(times[k].replace("Z", "+00:00")) for k in ("started_at", "finished_at"))
    return (end - start).total_seconds()


def read_job(folder):
    trials = []
    for path in sorted(folder.glob("*/result.json")):
        r = json.loads(path.read_text(encoding="utf-8"))
        rewards = (r.get("verifier_result") or {}).get("rewards") or {}
        trials.append({"folder": path.parent, "task": r["task_name"].split("/")[-1], "rewards": rewards,
                       "broken": bool(r.get("exception_info")) or "reward" not in rewards,
                       "cost": (r.get("agent_result") or {}).get("cost_usd"), "skills": used_skills(path.parent),
                       "failed": failed_checks(path.parent), "seconds": seconds(r)})
    return trials


def counted(names):
    return ", ".join(f"{n} ({c})" for n, c in sorted(collections.Counter(names).items())) or "none"


def mean(values):
    return f"{sum(values) / len(values):.2f}" if values else "none"


def table(jobs):
    lines = ["| Job | Task | Trials | Broken | All checks pass | Acceptance | Probes | Seconds | Skills used | Cost, dollars |",
             "|---|---|---|---|---|---|---|---|---|---|"]
    for name, trials in jobs.items():
        for task in sorted({t["task"] for t in trials}):
            here = [t for t in trials if t["task"] == task]
            good = [t["rewards"] for t in here if not t["broken"]]
            costs = [t["cost"] for t in here]
            took = [t["seconds"] for t in here]
            time = "unknown" if None in took else f"{sum(took) / len(took):.0f}"
            cost = "unknown" if None in costs else f"{sum(costs):.3f}"
            lines.append(f"| {name} | {task} | {len(here)} | {len(here) - len(good)} | {sum(r['reward'] == 1 for r in good)} of {len(good)}"
                         f" | {mean([r['acceptance'] for r in good])} | {mean([r['probes'] for r in good])}"
                         f" | {time} | {counted(s for t in here for s in t['skills'])} | {cost} |")
    return "\n".join(lines) + "\n"


def passed(trials, task):
    return sum(t["rewards"]["reward"] == 1 for t in trials if t["task"] == task)


def passes(trials, task):
    return f"{passed(trials, task)} of {sum(t['task'] == task for t in trials)}"


def failures(jobs):
    lines = ["| Job | Task | Checks that failed, and in how many trials |", "|---|---|---|"]
    for name, trials in jobs.items():
        for task in sorted({t["task"] for t in trials}):
            lines.append(f"| {name} | {task} | {counted(c for t in trials if t['task'] == task for c in t['failed'])} |")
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
    if not (argv[:1] == ["controls"] and len(argv) == 3 or argv[0] in ("live", "gate") and len(argv) > 4):
        print("usage: report.py controls JOBS TASKS | live|gate JOBS TRIALS OUT ARM...", file=sys.stderr)
        return 2
    names = list(WANT) if argv[0] == "controls" else argv[4:]
    jobs = {name: read_job(pathlib.Path(argv[1]) / name) for name in names}
    live = argv[0] != "controls"
    text = f"## Harbor, {'live' if live else 'controls'}\n\n{table(jobs)}"
    if live:
        text += "\n" + failures(jobs)
    print(text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(text)
    if live:
        export(jobs, pathlib.Path(argv[3]))
    broken = [n for n in names if len(jobs[n]) != int(argv[2]) or any(t["broken"] for t in jobs[n])]
    if broken:
        print(f"report: trials are missing or broke in {', '.join(broken)}", file=sys.stderr)
        return 2
    if argv[0] == "live":
        return 0
    if argv[0] == "gate":
        worse = [f"{n} passes {passes(jobs[n], task)} on {task}, {names[0]} {passes(jobs[names[0]], task)}"
                 for n in names[1:] for task in sorted({t["task"] for t in jobs[names[0]]})
                 if passed(jobs[n], task) < passed(jobs[names[0]], task)]
        for line in worse:
            print(f"report: {line}", file=sys.stderr)
        return 1 if worse else 0
    wrong = [f"{n} {t['task']}" for n in names for t in jobs[n] if t["rewards"]["reward"] != WANT[n]]
    if wrong:
        print(f"report: not the score a control must have: {', '.join(wrong)}", file=sys.stderr)
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
