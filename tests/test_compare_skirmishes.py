import json
import sys
import unittest
from itertools import permutations
from pathlib import Path
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.compare_skirmishes import ENDINGS, HEROES, MAPS, compare, load_run, parse_seeds, write


class SkirmishComparison(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.seeds = (307, 619)
        self.games = [
            dict(map=m, seed=s, blue=a, red=b, winner=0, turn=24, actions=90, skills=[1, 2],
                 weather=[0, 1], final_action="attack", last_events=["攻击。", "指挥官倒下了。", ENDINGS[0]])
            for m in MAPS for s in self.seeds for a, b in permutations(HEROES, 2)
        ]
        self.before = self.root / "old.json"
        write(self.before, {"version": "0.75.0-dev", "games": self.games})

    def shards(self):
        result = []
        for m in MAPS:
            rows = [g for g in reversed(self.games) if g["map"] == m]
            path = self.root / f"{m}.json"
            write(path, {"version": "next", "rules": "a", "matches": len(rows), "games": rows})
            result.append(path)
        return result

    def test_pair_by_identity_and_round_trip(self):
        a, b, c = self.games[:3]
        a.update(winner=1, turn=60, final_action="end_turn",
                 last_events=["受到 1 点疲劳伤害。", "指挥官倒下了。", ENDINGS[1]])
        b["last_events"] = ["受到 1 点疲劳伤害。", "攻击。", ENDINGS[0]]
        c.update(winner=2, last_events=["甲倒下了。", "乙倒下了。", ENDINGS[2]])
        shards = self.shards()
        result, merged = compare([self.before], shards, self.seeds)
        self.assertEqual(result["winner_changed"], 2)
        self.assertEqual(result["fatigue_added"], 1)
        self.assertEqual(merged["summary"]["draws"], 1)
        self.assertEqual(merged["maps"][a["map"]]["turn60_or_later"], 1)
        matchup = merged["pairs"]["warden_vs_pyromancer"]
        self.assertEqual(matchup["draws"], 1)
        self.assertEqual(matchup["wins"], {"warden": 11, "pyromancer": 12})
        self.assertEqual(merged["heroes"]["warden"]["fatigue_losses"], 1)
        self.assertEqual(merged["heroes"]["grove"]["hero_skills"], 72)
        self.assertEqual(len(result["games"]), 72)
        self.assertEqual(sum(p["turns"] == [24, 60] for p in result["games"]), 1)
        path = self.root / "merged.json"
        write(path, merged)
        self.assertEqual(compare([path], shards[::-1], self.seeds)[0]["winner_changed"], 0)
        self.assertEqual(compare([path], [self.before], self.seeds)[0]["fatigue_removed"], 1)

    def test_missing_and_duplicate_shards_and_seeds(self):
        files = self.shards()
        with self.assertRaisesRegex(ValueError, "Missing"):
            compare(files[:-1], files[:-1], self.seeds)
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            load_run(files + files[:1], self.seeds)
        with self.assertRaisesRegex(ValueError, "Unexpected"):
            load_run(files, (307,))
        report = json.loads(files[0].read_bytes())
        write(files[0], {**report, "rules": "b"})
        with self.assertRaisesRegex(ValueError, "Mixed"):
            load_run(files, self.seeds)
        write(files[0], {**report, "games": report["games"][1:]})
        with self.assertRaisesRegex(ValueError, "Wrong game count"):
            load_run(files, self.seeds)

    def test_corrupt_game(self):
        for key, value in (("map", "unknown"), ("seed", True), ("red", "warden"), ("winner", False),
                           ("winner", -1), ("winner", 1), ("last_events", []), ("turn", 0),
                           ("actions", 1201), ("skills", [1, -2]), ("weather", [92, 1]),
                           ("final_action", "skip")):
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                row = {**self.games[0], key: value}
                write(self.before, {"games": [row, *self.games[1:]]})
                load_run([self.before], self.seeds)

    def test_seed_format(self):
        self.assertEqual(parse_seeds("0,307,2147483647"), (0, 307, 2147483647))
        for text in ("307,307", "307,", "-1", "2147483648", "0307", "one"):
            with self.subTest(text=text), self.assertRaises(ValueError):
                parse_seeds(text)


if __name__ == "__main__":
    unittest.main()
