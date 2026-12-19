"""Compare mirrored AI games from two complete benchmark_balance.gd runs.

python tools/compare_skirmishes.py --before v075.json --after map0.json map1.json ...
    --seeds 307,619 --output comparison.json --save-after v076.json
"""
import argparse
import hashlib
import json
from itertools import combinations, permutations
from pathlib import Path
from statistics import median

if __package__:
    from .audit_campaign_tempo import fatigue_finish
else:
    from audit_campaign_tempo import fatigue_finish


MAPS = ("greenwood", "rivergate", "sunspire", "ridgepass", "citadel", "harbor")
HEROES = ("warden", "pyromancer", "grove")
ENDINGS = ("苍蓝军团取得胜利！", "赤曜军团取得胜利！", "双方指挥官同时倒下，平局。")
FIELDS = ("map", "seed", "blue", "red")


def parse_seeds(text):
    parts = text.split(",")
    if any(not p.isascii() or not p.isdecimal() or len(p) > 10 or str(int(p)) != p
           or int(p) > 2147483647 for p in parts) or len(set(parts)) != len(parts):
        raise ValueError("Expected distinct comma-separated seeds from 0 to 2147483647")
    return tuple(map(int, parts))


def check_game(g):
    if not isinstance(g, dict):
        raise ValueError("Expected a game record")
    key = tuple(g.get(k) for k in FIELDS)
    if (g.get("map") not in MAPS or g.get("blue") not in HEROES or g.get("red") not in HEROES
            or g["blue"] == g["red"] or type(g.get("seed")) is not int):
        raise ValueError(f"Invalid match key {key}")
    if (type(g.get("winner")) is not int or g["winner"] not in (0, 1, 2)
            or type(g.get("actions")) is not int or not 1 <= g["actions"] <= 1200
            or type(g.get("turn")) is not int or not 1 <= g["turn"] <= g["actions"] + 1
            or g.get("final_action") not in ("move", "attack", "hero", "unit_skill", "play", "end_turn")):
        raise ValueError(f"Invalid outcome for {key}")
    log = g.get("last_events")
    if (not isinstance(log, list) or len(log) != 3 or not all(isinstance(s, str) and s for s in log)
            or log[-1] != ENDINGS[g["winner"]]):
        raise ValueError(f"Invalid final events for {key}")
    for field in ("skills", "weather"):
        values = g.get(field)
        if (not isinstance(values, list) or len(values) != 2
                or any(type(n) is not int or n < 0 for n in values)):
            raise ValueError(f"Invalid {field} for {key}")
    if sum(g["skills"]) + sum(g["weather"]) > g["actions"]:
        raise ValueError(f"Excess action counts for {key}")
    return key


def load_run(paths, seeds):
    """Validate each side independently so identical omissions cannot pass as a pair."""
    expected = {(m, s, a, b) for m in MAPS for s in seeds for a, b in permutations(HEROES, 2)}
    games = {}
    hashes = []
    details = None
    for path in paths:
        data = path.read_bytes()
        hashes.append(hashlib.sha256(data).hexdigest())
        report = json.loads(data.decode("utf-8-sig"))
        if not isinstance(report, dict) or not isinstance(report.get("games"), list) or not report["games"]:
            raise ValueError(f"Missing games in {path.name}")
        rows = report["games"]
        if report.get("matches", len(rows)) != len(rows):
            raise ValueError(f"Wrong game count in {path.name}")
        # The original 0.75 consolidated report has no 'rules' or top-level 'matches'.
        source = {k: report[k] for k in ("version", "rules", "runtime", "pck_sha256") if k in report}
        if details is not None and source != details:
            raise ValueError(f"Mixed versions or rules in {path.name}")
        details = source
        for g in rows:
            key = check_game(g)
            if key not in expected:
                raise ValueError(f"Unexpected match {key}")
            if key in games:
                raise ValueError(f"Duplicate match {key}")
            games[key] = g
    missing = expected - games.keys()
    if missing:
        raise ValueError(f"Missing {len(missing)} matches, including {min(missing)}")
    return {**details, "input_sha256": sorted(hashes)}, dict(sorted(games.items()))


