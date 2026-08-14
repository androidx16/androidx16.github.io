#!/usr/bin/env python3
"""Render the canonical recruiting Markdown into the public JD pages.

The generated Chinese sections intentionally preserve the source wording and
list order. Run this script from the repository root after editing the
canonical Markdown.
"""

from __future__ import annotations

import hashlib
import html
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "content/recruiting-jobs.md"
JOB_SLUGS = {
    "RSI 研究员（Recursive Self-Improvement）": "rsi-researcher",
    "全栈工程师（Agent Infra / MetaBot）": "agent-infra",
    "VLA 全栈研究员": "vla-researcher",
    "AI Infra 工程师（训练与推理）": "ai-infra",
    "人形机器人运控工程师/研究员": "robot-control",
}


def source_hash() -> str:
    return hashlib.sha256(SOURCE.read_bytes()).hexdigest()


def parse_sections(lines: list[str]) -> tuple[list[str], list[dict[str, object]], dict[str, list[str]]]:
    intro: list[str] = []
    jobs: list[dict[str, object]] = []
    global_sections: dict[str, list[str]] = {}
    current_job: dict[str, object] | None = None
    current_sub: str | None = None
    current_global: str | None = None

    for raw in lines:
        line = raw.rstrip("\n")
        if line.startswith("## "):
            title = line[3:]
            match = re.match(r"\d+\.\s+(.+)$", title)
            if match and match.group(1) in JOB_SLUGS:
                current_job = {"title": match.group(1), "sections": {}}
                jobs.append(current_job)
                current_sub = None
                current_global = None
            else:
                current_job = None
                current_sub = None
                current_global = title
                global_sections[current_global] = []
            continue
        if line.startswith("### "):
            current_sub = line[4:]
            if current_job is not None:
                sections = current_job["sections"]
                assert isinstance(sections, dict)
                sections[current_sub] = []
            current_global = None
            continue
        if current_job is not None and current_sub is not None:
            sections = current_job["sections"]
            assert isinstance(sections, dict)
            sections[current_sub].append(line)
        elif current_global is not None:
            global_sections[current_global].append(line)
        else:
            intro.append(line)

    assert len(jobs) == 5, f"expected five jobs, got {len(jobs)}"
    return intro, jobs, global_sections


def render_lines(lines: list[str]) -> str:
    blocks: list[str] = []
    paragraph: list[str] = []

    def flush() -> None:
        if paragraph:
            text = normalize_markdown_inline(" ".join(item.strip() for item in paragraph))
            blocks.append(f"<p>{html.escape(text)}</p>")
            paragraph.clear()

    list_items: list[str] = []

    def flush_list() -> None:
        if list_items:
            blocks.append("<ul>" + "".join(f"<li>{html.escape(normalize_markdown_inline(item))}</li>" for item in list_items) + "</ul>")
            list_items.clear()

    for line in lines:
        stripped = line.strip()
        if not stripped:
            flush()
            flush_list()
        elif stripped.startswith("- "):
            flush()
            list_items.append(stripped[2:])
        else:
            flush_list()
            paragraph.append(stripped)
    flush()
    flush_list()
    return "".join(blocks)


def normalize_markdown_inline(text: str) -> str:
    """Render Markdown inline-code spans as plain text for HTML output."""

    text = re.sub(r"`([^`\n]+)`", r"\1", text)
    return text.replace("`", "")


def render_job(job: dict[str, object], digest: str) -> str:
    title = str(job["title"])
    sections = job["sections"]
    assert isinstance(sections, dict)
    chunks = [f'<section class="canonical-jd" lang="zh" data-recruiting-source-sha256="{digest}">', f"<h2>{html.escape(title)}</h2>"]
    for heading in ("岗位使命", "你将负责", "我们希望你"):
        chunks.append(f"<h3>{html.escape(heading)}</h3>")
        chunks.append(render_lines(sections[heading]))
    chunks.append("</section>")
    return "".join(chunks)


def stamp_source_meta(page: Path) -> None:
    """Refresh the canonical-source hash stamp without rendering content.

    The careers overview page no longer renders the canonical global
    sections (岗位协作关系 / 我们共同寻找的人 / 申请方式); the designed
    hero, mission and apply CTA cover that copy. The page still carries
    the source-hash stamp so drift in recruiting-jobs.md is detectable.
    """

    source = page.read_text()
    meta = f'<meta name="recruiting-source-sha256" content="{source_hash()}">'
    if 'name="recruiting-source-sha256"' in source:
        source = re.sub(r'<meta name="recruiting-source-sha256" content="[0-9a-f]+">', meta, source, count=1)
    else:
        source = source.replace("</head>", meta + "</head>", 1)
    page.write_text(source)


def inject_once(page: Path, marker: str, replacement: str) -> None:
    source = page.read_text()
    pattern = re.compile(rf"<!-- canonical:{re.escape(marker)}:start -->.*?<!-- canonical:{re.escape(marker)}:end -->", re.S)
    wrapped = f"<!-- canonical:{marker}:start -->{replacement}<!-- canonical:{marker}:end -->"
    if marker != "overview":
        # The role pages previously contained a hand-written English hero and
        # abbreviated Mission/Responsibilities/Qualifications sections before
        # the canonical block. Remove that stale preamble so the visible JD is
        # sourced only from recruiting-jobs.md, with no duplicate or divergent
        # copy left above the generated content.
        canonical_start = source.find(f"<!-- canonical:{marker}:start -->")
        main_start = source.find("<main>")
        if main_start >= 0 and canonical_start > main_start:
            source = source[: main_start + len("<main>")] + source[canonical_start:]
    if pattern.search(source):
        source = pattern.sub(wrapped, source, count=1)
    else:
        source = source.replace("</main>", wrapped + "</main>", 1)
    meta = f'<meta name="recruiting-source-sha256" content="{source_hash()}">'
    if "name=\"recruiting-source-sha256\"" in source:
        source = re.sub(r'<meta name="recruiting-source-sha256" content="[0-9a-f]+">', meta, source, count=1)
    else:
        source = source.replace("</head>", meta + "</head>", 1)
    page.write_text(source)


def main() -> None:
    digest = source_hash()
    lines = SOURCE.read_text().splitlines()
    intro, jobs, global_sections = parse_sections(lines)
    del intro, global_sections  # overview page no longer renders canonical sections
    by_slug = {JOB_SLUGS[str(job["title"])] : job for job in jobs}
    stamp_source_meta(ROOT / "careers.html")
    for slug, job in by_slug.items():
        inject_once(ROOT / f"careers/{slug}.html", slug, render_job(job, digest))
    print(f"recruiting_source_sha256={digest}")
    print("recruiting_pages=6")


if __name__ == "__main__":
    main()
