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
        self.elements: list[tuple[str, str]] = []
        self.current_tag: str | None = None
        self.current_data: list[str] = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if attributes.get("data-recruiting-source-sha256") == EXPECTED_HASH:
            self.depth += 1
        elif self.depth:
            self.depth += 1
        if self.depth and tag in {"h2", "h3", "p", "li"}:
            self.current_tag = tag
            self.current_data = []

    def handle_endtag(self, tag):
        if self.depth and tag in {"h2", "h3", "p", "li"} and self.current_tag == tag:
            value = re.sub(r"\s+", " ", sync.normalize_markdown_inline(" ".join(self.current_data))).strip()
            self.elements.append((tag, value))
            self.current_tag = None
            self.current_data = []
        if self.depth:
            self.depth -= 1

    def handle_data(self, data):
        if self.depth and self.current_tag:
            self.current_data.append(data)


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


def page_elements(page: Path) -> list[tuple[str, str]]:
    parser = CanonicalTextParser()
    parser.feed(page.read_text())
    return parser.elements


def expected_elements(lines: list[str]) -> list[tuple[str, str]]:
    elements: list[tuple[str, str]] = []
    for line in lines:
        stripped = line.strip()
        if not stripped:
            continue
        if stripped.startswith("- "):
            elements.append(("li", re.sub(r"\s+", " ", sync.normalize_markdown_inline(stripped[2:]))))
        elif not stripped.startswith("#"):
            elements.append(("p", re.sub(r"\s+", " ", sync.normalize_markdown_inline(stripped))))
    return elements


def main() -> None:
    intro, jobs, global_sections = parse_sections(SOURCE.read_text().splitlines())
    overview_expected: list[tuple[str, str]] = [("p", "# XVI Robotics 招聘岗位")]
    overview_expected.extend(expected_elements([line for line in intro if not line.startswith("# ")]))
    for section in ("岗位协作关系", "我们共同寻找的人", "申请方式"):
        overview_expected.append(("h2", section))
        overview_expected.extend(expected_elements(global_sections[section]))
    overview = page_elements(ROOT / "careers.html")
    assert overview == overview_expected, ("overview sequence mismatch", overview, overview_expected)

    for job in jobs:
        slug = JOB_SLUGS[str(job["title"])]
        sections = job["sections"]
        assert isinstance(sections, dict)
        expected: list[tuple[str, str]] = []
        expected.append(("h2", str(job["title"])))
        for heading in ("岗位使命", "你将负责", "我们希望你"):
            expected.append(("h3", heading))
            expected.extend(expected_elements(sections[heading]))
        rendered = page_elements(ROOT / f"careers/{slug}.html")
        assert rendered == expected, (f"{slug} sequence mismatch", rendered, expected)

    for page in PAGES:
        markup = page.read_text()
        assert f'name="recruiting-source-sha256" content="{EXPECTED_HASH}"' in markup, page
    print(f"recruiting_source_sha256={EXPECTED_HASH}")
    print("recruiting_canonical_comparison=PASS")
    print("recruiting_pages=6")


if __name__ == "__main__":
    main()
