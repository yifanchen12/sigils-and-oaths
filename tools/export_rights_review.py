"""Turn an audited release inventory into an unsigned, filterable review sheet."""
import argparse
import csv
import hashlib
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REVIEW = {
    "pre-generated illustration": ("预生成插画", "逐图复核生成记录、参考素材权利、商业使用条件及内容披露"),
    "Blender render with project materials": ("三维渲染", "复核模型、贴图和材质来源，核对渲染成品"),
    "fixed narrative text, development-time AI assistance disclosed": ("固定叙事", "逐章复核文本来源、编辑记录与开发阶段 AI 披露"),
    "project game data": ("游戏数据", "核对正文、引用和数据来源"),
    "project-drawn lantern icon": ("项目图标", "核对图标源稿及导出版本"),
    "licensed recording, Kevin MacLeod, CC BY 4.0": ("音乐录音", "逐曲检查来源、许可版本、署名、改动说明与包内副本"),
    "music attribution and recording sources": ("音乐署名", "核对曲目、作者、链接与实际发行文件"),
    "synthesized sound effect": ("合成音效", "核对生成脚本及是否使用外部采样"),
    "licensed font, Adobe Source Han Serif, SIL OFL 1.1": ("字体", "核对字体版本、是否修改及再分发条件"),
    "font copyright and SIL OFL 1.1 notice": ("字体许可", "检查包内许可全文与版权声明"),
}
COLUMNS = ["类别", "核验状态", "需人工确认", "源文件", "记录编号", "依据文件", "包内路径",
           "源文件 SHA256", "包内 SHA256", "版本", "构建提交", "核验人", "核验日期", "备注"]


def source(path):
    location = (ROOT / path).resolve()
    if not location.is_relative_to(ROOT) or not location.is_file():
        raise ValueError(f"Missing local source or evidence: {path}")
    return location


def rows(data):
    records = data["resources"]
    if Counter(r["method"] for r in records) != data["counts"]:
        raise ValueError("Inventory counts disagree")
    seen = set()
    for r in records:
        name = r["source"]
        category, task = REVIEW[r["method"]]
        if name in seen or not r["packed"] or not r["evidence"]:
            raise ValueError(f"Duplicate or incomplete record: {name}")
        seen.add(name)
        with source(name).open("rb") as f:
            if hashlib.file_digest(f, "sha256").hexdigest() != r["source_sha256"]:
                raise ValueError(f"Source changed since audit: {name}")
        for evidence in r["evidence"]:
            source(evidence)
        row = [category, "待核对", task, name, r.get("record_id", ""), " | ".join(r["evidence"]),
               " | ".join(p["path"] for p in r["packed"]), r["source_sha256"],
               " | ".join(p["sha256"] for p in r["packed"]), data["version"], data["commit"], "", "", ""]
        if any(str(value).lstrip().startswith(("=", "+", "-", "@")) for value in row):
            raise ValueError("Unsafe spreadsheet cell")
        yield row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    data = json.loads(args.inventory.read_text(encoding="utf-8-sig"))
    records = list(rows(data))
    # Never replace an annotated copy with a blank review.
    with args.output.open("x", newline="", encoding="utf-8-sig") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(COLUMNS)
        writer.writerows(records)
    print(f"{len(records)} records awaiting human review")


if __name__ == "__main__":
    main()