def summarize(games):
    return {
        "matches": len(games),
        "blue_wins": sum(g["winner"] == 0 for g in games),
        "draws": sum(g["winner"] == 2 for g in games),
        "median_final_turn": median(g["turn"] for g in games),
        "actions": sum(g["actions"] for g in games),
        "turn60_or_later": sum(g["turn"] >= 60 for g in games),
        "fatigue_finish_log": sum(fatigue_finish(g["last_events"]) for g in games),
    }


def hero_stats(games, hero):
    sides = [(g, side) for g in games for side, field in enumerate(("blue", "red")) if g[field] == hero]
    return {
        "games": len(sides),
        "wins": sum(g["winner"] == s for g, s in sides),
        "first_wins": sum(g["winner"] == s == 0 for g, s in sides),
        "second_wins": sum(g["winner"] == s == 1 for g, s in sides),
        "hero_skills": sum(g["skills"][s] for g, s in sides),
        "fatigue_losses": sum(g["winner"] == 1 - s and fatigue_finish(g["last_events"]) for g, s in sides),
    }


def describe(source, games):
    pairs = {}
    for a, b in combinations(HEROES, 2):
        sample = [g for g in games if {g["blue"], g["red"]} == {a, b}]
        pairs[f"{a}_vs_{b}"] = {**summarize(sample), "wins": {h: hero_stats(sample, h)["wins"] for h in (a, b)}}
    return {
        **source, "summary": summarize(games),
        "heroes": {h: hero_stats(games, h) for h in HEROES},
        "maps": {m: summarize([g for g in games if g["map"] == m]) for m in MAPS},
        "pairs": pairs,
    }


def compare(before, after, seeds):
    source_a, old = load_run(before, seeds)
    source_b, new = load_run(after, seeds)
    # Each element uses the same map, seed and ordered pair. Mirrored sides count separately.
    pairs = []
    for key, a in old.items():
        b = new[key]
        pairs.append({
            **dict(zip(FIELDS, key)),
            "winners": [(g["blue"], g["red"], "draw")[g["winner"]] for g in (a, b)],
            "turns": [a["turn"], b["turn"]],
            "fatigue": [fatigue_finish(g["last_events"]) for g in (a, b)],
        })
    result = {
        "scope": "Default balanced decks. AI controls both sides. No human win-rate estimate.",
        "pair_order": ["before", "after"],
        "seeds": list(seeds),
        "fatigue_indicator": "Final three log lines show fatigue damage, a unit down and victory.",
        "before": describe(source_a, list(old.values())),
        "after": describe(source_b, list(new.values())),
        "winner_changed": sum(p["winners"][0] != p["winners"][1] for p in pairs),
        "fatigue_removed": sum(p["fatigue"] == [True, False] for p in pairs),
        "fatigue_added": sum(p["fatigue"] == [False, True] for p in pairs),
        "games": pairs,
    }
    return result, {**result["after"], "games": list(new.values())}


def write(path, data):
    path.write_bytes((json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", nargs="+", type=Path, required=True)
    parser.add_argument("--after", nargs="+", type=Path, required=True)
    parser.add_argument("--seeds", default="307,619")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--save-after", type=Path)
    args = parser.parse_args()
    try:
        inputs = {p.resolve() for p in args.before + args.after}
        outputs = [p.resolve() for p in (args.output, args.save_after) if p]
        if inputs.intersection(outputs) or len(set(outputs)) != len(outputs):
            raise ValueError("Outputs must be distinct from each other and from inputs")
        comparison, merged = compare(args.before, args.after, parse_seeds(args.seeds))
        if args.save_after:
            write(args.save_after, merged)
        write(args.output, comparison)
    except (ValueError, OSError) as exc:
        parser.error(str(exc))
    for phase in ("before", "after"):
        print(phase, comparison[phase]["summary"])
        print("wins", {h: v["wins"] for h, v in comparison[phase]["heroes"].items()})
    print("winner changes", comparison["winner_changed"], "fatigue removed",
          comparison["fatigue_removed"], "fatigue added", comparison["fatigue_added"])
