"""Separate verified archive prose from wired, graph-reachable chapter candidates."""
from pathlib import Path
import argparse
import json
import hashlib
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
HAN = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\U00020000-\U0002ebef]")
PERSONAL_CHAPTERS = {
    "personal_lorn_01": ("sword", "人物篇 · 屋檐下的球门"),
    "personal_miri_01": ("healer", "人物篇 · 一只船的空位"),
}


def chapter_audit(ids, text_seen, errors, retained_facts=()):
    index = json.loads((ROOT / "data/campaign.json").read_text(encoding="utf-8"))
    evidence_path = ROOT / "docs/narrative-native-ui.json"
    evidence = json.loads(evidence_path.read_text(encoding="utf-8")) if evidence_path.exists() else {}
    rendered_sources = evidence.get("chapter_sha256", {}).copy() if evidence.get("passed") is True else {}
    for later_path in sorted((ROOT / "docs").glob("narrative-native-ui-v*.json")):
        later = json.loads(later_path.read_text(encoding="utf-8"))
        if later.get("passed") is True:
            rendered_sources.update(later.get("chapter_sha256", {}))
    reports = []
    # Keep multiplicity while merging histories that no remaining chapter can
    # distinguish. A late chapter otherwise expands millions of equivalent
    # earlier combinations before checking its handful of conditional facts.
    future_conditions = []
    for entry in index["chapters"]:
        source = json.loads((ROOT / entry["path"].removeprefix("res://")).read_text(encoding="utf-8"))
        future_conditions.append(set(retained_facts) | {key for node in source["nodes"].values()
                                  for row in node.get("lines", []) + node.get("options", [])
                                  for key in row.get("when", {})})
    for position in range(len(future_conditions) - 2, -1, -1):
        future_conditions[position] |= future_conditions[position + 1]
    previous_endings = [({}, 1, 0, 0)]
    for chapter_index, entry in enumerate(index["chapters"]):
        path = (ROOT / entry["path"].removeprefix("res://")).resolve()
        if not path.is_relative_to(ROOT):
            raise ValueError("Chapter path is outside project")
        graph = json.loads(path.read_text(encoding="utf-8"))
        native_rendered = rendered_sources.get(entry["id"]) == hashlib.sha256(path.read_text(encoding="utf-8").encode("utf-8")).hexdigest()
        nodes, strings = graph["nodes"], graph["strings"]
        body = {line["id"] for node in nodes.values() if node["type"] == "dialogue" for line in node["lines"]}
        body.update(node["text"] for node in nodes.values() if node["type"] == "end")
        weights = {}
        for line_id in sorted(body):
            if line_id in ids:
                errors.append(f"Duplicate line ID: {line_id}")
            ids.add(line_id)
            normalized = "".join(HAN.findall(strings[line_id]))
            if not normalized:
                errors.append(f"Empty chapter prose: {line_id}")
            if normalized in text_seen:
                errors.append(f"Repeated prose: {line_id} / {text_seen[normalized]}")
                weights[line_id] = 0
            else:
                text_seen[normalized] = line_id
                weights[line_id] = len(normalized)
        routes, reached, read_lines = [], set(), set()
        endings = []

        def matches(when, flags):
            return all(flags[key] == value for key, value in when.items())

        def walk(node_id, flags, lines, chain, weight, prefix_shortest, prefix_longest):
            if node_id in chain:
                raise ValueError(f"Chapter cycle: {node_id}")
            reached.add(node_id)
            node = nodes[node_id]
            chain = chain | {node_id}
            kind = node["type"]
            if kind == "dialogue":
                visible = {line["id"] for line in node["lines"] if matches(line.get("when", {}), flags)}
                read_lines.update(visible)
                walk(node["next"], flags, lines | visible, chain, weight, prefix_shortest, prefix_longest)
            elif kind == "choice":
                available = [o for o in node["options"] if matches(o.get("when", {}), flags)]
                if not available:
                    raise ValueError(f"No available choice: {node_id}")
                for option in available:
                    walk(option["next"], flags | option.get("set", {}), lines, chain, weight, prefix_shortest, prefix_longest)
            elif kind == "battle":
                walk(node["win"], flags | node.get("win_set", {}), lines, chain, weight, prefix_shortest, prefix_longest)
                if "retreat" in node:
                    walk(node["retreat"], flags | node.get("retreat_set", {}), lines, chain, weight, prefix_shortest, prefix_longest)
            elif kind == "end":
                read_lines.add(node["text"])
                length = sum(weights[line] for line in lines | {node["text"]})
                routes.append((length, weight))
                endings.append((flags, weight, prefix_shortest + length, prefix_longest + length))
            else:
                raise ValueError(f"Unknown chapter node: {node_id}")

        incoming = set()
        relevant_keys = future_conditions[chapter_index]
        groups = {}
        for previous, multiplicity, prefix_shortest, prefix_longest in previous_endings:
            inherited = {}
            for key in graph.get("inherits", []):
                if key not in previous or type(previous[key]) is not type(graph["defaults"][key]):
                    raise ValueError(f"Missing or mistyped inherited fact: {entry['id']} / {key}")
                inherited[key] = previous[key]
            for key in graph.get("optional_inherits", []):
                previous_value = previous.get(key, graph["defaults"][key])
                if type(previous_value) is not type(graph["defaults"][key]):
                    raise ValueError(f"Mistyped optional inherited fact: {entry['id']} / {key}")
                inherited[key] = previous_value
            relevant = {key: inherited[key] for key in relevant_keys if key in inherited}
            signature = json.dumps(relevant, sort_keys=True)
            incoming.add(signature)
            if signature in groups:
                facts, occurrences, shortest, longest = groups[signature]
                groups[signature] = (facts, occurrences + multiplicity, min(shortest, prefix_shortest), max(longest, prefix_longest))
            else:
                groups[signature] = (inherited, multiplicity, prefix_shortest, prefix_longest)
        for inherited, multiplicity, prefix_shortest, prefix_longest in groups.values():
            walk(graph["start"], graph["defaults"] | inherited, set(), set(), multiplicity, prefix_shortest, prefix_longest)
        previous_endings = endings
        if read_lines != body:
            errors.append(f"Unreachable chapter body: {sorted(body - read_lines)}")
        if reached != nodes.keys():
            errors.append(f"Unreachable chapter nodes: {sorted(nodes.keys() - reached)}")
        if native_rendered and entry["id"] in ("chapter_17", "chapter_18"):
            status = "Native rendering covers every new body page. Both relay openings have legal-action wins and all three final pages can be reached and reloaded. See the 0.41 validation report for the continuous route."
        elif native_rendered and entry["id"] == "chapter_16":
            status = "All authored pages rendered in native Godot, and two earned prior endings entered this chapter. The new battle has a separate legal-action AI diagnostic; full sixteen-chapter continuous play and human review remain open."
        elif native_rendered and entry["id"] == "chapter_15":
            status = "All authored pages rendered in native Godot. Twelve structural inherited outcomes and two separately earned channel-win endings read and saved both repair choices. No new battle, full campaign route, human editorial acceptance or balance proof."
        elif native_rendered and entry["id"] == "chapter_14":
            status = "All authored pages rendered in native Godot. Two separate earned night-watch saves won the channel battle through legal actions and resumed after a midbattle reload. Human difficulty and broad branch win rates remain unchecked."
        elif native_rendered and entry["id"] == "chapter_13":
            status = "All conditional pages rendered in native Godot. Three separate earned depot-win saves entered the chapter and each reached both night-watch endings, with cross-process save checks. No new tactical battle or human playtest."
        elif native_rendered and entry["id"] == "chapter_12":
            status = "Every conditional page rendered in native Godot. Three earned chapter-eleven saves advanced through real depot battles with legal actions, battle reload and both custody choices represented across plans. Other routes and human balance remain unchecked."
        elif native_rendered and entry["id"] == "chapter_11":
            status = "Every conditional page rendered in Godot. Three actual prior gate-win saves entered and finished this witness chapter; each ending resumed in a separate native process. Earlier battle paths and human play remain unchecked."
        elif native_rendered and entry["id"] == "chapter_10":
            status = "Every conditional page rendered in Godot. A native battle from actual prior ten-win saves reached this chapter end on three plans; other openings and human play remain unchecked."
        elif native_rendered and entry["id"] == "chapter_09":
            status = "Every conditional page rendered in Godot. A ten-battle route reached this chapter; other battle paths and human play remain unchecked."
        elif native_rendered and entry["id"] in ("chapter_07", "chapter_08"):
            status = "Every body page rendered at 1008 by 700 and 130% reading size. Separate runs reached the campaign ending with each escort route and with the mission skipped."
        elif native_rendered:
            status = f"Native page rendering checked in {evidence.get('milestone', 'unknown')}; fixture victories provide all-page access. A later eleven-battle route has separate native evidence."
        else:
            status = "Source differs from native rendering evidence or has not been rendered; native UI check pending."
        reports.append({
            "id": entry["id"], "body_paragraphs": len(body), "all_string_entries": len(strings),
            "authored_unique_characters": sum(weights.values()),
            "graph_reachable_unique_characters": sum(weights[line] for line in read_lines),
            "route_count": sum(weight for _, weight in routes), "shortest_route_characters": min(length for length, _ in routes),
            "incoming_fact_combinations": len(incoming),
            "longest_route_characters": max(length for length, _ in routes), "nodes": len(nodes),
            "native_rendered_source_matches": native_rendered,
            "status": status,
        })
    route_lengths = {
        "shortest_campaign_route_han": min(shortest for _, _, shortest, _ in previous_endings),
        "longest_campaign_route_han": max(longest for _, _, _, longest in previous_endings),
    }
    return reports, route_lengths, previous_endings


