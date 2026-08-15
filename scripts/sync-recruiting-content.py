#!/usr/bin/env python3
"""Render the canonical bilingual recruiting Markdown into the public JD pages.

The canonical source `content/recruiting-jobs.md` has a Chinese half followed
by an English half (starting at `# XVI Robotics — Open Positions`), each with
the same five jobs in the same order. Each role page renders both halves as
`lang`-tagged canonical sections; CSS shows the one matching the page language.

The generated sections intentionally preserve the source wording and list
order. Run this script from the repository root after editing the canonical
Markdown.
"""

from __future__ import annotations

import hashlib
import html
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "content/recruiting-jobs.md"
EN_H1 = "# XVI Robotics — Open Positions"

# (Chinese job title, English job title, page slug); order must match the source.
JOBS = [
    (
        "RSI 研究员 / RSI Researcher（Recursive Self-Improvement）",
        "RSI Researcher (Recursive Self-Improvement)",
        "rsi-researcher",
    ),
    (
        "Agent Infra 全栈工程师 / Agent Infra Full-Stack Engineer（MetaBot）",
        "Agent Infra Full-Stack Engineer (MetaBot)",
        "agent-infra",
    ),
    (
        "VLA 全栈研究员 / VLA Full-Stack Researcher",
        "VLA Full-Stack Researcher",
        "vla-researcher",
    ),
    (
        "AI Infra 全栈工程师 / AI Infra Full-Stack Engineer（训练与推理 / Training & Inference）",
        "AI Infra Full-Stack Engineer (Training & Inference)",
        "ai-infra",
    ),
    (
        "人形机器人运控工程师/研究员 / Humanoid Control Engineer/Researcher",
        "Humanoid Control Engineer/Researcher",
        "robot-control",
    ),
    (
        "人形机器人造梦师 / Humanoid Dream Architect（仿真与合成数据）",
        "Humanoid Dream Architect (Simulation & Synthetic Data)",
        "dream-architect",
    ),
]
JOB_SLUGS = {cn: slug for cn, _en, slug in JOBS}
CN_HEADINGS = ("岗位使命", "你将负责", "我们希望你")
EN_HEADINGS = ("Mission", "What You'll Do", "What We're Looking For")


def source_hash() -> str:
    return hashlib.sha256(SOURCE.read_bytes()).hexdigest()


def parse_half(lines: list[str], titles: tuple[str, ...]) -> list[dict[str, object]]:
    """Parse one language half into jobs with their ### sections."""

    jobs: list[dict[str, object]] = []
    current_job: dict[str, object] | None = None
    current_sub: str | None = None

    for raw in lines:
        line = raw.rstrip("\n")
        if line.startswith("## "):
            title = line[3:]
            match = re.match(r"\d+\.\s+(.+)$", title)
            assert match, f"job heading without numbering: {title!r}"
            assert match.group(1) in titles, f"unknown job title: {match.group(1)!r}"
            current_job = {"title": match.group(1), "sections": {}}
            jobs.append(current_job)
            current_sub = None
            continue
        if line.startswith("### "):
            current_sub = line[4:]
            assert current_job is not None, f"subsection outside a job: {line!r}"
            sections = current_job["sections"]
            assert isinstance(sections, dict)
            sections[current_sub] = []
            continue
        if current_job is not None and current_sub is not None:
            sections = current_job["sections"]
            assert isinstance(sections, dict)
            sections[current_sub].append(line)

    assert len(jobs) == len(titles), f"expected {len(titles)} jobs, got {len(jobs)}"
    return jobs


def parse_document(text: str) -> list[dict[str, object]]:
    """Parse the bilingual source into paired CN/EN jobs.

    Returns a list of dicts with slug, cn_title, en_title, cn_sections and
    en_sections, in source order.
    """

    assert text.count(EN_H1) == 1, "expected exactly one English half marker"
    cn_text, en_text = text.split(EN_H1, 1)
    cn_jobs = parse_half(cn_text.splitlines(), tuple(cn for cn, _en, _s in JOBS))
    en_jobs = parse_half(en_text.splitlines(), tuple(en for _cn, en, _s in JOBS))

    paired: list[dict[str, object]] = []
    for (cn_title, en_title, slug), cn_job, en_job in zip(JOBS, cn_jobs, en_jobs):
        assert cn_job["title"] == cn_title
        assert en_job["title"] == en_title
        paired.append(
            {
                "slug": slug,
                "cn_title": cn_title,
                "en_title": en_title,
                "cn_sections": cn_job["sections"],
                "en_sections": en_job["sections"],
            }
        )
    return paired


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


def render_lang_section(title: str, sections: dict[str, object], headings: tuple[str, ...], lang: str, digest: str) -> str:
    chunks = [f'<section class="canonical-jd" lang="{lang}" data-recruiting-source-sha256="{digest}">', f"<h2>{html.escape(title)}</h2>"]
    for heading in headings:
        chunks.append(f"<h3>{html.escape(heading)}</h3>")
        chunks.append(render_lines(sections[heading]))
    chunks.append("</section>")
    return "".join(chunks)


def render_job(job: dict[str, object], digest: str) -> str:
    return render_lang_section(str(job["cn_title"]), job["cn_sections"], CN_HEADINGS, "zh", digest) + render_lang_section(
        str(job["en_title"]), job["en_sections"], EN_HEADINGS, "en", digest
    )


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
    jobs = parse_document(SOURCE.read_text())
    stamp_source_meta(ROOT / "careers.html")
    for job in jobs:
        slug = str(job["slug"])
        inject_once(ROOT / f"careers/{slug}.html", slug, render_job(job, digest))
    print(f"recruiting_source_sha256={digest}")
    print(f"recruiting_pages={1 + len(JOBS)}")


if __name__ == "__main__":
    main()
