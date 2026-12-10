"""Export the project's UML diagrams to PNG (via Kroki) and bundle the essential ones in one PDF.

Modes:
  --essential (default)  the supervisor package (ESSENTIAL below, max 10) →
                         docs/diagrams/exports/NN-name.png + UNI_GUIDE-diagrams.pdf (cover, contents, one page each)
  --all                  every diagram of the project → docs/diagrams/exports/all/NN-name.png (git-ignored, no PDF)

Sources for --all:
  * docs/diagrams/*.puml          (PlantUML; `!include` files are inlined, `skinparam dpi 200` added,
                                   lowered automatically when the image would exceed 4096 px and be cropped)
  * docs/diagrams/*.mmd           (Mermaid)
  * ```mermaid blocks in docs/**/*.md (named after the file and the heading above the block)

Usage (from the project root):
  python -m venv tool/.venv
  tool/.venv/Scripts/pip install -r tool/requirements.txt      # Windows
  tool/.venv/Scripts/python tool/export_diagrams.py [--all] [--no-pdf] [--only REGEX] [--author "Sarah Safi"]

PNG export needs only the standard library; Pillow (white background) and fpdf2 + uharfbuzz (PDF with
Arabic titles) are optional and skipped with a warning when missing.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import io
import re
import sys
import urllib.error
import urllib.request
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
DIAGRAMS = DOCS / "diagrams"
OUT = DIAGRAMS / "exports"
OUT_ALL = OUT / "all"
PDF_NAME = "UNI_GUIDE-diagrams.pdf"
KROKI = "https://kroki.io"
PLANTUML_DPI = 200

# Core package first, in the order the supervisor should read it.
CORE: list[tuple[str, str, str]] = [
    # (source file in docs/diagrams, output name, page title)
    ("use-case-diagram.puml", "use-case", "Use Case Diagram — Overview"),
    ("erd.puml", "erd", "Entity Relationship Diagram (Crow's Foot)"),
    ("class-diagram.puml", "class-diagram", "Class Diagram — Domain & Repository Layer"),
    ("sequence-request.mmd", "seq-one-window-request", "Sequence — Submit & Process a One-Window Request"),
    ("sequence-attendance-qr.mmd", "seq-attendance-qr", "Sequence — QR Attendance"),
    ("sequence-grades.mmd", "seq-grades", "Sequence — Enter, Approve & Publish Grades"),
    ("use-case-student.puml", "use-case-student", "Use Cases — Student"),
    ("use-case-doctor.puml", "use-case-doctor", "Use Cases — Doctor"),
    ("use-case-teaching-assistant.puml", "use-case-teaching-assistant", "Use Cases — Teaching Assistant"),
    ("use-case-admin.puml", "use-case-admin", "Use Cases — Admin (future)"),
    ("erd.mmd", "erd-mermaid", "Entity Relationship Diagram (Mermaid)"),
    ("state-request.mmd", "state-request", "State Machine — One-Window Request"),
]

# The supervisor package: (source in docs/diagrams, output name, page title, short Arabic description).
# Numbered in this order (max 10). Currently the three core diagrams with Arabic labels (docs/diagrams/ar/).
ESSENTIAL: list[tuple[str, str, str, str]] = [
    ("ar/use-case-ar.puml", "use-case", "مخطط حالات الاستخدام (Use Case)",
     "الطالب والدكتور والمعيد والإدارة (مستقبلي) وحالات الاستخدام داخل حدود النظام، مع علاقات include وextend والتعميم."),
    ("ar/erd-ar.puml", "erd", "مخطط الكيانات والعلاقات (ERD)",
     "الكيانات الـ 17 بحقولها ومفاتيحها PK/FK/UK بترميز Crow's Foot، وجداول الربط، والمراجع المنطقية للطلب العام."),
    ("ar/class-diagram-ar.puml", "class-diagram", "مخطط الكلاسات (Class Diagram)",
     "كلاسات المجال وعلاقاتها، ونظام الطلبات العام، وطبقة Repository بتطبيقي Mock وApi."),
]

MERMAID_KINDS = {
    "sequenceDiagram": "seq",
    "stateDiagram": "state",
    "stateDiagram-v2": "state",
    "flowchart": "flow",
    "graph": "flow",
    "erDiagram": "erd",
    "classDiagram": "class",
    "gantt": "gantt",
}


@dataclass
class Diagram:
    kind: str  # "plantuml" | "mermaid"
    name: str  # output stem without number
    title: str  # page title (may be Arabic)
    source: str
    origin: str  # human-readable location, for error messages
    desc: str = ""  # short Arabic description (essential diagrams only)


# --------------------------------------------------------------------------- collection

def inline_includes(text: str, base: Path, depth: int = 0) -> str:
    def repl(m: re.Match) -> str:
        inc = (base / m.group(1).strip()).resolve()
        if depth > 5 or not inc.exists():
            raise FileNotFoundError(f"include not found: {m.group(1)}")
        return inline_includes(inc.read_text(encoding="utf-8"), inc.parent, depth + 1)

    return re.sub(r"^\s*!include\s+(\S+)\s*$", repl, text, flags=re.M)


def prepare_plantuml(path: Path) -> str:
    return inline_includes(path.read_text(encoding="utf-8"), path.parent)


def with_dpi(src: str, dpi: int) -> str:
    """Insert `skinparam dpi` right after @startuml so the whole diagram is rendered at that resolution."""
    return re.sub(r"^(@startuml.*)$", rf"\1\nskinparam dpi {dpi}", src, count=1, flags=re.M)


def ascii_slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def mermaid_kind(src: str) -> str:
    body = re.sub(r"^---\n.*?\n---\n", "", src.lstrip(), flags=re.S)
    for line in body.splitlines():
        line = line.strip()
        if line and not line.startswith("%%"):
            return MERMAID_KINDS.get(line.split()[0], "diagram")
    return "diagram"


def md_mermaid_blocks(md: Path) -> list[Diagram]:
    rel = md.relative_to(DOCS).as_posix()
    stem = md.stem
    heading = ""
    blocks: list[Diagram] = []
    lines = md.read_text(encoding="utf-8").splitlines()
    i = 0
    in_other_fence = False
    while i < len(lines):
        line = lines[i]
        if line.startswith("```") and not in_other_fence and line.strip() == "```mermaid":
            j = i + 1
            while j < len(lines) and not lines[j].startswith("```"):
                j += 1
            src = "\n".join(lines[i + 1 : j]) + "\n"
            kind = mermaid_kind(src)
            sec = re.match(r"^([\d.]+)", heading)
            secnum = ascii_slug(sec.group(1)) if sec else ""
            words = ascii_slug(re.sub(r"^[\d.]+\s*", "", heading))[:40].strip("-")
            parts = [stem.split("-", 1)[-1] if stem[:2].isdigit() else stem, secnum, kind, words]
            name = "-".join(p for p in parts if p)
            title = f"{rel} — {heading}" if heading else rel
            blocks.append(Diagram("mermaid", name, title, src, f"{rel}:{i + 1}"))
            i = j + 1
            continue
        if line.startswith("```"):
            in_other_fence = not in_other_fence
        elif not in_other_fence and line.startswith("#"):
            heading = line.lstrip("#").strip()
        i += 1
    return blocks


def load_file(file: str, name: str, title: str, desc: str = "") -> Diagram | None:
    path = DIAGRAMS / file
    if not path.exists():
        print(f"  ! missing diagram {file}")
        return None
    if path.suffix == ".puml":
        try:
            return Diagram("plantuml", name, title, prepare_plantuml(path), f"diagrams/{file}", desc)
        except FileNotFoundError as e:
            print(f"  ! {file}: {e}")
            return None
    return Diagram("mermaid", name, title, path.read_text(encoding="utf-8"), f"diagrams/{file}", desc)


def collect_essential() -> list[Diagram]:
    assert len(ESSENTIAL) <= 10, "the supervisor package is limited to 10 diagrams"
    return [d for e in ESSENTIAL if (d := load_file(*e))]


def collect() -> list[Diagram]:
    diagrams: list[Diagram] = []
    seen_files: set[str] = set()
    for file, name, title in CORE:
        seen_files.add(file)
        if d := load_file(file, name, title):
            diagrams.append(d)

    # any other diagram files added later
    others = [p for pat in ("*.puml", "*.mmd", "ar/*.puml", "ar/*.mmd") for p in sorted(DIAGRAMS.glob(pat))]
    for path in others:
        if path.relative_to(DIAGRAMS).as_posix() not in seen_files:
            kind = "plantuml" if path.suffix == ".puml" else "mermaid"
            src = prepare_plantuml(path) if kind == "plantuml" else path.read_text(encoding="utf-8")
            diagrams.append(Diagram(kind, path.stem, path.stem, src, f"diagrams/{path.relative_to(DIAGRAMS).as_posix()}"))

    # ```mermaid blocks in the Markdown docs, skipping exact duplicates of a diagram already collected
    seen_src = {hashlib.sha1(norm(d.source).encode()).hexdigest() for d in diagrams}
    md_files = sorted(DOCS.glob("*.md")) + sorted((DOCS / "08-features").glob("*.md"))
    for md in md_files:
        for d in md_mermaid_blocks(md):
            h = hashlib.sha1(norm(d.source).encode()).hexdigest()
            if h in seen_src:
                print(f"  = skip duplicate {d.origin} (same as an exported diagram)")
                continue
            seen_src.add(h)
            diagrams.append(d)
    return diagrams


def norm(src: str) -> str:
    """Compare diagrams ignoring front-matter, comments and blank lines."""
    src = re.sub(r"^---\n.*?\n---\n", "", src.lstrip(), flags=re.S)
    return "\n".join(l.strip() for l in src.splitlines() if l.strip() and not l.strip().startswith("%%"))


# --------------------------------------------------------------------------- rendering

PLANTUML_MAX_PX = 4096  # PlantUML crops anything larger (PLANTUML_LIMIT_SIZE on the Kroki server)


def render(d: Diagram) -> bytes:
    if d.kind != "plantuml":
        return post(d.kind, d.source)
    dpi = PLANTUML_DPI
    while True:
        png = post("plantuml", with_dpi(d.source, dpi))
        w, h = int.from_bytes(png[16:20], "big"), int.from_bytes(png[20:24], "big")
        if max(w, h) < PLANTUML_MAX_PX or dpi <= 72:
            return png
        # the image hit the size limit and was cropped: lower the dpi just enough and render again
        dpi = max(72, int(dpi * (PLANTUML_MAX_PX - 64) / (max(w, h) * 1.15)))
        print(f"    {d.name}: {w}×{h} hits the {PLANTUML_MAX_PX}px limit, retrying at dpi {dpi}")


def post(kind: str, source: str) -> bytes:
    req = urllib.request.Request(
        f"{KROKI}/{kind}/png",
        data=source.encode("utf-8"),
        headers={"Content-Type": "text/plain; charset=utf-8", "User-Agent": "diagram-export-script/1.0"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            return resp.read()
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace").strip()
        raise RuntimeError(f"HTTP {e.code}: {detail[:600]}") from None
    except urllib.error.URLError as e:
        raise RuntimeError(f"network error: {e.reason}") from None


def on_white(png: bytes) -> bytes:
    try:
        from PIL import Image
    except ImportError:
        return png
    img = Image.open(io.BytesIO(png))
    if img.mode in ("RGBA", "LA", "P"):
        img = img.convert("RGBA")
        bg = Image.new("RGB", img.size, "white")
        bg.paste(img, mask=img.split()[-1])
        img = bg
    buf = io.BytesIO()
    img.save(buf, "PNG", optimize=True)
    return buf.getvalue()


# --------------------------------------------------------------------------- PDF

FONT_CANDIDATES = [
    Path("C:/Windows/Fonts/segoeui.ttf"),
    Path("C:/Windows/Fonts/tahoma.ttf"),
    Path("/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf"),
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    Path("/System/Library/Fonts/Supplemental/Arial Unicode.ttf"),
]
FONT_BOLD = [Path("C:/Windows/Fonts/segoeuib.ttf"), Path("C:/Windows/Fonts/tahomabd.ttf")]


def build_pdf(pages: list[tuple[str, str, Path]], author: str, out: Path) -> None:
    """pages = (title, Arabic description, png). Cover, contents page, then one diagram per page."""
    from fpdf import FPDF

    font = next((p for p in FONT_CANDIDATES if p.exists()), None)
    if font is None:
        raise RuntimeError("no Unicode/Arabic TTF font found; edit FONT_CANDIDATES")
    bold = next((p for p in FONT_BOLD if p.exists()), font)

    pdf = FPDF(orientation="L", unit="mm", format="A4")
    pdf.set_auto_page_break(False)
    pdf.add_font("ui", "", str(font))
    pdf.add_font("ui", "B", str(bold))
    try:
        pdf.set_text_shaping(True)  # Arabic letters joined + RTL (needs uharfbuzz)
    except Exception as e:  # noqa: BLE001
        print(f"  ! Arabic text shaping unavailable ({e}); Arabic may render disconnected")
    pdf.set_title("Uni Guide — UML Diagrams")
    pdf.set_author(author)

    W, H = pdf.w, pdf.h
    navy, blue, amber = (0, 43, 74), (0, 68, 112), (245, 166, 35)

    # cover
    pdf.add_page()
    pdf.set_fill_color(*blue)
    pdf.rect(0, 0, W, H * 0.55, "F")
    pdf.set_fill_color(*amber)
    pdf.rect(0, H * 0.55, W, 2.5, "F")
    logo = DIAGRAMS.parent.parent / "assets" / "images" / "faculty_mark_white.png"
    if logo.exists():
        pdf.image(str(logo), x=(W - 40) / 2, y=18, w=40, h=40)
    pdf.set_text_color(255, 255, 255)
    pdf.set_font("ui", "B", 40)
    pdf.set_xy(0, 68)
    pdf.cell(W, 18, "Uni Guide", align="C")
    pdf.set_font("ui", "", 26)
    pdf.set_xy(0, 90)
    pdf.cell(W, 14, "مخططات UML", align="C")
    pdf.set_text_color(*navy)
    pdf.set_font("ui", "", 18)
    pdf.set_xy(0, H * 0.55 + 22)
    pdf.cell(W, 10, author, align="C")
    pdf.set_font("ui", "", 13)
    pdf.set_xy(0, H * 0.55 + 36)
    pdf.cell(W, 8, dt.date.today().strftime("%Y-%m-%d"), align="C")
    pdf.set_xy(0, H * 0.55 + 48)
    pdf.set_text_color(90, 107, 125)
    pdf.set_font("ui", "", 11)
    pdf.cell(W, 7, f"{len(pages)} diagrams", align="C")

    def footer(page_no: int) -> None:
        pdf.set_text_color(138, 155, 173)
        pdf.set_font("ui", "", 8)
        pdf.set_xy(10, H - 7)
        pdf.cell(W - 20, 4, f"Uni Guide — UML Diagrams · {page_no}", align="R")

    # contents (page 2): diagram n is on page n + 2
    pdf.add_page()
    pdf.set_fill_color(*blue)
    pdf.rect(0, 0, W, 22, "F")
    pdf.set_text_color(255, 255, 255)
    pdf.set_font("ui", "B", 18)
    pdf.set_xy(15, 4)
    pdf.cell(W - 30, 14, "Contents", align="L")
    pdf.set_xy(15, 4)
    pdf.cell(W - 30, 14, "الفهرس", align="R")
    y = 32
    row_h = min(18, (H - 45) / max(len(pages), 1))
    for n, (title, desc, _png) in enumerate(pages, 1):
        if n % 2 == 0:
            pdf.set_fill_color(244, 247, 250)
            pdf.rect(12, y - 1.5, W - 24, row_h, "F")
        pdf.set_text_color(*blue)
        pdf.set_font("ui", "B", 12)
        pdf.set_xy(15, y)
        pdf.set_font("ui", "", 11)
        pdf.cell(18, 6, f"ص {n + 2}", align="L")
        pdf.set_text_color(*navy)
        pdf.set_font("ui", "B", 12)
        pdf.cell(W - 63, 6, title, align="R")
        pdf.set_text_color(*blue)
        pdf.cell(18, 6, f"{n:02d}", align="R")
        if desc:
            pdf.set_text_color(90, 107, 125)
            pdf.set_font("ui", "", 9.5)
            pdf.set_xy(33, y + 6.5)
            pdf.cell(W - 63, 5, desc, align="R")
        y += row_h
    footer(2)

    # one diagram per page
    margin, title_h, desc_h = 10, 14, 9
    for n, (title, desc, png) in enumerate(pages, 1):
        pdf.add_page()
        pdf.set_fill_color(*blue)
        pdf.rect(0, 0, W, title_h, "F")
        pdf.set_text_color(255, 255, 255)
        pdf.set_font("ui", "B", 13)
        pdf.set_xy(margin, 2)
        pdf.cell(20, title_h - 4, f"{n:02d}", align="L")
        pdf.set_xy(margin + 20, 2)
        pdf.cell(W - 2 * margin - 20, title_h - 4, title, align="R")
        top = title_h
        if desc:
            pdf.set_fill_color(220, 232, 243)
            pdf.rect(0, title_h, W, desc_h, "F")
            pdf.set_text_color(*navy)
            pdf.set_font("ui", "", 11)
            pdf.set_xy(margin, title_h + 1.5)
            pdf.cell(W - 2 * margin, desc_h - 3, desc, align="R")
            top += desc_h
        box_w, box_h = W - 2 * margin, H - top - 2 * margin - 4
        iw, ih = png_size(png)
        scale = min(box_w / iw, box_h / ih)
        w, h = iw * scale, ih * scale
        pdf.image(str(png), x=(W - w) / 2, y=top + margin + (box_h - h) / 2, w=w, h=h)
        footer(n + 2)
    pdf.output(str(out))


def png_size(path: Path) -> tuple[int, int]:
    head = path.read_bytes()[:24]
    return int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")


# --------------------------------------------------------------------------- main

def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--essential", action="store_true", default=True,
                      help="(default) the supervisor package → exports/ + PDF")
    mode.add_argument("--all", action="store_true", help="every diagram → exports/all/ (no PDF)")
    ap.add_argument("--no-pdf", action="store_true", help="only export PNG files")
    ap.add_argument("--author", default="Sarah Safi")
    ap.add_argument("--only", help="regex on the output name: export just the matching diagrams")
    args = ap.parse_args()

    out_dir = OUT_ALL if args.all else OUT
    out_dir.mkdir(parents=True, exist_ok=True)
    print(f"Collecting {'all' if args.all else 'essential'} diagrams…")
    diagrams = collect() if args.all else collect_essential()
    if args.only:
        diagrams = [d for d in diagrams if re.search(args.only, d.name)]
    print(f"{len(diagrams)} diagrams to export\n")

    if not args.only:
        for old in out_dir.glob("*.png"):
            old.unlink()

    pages: list[tuple[str, str, Path]] = []
    failures: list[tuple[str, str, str]] = []
    for n, d in enumerate(diagrams, 1):
        fname = f"{n:02d}-{d.name}.png"
        try:
            png = on_white(render(d))
        except Exception as e:  # noqa: BLE001 — keep going, report at the end
            failures.append((fname, d.origin, str(e)))
            print(f"  ✗ {fname:<55} {d.origin}")
            continue
        (out_dir / fname).write_bytes(png)
        pages.append((d.title, d.desc, out_dir / fname))
        w, h = png_size(out_dir / fname)
        print(f"  ✓ {fname:<55} {w}×{h}")

    if failures:
        print(f"\n{len(failures)} diagram(s) failed:")
        for fname, origin, err in failures:
            print(f"  - {fname} ({origin}): {err}")

    if not args.all and not args.no_pdf and not args.only and pages:
        try:
            build_pdf(pages, args.author, OUT / PDF_NAME)
            print(f"\nPDF: {(OUT / PDF_NAME).relative_to(ROOT)} ({(OUT / PDF_NAME).stat().st_size / 1024 / 1024:.2f} MB)")
        except ImportError:
            print("\n! fpdf2 not installed — PDF skipped (pip install -r tool/requirements.txt)")

    return 1 if failures else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