def personal_audit(ids, text_seen, errors):
    """Count post-campaign stories separately, seeded only by reachable main endings."""
    path = ROOT / "data/personal_chapters.json"
    if not path.exists():
        raise ValueError("Missing personal chapter index")
    index = json.loads(path.read_text(encoding="utf-8"))
    if index.get("version") != 1 or not index.get("chapters") or index.get("scenarios") != {}:
        raise ValueError("Personal chapter index must register nonempty narrative-only chapters")
    definitions, retained = [], set()
    registered_ids, registered_paths = set(), set()
    main_index = json.loads((ROOT / "data/campaign.json").read_text(encoding="utf-8"))
    main_ids = {entry["id"] for entry in main_index["chapters"]}
    people = {entry["id"] for entry in json.loads((ROOT / "data/narrative/codex.json").read_text(encoding="utf-8"))["entries"] if entry["category"] == "人物"}
    for entry in index["chapters"]:
        chapter_id, resource = entry["id"], entry["path"]
        source = (ROOT / resource.removeprefix("res://")).resolve()
        if (chapter_id not in PERSONAL_CHAPTERS or chapter_id in main_ids or chapter_id in registered_ids
                or resource != f"res://data/narrative/chapters/{chapter_id}.json"
                or not source.is_relative_to(ROOT / "data/narrative/chapters") or resource in registered_paths):
            raise ValueError(f"Invalid or duplicate personal registration: {chapter_id}")
        if (entry.get("character_id") not in people
                or (entry.get("character_id"), entry.get("title")) != PERSONAL_CHAPTERS[chapter_id]):
            raise ValueError(f"Incorrect personal chapter owner or title: {chapter_id}")
        graph = json.loads(source.read_text(encoding="utf-8"))
        if (graph.get("version") != 1 or graph.get("id") != chapter_id or graph.get("title") != entry["title"]
                or entry["character_id"] not in graph.get("speakers", {})):
            raise ValueError(f"Personal source identity mismatch: {chapter_id}")
        frozen = set(graph.get("inherits", []))
        if (frozen != {"camp_company", "harbor_shelter", "covenant"} or len(graph["inherits"]) != len(frozen)
                or graph.get("optional_inherits") or not frozen.issubset(graph["defaults"])):
            raise ValueError(f"Personal source has no valid frozen main facts: {chapter_id}")
        retained |= frozen
        definitions.append((entry, graph, source, frozen))
        registered_ids.add(chapter_id)
        registered_paths.add(resource)
    if registered_ids != PERSONAL_CHAPTERS.keys():
        raise ValueError(f"Missing personal chapters: {sorted(PERSONAL_CHAPTERS.keys() - registered_ids)}")
    orphans = {"res://" + p.relative_to(ROOT).as_posix() for p in (ROOT / "data/narrative/chapters").glob("personal_*.json")} - registered_paths
    if orphans:
        errors.append(f"Unregistered personal chapter sources: {sorted(orphans)}")
    # Do not change or reuse the main-report compression: a fact irrelevant to
    # chapter 18 can still be needed by a personal epilogue (e.g. harbor_shelter).
    # This second traversal preserves those facts and their actual correlations.
    _, _, terminal_states = chapter_audit(set(), {}, [], retained_facts=retained)
    reports = []
    for entry, graph, source, frozen in definitions:
        chapter_id = entry["id"]
        nodes, strings, defaults = graph["nodes"], graph["strings"], graph["defaults"]
        if any(node["type"] not in {"dialogue", "choice", "end"} for node in nodes.values()):
            raise ValueError(f"Personal chapter must contain only narrative choices: {chapter_id}")
        body = {line["id"] for node in nodes.values() if node["type"] == "dialogue" for line in node["lines"]}
        body.update(node["text"] for node in nodes.values() if node["type"] == "end")
        weights = {}
        for line_id in sorted(body):
            if line_id in ids:
                errors.append(f"Duplicate personal body ID: {line_id}")
            ids.add(line_id)
            normalized = "".join(HAN.findall(strings[line_id]))
            if not normalized:
                errors.append(f"Empty personal prose: {line_id}")
            if normalized in text_seen:
                errors.append(f"Repeated personal prose: {line_id} / {text_seen[normalized]}")
                weights[line_id] = 0
            else:
                text_seen[normalized] = line_id
                weights[line_id] = len(normalized)
        contexts = {}
        for flags, _, _, _ in terminal_states:
            frozen_values = {key: flags[key] for key in sorted(frozen)}
            if any(type(frozen_values[key]) is not type(defaults[key]) for key in frozen):
                raise ValueError(f"Mistyped frozen main fact in {chapter_id}")
            contexts[json.dumps(frozen_values, sort_keys=True)] = frozen_values
        reached, read_lines, endings, lengths, choice_routes = set(), set(), set(), [], set()

        def matches(condition, flags):
            if not set(condition).issubset(flags):
                raise ValueError(f"Unknown personal condition fact: {chapter_id}")
            return all(type(flags[key]) is type(value) and flags[key] == value for key, value in condition.items())

        def walk(node_id, flags, lines, chain, choices):
            if node_id in chain:
                raise ValueError(f"Personal chapter cycle: {chapter_id}/{node_id}")
            node = nodes[node_id]
            reached.add(node_id)
            chain = chain | {node_id}
            if node["type"] == "dialogue":
                visible = {line["id"] for line in node["lines"] if matches(line.get("when", {}), flags)}
                read_lines.update(visible)
                walk(node["next"], flags, lines | visible, chain, choices)
            elif node["type"] == "choice":
                available = [option for option in node["options"] if matches(option.get("when", {}), flags)]
                if not available:
                    raise ValueError(f"No available personal choice: {chapter_id}/{node_id}")
                for option in available:
                    updates = option.get("set", {})
                    if set(updates) & frozen:
                        raise ValueError(f"Personal choice rewrites frozen main facts: {chapter_id}/{node_id}")
                    if any(key not in defaults or type(value) is not type(defaults[key]) for key, value in updates.items()):
                        raise ValueError(f"Invalid personal choice facts: {chapter_id}/{node_id}")
                    walk(option["next"], flags | updates, lines, chain, choices + ((node_id, option["id"]),))
            else:
                read_lines.add(node["text"])
                endings.add(node_id)
                lengths.append(sum(weights[line] for line in lines | {node["text"]}))
                choice_routes.add(choices)

        for context in contexts.values():
            walk(graph["start"], defaults | context, set(), set(), ())
        if read_lines != body:
            errors.append(f"Unreachable personal body {chapter_id}: {sorted(body - read_lines)}")
        if reached != nodes.keys():
            errors.append(f"Unreachable personal nodes {chapter_id}: {sorted(nodes.keys() - reached)}")
        reports.append({"id":chapter_id, "character_id":entry["character_id"], "source":entry["path"],
                        "source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),
                        "body_paragraphs":len(body), "all_string_entries":len(strings), "nodes":len(nodes),
                        "authored_unique_characters":sum(weights.values()),
                        "graph_reachable_unique_characters":sum(weights[line] for line in read_lines),
                        "frozen_main_facts":sorted(frozen), "reachable_main_context_count":len(contexts),
                        "reachable_main_contexts":[contexts[key] for key in sorted(contexts)],
                        "context_and_local_route_count":len(lengths), "distinct_local_choice_routes":len(choice_routes),
                        "reachable_ending_nodes":sorted(endings), "shortest_personal_route_han":min(lengths),
                        "longest_personal_route_han":max(lengths),
                        "status":"Graph reachability from main-ending facts only. Unlock UI, runtime save isolation, native rendering and editorial quality require separate evidence."})
    return reports


