#!/usr/bin/env python3
"""Fail closed when public recruiting pages drift from canonical Markdown."""

from __future__ import annotations

import hashlib
import re
from html.parser import HTMLParser
from pathlib import Path

import importlib.util

SYNC_PATH = Path(__file__).with_name("sync-recruiting-content.py")
spec = importlib.util.spec_from_file_location("sync_recruiting_content", SYNC_PATH)
assert spec and spec.loader
sync = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sync)
JOB_SLUGS = sync.JOB_SLUGS
SOURCE = sync.SOURCE
parse_sections = sync.parse_sections

ROOT = SOURCE.parents[1]
PAGES = [ROOT / "careers.html"] + [ROOT / f"careers/{slug}.html" for slug in JOB_SLUGS.values()]
EXPECTED_HASH = hashlib.sha256(SOURCE.read_bytes()).hexdigest()


class CanonicalTextParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.depth = 0
        self.text: list[str] = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if attributes.get("data-recruiting-source-sha256") == EXPECTED_HASH:
            self.depth += 1
        elif self.depth:
            self.depth += 1

    def handle_endtag(self, tag):
        if self.depth:
            self.depth -= 1

    def handle_data(self, data):
        if self.depth:
            self.text.append(data)


def source_text(lines: list[str]) -> list[str]:
    values: list[str] = []
    for line in lines:
        line = line.strip()
        if not line or line.startswith("#") or line.startswith("### ") or line.startswith("## "):
            continue
        line = re.sub(r"^-\s+", "", line)
        line = sync.normalize_markdown_inline(line)
        values.append(re.sub(r"\s+", " ", line))
    return values


def page_text(page: Path) -> str:
    parser = CanonicalTextParser()
    parser.feed(page.read_text())
    return re.sub(r"\s+", " ", sync.normalize_markdown_inline(" ".join(parser.text)))


def main() -> None:
    intro, jobs, global_sections = parse_sections(SOURCE.read_text().splitlines())
    all_text = " ".join(source_text(intro))
    for section in ("岗位协作关系", "我们共同寻找的人", "申请方式"):
        all_text += " " + " ".join(source_text(global_sections[section]))
    overview = page_text(ROOT / "careers.html")
    for value in source_text(intro):
        assert value in overview, f"overview missing: {value}"
    for section in ("岗位协作关系", "我们共同寻找的人", "申请方式"):
        for value in source_text(global_sections[section]):
            assert value.replace("`", "") in overview, f"overview missing: {value}"

    for job in jobs:
        slug = JOB_SLUGS[str(job["title"])]
        rendered = page_text(ROOT / f"careers/{slug}.html")
        sections = job["sections"]
        assert isinstance(sections, dict)
        for heading in ("岗位使命", "你将负责", "我们希望你"):
            for value in source_text(sections[heading]):
                assert value in rendered, f"{slug} missing: {value}"

    for page in PAGES:
        markup = page.read_text()
        assert f'name="recruiting-source-sha256" content="{EXPECTED_HASH}"' in markup, page
    print(f"recruiting_source_sha256={EXPECTED_HASH}")
    print("recruiting_canonical_comparison=PASS")
    print("recruiting_pages=6")


if __name__ == "__main__":
    main()
