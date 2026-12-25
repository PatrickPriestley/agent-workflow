"""Turn the lines of run-checks.sh on standard input into Harbor's reward.json. `reward` is 1
only when every check passes; `acceptance` and `probes` are the share of each that passed."""
import json
import sys

rows = [line.split() for line in sys.stdin if line.strip()]
if not rows:
    sys.exit("score: no check ran")


def share(where):
    passed = [r[3] == "pass" for r in rows if r[0] == where]
    return sum(passed) / len(passed)


print(json.dumps({"reward": int(all(r[3] == "pass" for r in rows)),
                  "acceptance": share("acceptance"), "probes": share("probe")}))