def audit():
    source = ROOT / "data/narrative/codex.json"
    data = json.loads(source.read_text(encoding="utf-8"))
    errors, ids, text_seen, by_category = [], set(), {}, {}
    if data.get("version") != 1:
        errors.append("Unsupported codex version")
    entries = data.get("entries", [])
    if not entries:
        errors.append("Codex has no entries")
    count = paragraphs = 0
    for entry in entries:
        for field in ("id", "category", "title", "subtitle", "portrait", "summary", "body"):
            if not entry.get(field):
                errors.append(f"{entry.get('id')}: missing {field}")
        if entry["id"] in ids:
            errors.append(f"Duplicate entry ID: {entry['id']}")
        ids.add(entry["id"])
        entry_count = 0
        for paragraph in entry["body"]:
            line_id, text = paragraph["id"], paragraph["text"]
            if line_id in ids:
                errors.append(f"Duplicate line ID: {line_id}")
            ids.add(line_id)
            normalized = "".join(HAN.findall(text))
            if not normalized:
                errors.append(f"Empty Chinese prose: {line_id}")
            if normalized in text_seen:
                errors.append(f"Repeated prose: {line_id} / {text_seen[normalized]}")
                continue
            text_seen[normalized] = line_id
            entry_count += len(normalized)
            paragraphs += 1
        count += entry_count
        category = entry["category"]
        by_category[category] = by_category.get(category, 0) + entry_count
    required_people = {"warden", "pyromancer", "grove", "sword", "spear", "cavalry", "archer", "mage", "healer"}
    if not required_people.issubset({e["id"] for e in entries if e["category"] == "人物"}):
        errors.append("Missing established character profile")
    chapters, route_lengths, _ = chapter_audit(ids, text_seen, errors)
    personal = personal_audit(ids, text_seen, errors)
    candidate = sum(chapter["graph_reachable_unique_characters"] for chapter in chapters)
    rendered = sum(chapter["graph_reachable_unique_characters"] for chapter in chapters if chapter["native_rendered_source_matches"])
    return {
        "scope": "Main campaign graphs and separately readable archive; personal post-campaign chapters are reported separately and excluded from the main campaign lengths and release-target counts. Native source hashes identify rendered main page catalogues.",
        "counting_method": "Counts distinct Han characters in authored body paragraphs, excluding punctuation, summaries, headings, UI, plans and prompts. Equivalent inherited facts retain route multiplicity and the shortest and longest prefixes. Campaign route lengths include chapter endings and exclude the archive.",
        "entries": len(entries), "paragraphs": paragraphs,
        "unique_chinese_characters": count, "by_category": by_category,
        "release_target": 100000, "remaining_to_target": max(0, 100000 - candidate),
        "campaign_only_graph_reachable_han": candidate,
        "target_scope": "Main campaign only, across branches. Excludes the archive and personal chapters. Verify earned text separately in the running game.",
        "chapter_candidates": chapters,
        **route_lengths,
        "authored_total_characters": count + candidate,
        "native_rendered_chapter_characters": rendered,
        "pending_ui_verification_characters": candidate - rendered,
        "personal_chapters": personal,
        "personal_totals": {"chapters":len(personal),
                            "body_paragraphs":sum(chapter["body_paragraphs"] for chapter in personal),
                            "authored_unique_characters":sum(chapter["authored_unique_characters"] for chapter in personal),
                            "graph_reachable_unique_characters":sum(chapter["graph_reachable_unique_characters"] for chapter in personal)},
        "limitations": "Graph enumeration counts authored text after choices, victories, and allowed withdrawals. Separate runtime playthroughs use legal actions to earn campaign endings. Human editorial review, difficulty, and a single route with 100,000 Han characters remain open.",
        "errors": errors,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        report = audit()
    except (OSError, ValueError, KeyError, TypeError) as exc:
        print(f"Narrative audit failed: {exc}", file=sys.stderr)
        raise SystemExit(1)
    rendered = json.dumps(report, ensure_ascii=False, indent=2) + "\n"
    if args.output:
        args.output.write_text(rendered, encoding="utf-8")
    print(rendered)
    raise SystemExit(1 if report["errors"] else 0)
