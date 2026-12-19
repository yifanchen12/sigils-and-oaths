"""Summarize replayed standard campaigns, counting shared battles only once."""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
from statistics import median


def fatigue_finish(log):
    # An objective timeout or capture can follow a non-lethal fatigue hit.
    return (len(log) >= 3 and "点疲劳伤害。" in log[-3]
            and log[-2].endswith("倒下了。") and log[-1].endswith("取得胜利！"))


def summarize(games):
    return {
        "battles": len(games),
        "median_last_turn": median(g["turn"] for g in games),
        "turn_60_or_later": sum(g["turn"] >= 60 for g in games),
        "fatigue_finish_log": sum(fatigue_finish(g["final"]["log"]) for g in games),
        "player_losses": sum(g["winner"] == 1 for g in games),
    }


def audit(files):
    sources = {}
    all_games = []
    distinct = {}
    for path in files:
        data = path.read_bytes()
        run = json.loads(data.decode("utf-8-sig"))
        if (run["difficulty"] != "standard" or run["failures"] or not run["reached_authored_end"]
                or run["stop"] != "authored_end" or not run["games"]
                or run["chapters_entered"] != [f"chapter_{i:02}" for i in range(1, 19)]):
            raise ValueError(f"Expected a finished standard campaign in {path.name}")
        ending = run["progress"]["story"]["flags"]["covenant"]
        if ending in sources:
            raise ValueError(f"Duplicate campaign ending {ending}")
        sources[ending] = hashlib.sha256(data).hexdigest()
        for g in run["games"]:
            if (not g["trace"] or len(g["trace"]) != g["actions"] or g["winner"] not in (0, 1)
                    or g["winner"] != g["final"]["winner"] or g["turn"] != g["final"]["turn"]):
                raise ValueError(f"Inconsistent battle in {path.name}, {g['scenario']}")
            key = json.dumps([g["scenario"], g["initial_after_opening"], g["trace"]], sort_keys=True)
            prior = distinct.setdefault(key, g)
            if prior["final"] != g["final"]:
                raise ValueError(f"Conflicting outcomes for {g['scenario']}")
            all_games.append(g)
    if set(sources) != {"hold", "joint", "split"}:
        raise ValueError("Supply one complete report for each covenant")
    by_scenario = defaultdict(list)
    for g in distinct.values():
        by_scenario[g["scenario"]].append(g)
    return {
        "scope": "Scripted standard play with retries. No player population or playtime estimate.",
        "identity": "Scenario, complete state after opening and ordered trace. Same identity requires identical final state.",
        "fatigue_indicator": "Chinese event log ends with fatigue damage, unit down and victory, in that order. Excludes objective results.",
        "input_sha256_by_ending": sources,
        "raw": summarize(all_games),
        "distinct": summarize(list(distinct.values())),
        "distinct_by_scenario": {k: summarize(v) for k, v in sorted(by_scenario.items())},
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs=3, type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    result = audit(args.files)
    if args.output:
        args.output.write_bytes((json.dumps(result, ensure_ascii=False, indent=2) + "\n").encode())
    print("All battles", result["raw"])
    print("Distinct battles", result["distinct"])
