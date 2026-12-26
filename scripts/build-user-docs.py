#!/usr/bin/env python3
"""Build the Word versions of the user guides from their Markdown.

The Markdown in docs/ is the source; docs/word/*.docx is generated. Edit the
Markdown, then run this again. tests/acp.user-docs.test.sh fails when a Word
file no longer matches its Markdown.

Needs: pandoc, Python with python-docx, and mermaid-cli (mmdc).
Usage: python3 scripts/build-user-docs.py
  MMDC            path to mmdc, when it is not on PATH
  MMDC_PUPPETEER  mermaid-cli browser settings file (its -p option)
"""
import datetime
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

import docx
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor
from docx.text.paragraph import Paragraph

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GUIDES = ["EXECUTIVE-SUMMARY", "QUICK-START", "USER-GUIDE", "TEMPLATES"]
FONT, MONO = "Arial", "Courier New"
BLUE, GREY = RGBColor(0x15, 0x4A, 0x7D), RGBColor(0x55, 0x55, 0x55)
TEXT_WIDTH, MAX_HEIGHT = 17.0, 19.0  # cm, on A4 with 2 cm margins


def element(tag, **attrs):
    el = OxmlElement(tag)
    for key, value in attrs.items():
        el.set(qn("w:" + key), str(value))
    return el


def shade(properties, colour):
    for old in properties.findall(qn("w:shd")):
        properties.remove(old)
    shd = element("w:shd", val="clear", color="auto", fill=colour)
    # in paragraph properties the schema wants shading before spacing and indents
    after = [e for e in properties if e.tag in (qn("w:spacing"), qn("w:ind"), qn("w:contextualSpacing"), qn("w:jc"))]
    if after:
        after[0].addprevious(shd)
    else:
        properties.append(shd)


def draw_charts(text, tmp, name):
    """Replace each mermaid block with a picture sized to fit the page."""
    count = 0

    def one(match):
        nonlocal count
        count += 1
        src = os.path.join(tmp, f"{name}-{count}.mmd")
        png = src[:-3] + "png"
        with open(src, "w", encoding="utf-8") as f:
            f.write(match[1])
        cmd = [os.environ.get("MMDC") or shutil.which("mmdc") or sys.exit("mmdc not found; set MMDC")]
        if os.environ.get("MMDC_PUPPETEER"):
            cmd += ["-p", os.environ["MMDC_PUPPETEER"]]
        subprocess.run(cmd + ["-q", "-i", src, "-o", png, "-s", "3", "-b", "white"], check=True)
        with open(png, "rb") as f:
            head = f.read(24)
        wide, high = int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")
        # 3 px per unit; 40 units per cm keeps the lettering near body size
        scale = min(1 / 120, TEXT_WIDTH / wide, MAX_HEIGHT / high)
        # the heading above the chart is its description
        before = re.sub(r"(?s)```.*?```", "", text[: match.start()])
        title = re.sub(r"^\d+\. ", "", re.findall(r"(?m)^#{2,3} (.*)$", before)[-1])
        return f"![Flowchart: {title}]({png}){{width={wide * scale:.2f}cm}}"

    return re.sub(r"(?s)```mermaid\n(.*?)```", one, text)


def style_document(doc, title):
    section = doc.sections[0]
    section.page_width, section.page_height = Cm(21), Cm(29.7)
    section.left_margin = section.right_margin = section.top_margin = section.bottom_margin = Cm(2)
    section.header_distance = section.footer_distance = Cm(1)
    section.gutter = 0

    def font(style, size, bold=None, colour=None, name=FONT):
        style.font.name, style.font.size = name, Pt(size)
        fonts = style.element.get_or_add_rPr().find(qn("w:rFonts"))
        for key in ("asciiTheme", "hAnsiTheme", "eastAsiaTheme", "cstheme"):
            fonts.attrib.pop(qn("w:" + key), None)
        for key in ("ascii", "hAnsi", "eastAsia", "cs"):
            fonts.set(qn("w:" + key), name)
        if bold is not None:
            style.font.bold, style.font.italic = bold, False
        if colour is not None:
            style.font.color.rgb = colour

    styles = {s.name: s for s in doc.styles}
    font(styles["Normal"], 11)
    for name in ("Body Text", "First Paragraph"):
        styles[name].paragraph_format.space_before = Pt(0)
        styles[name].paragraph_format.space_after = Pt(7)
    for name, size, before, after in (("Title", 24, 0, 10), ("Heading 1", 17, 20, 7), ("Heading 2", 13, 14, 5)):
        font(styles[name], size, True, BLUE)
        fmt = styles[name].paragraph_format
        fmt.space_before, fmt.space_after, fmt.keep_with_next = Pt(before), Pt(after), True
    styles["Title"].paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT
    font(styles["Verbatim Char"], 10, name=MONO)
    # pandoc uses this style without defining it when highlighting is off
    code = styles.get("Source Code") or doc.styles.add_style("Source Code", WD_STYLE_TYPE.PARAGRAPH)
    font(code, 9.5, name=MONO)
    code.paragraph_format.space_after = Pt(9)
    code.paragraph_format.left_indent = code.paragraph_format.right_indent = Cm(0.15)
    shade(code.element.get_or_add_pPr(), "F3F5F7")
    font(styles["Hyperlink"], 11, colour=RGBColor(0x05, 0x63, 0xC1))

    for paragraph in doc.paragraphs:
        if paragraph._p.findall(".//" + qn("w:drawing")):
            paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        if paragraph.style.name in ("Image Caption", "Table Caption"):
            paragraph._p.getparent().remove(paragraph._p)

    footer = section.footer.paragraphs[0]
    footer.text = title + "  |  Page "
    run = footer.add_run()
    for part in (element("w:fldChar", fldCharType="begin"), element("w:instrText"), element("w:fldChar", fldCharType="end")):
        if part.tag == qn("w:instrText"):
            part.text = "PAGE"
        run._r.append(part)
    for run in footer.runs:
        run.font.size, run.font.color.rgb = Pt(8.5), GREY


def style_table(table):
    """Borders, a repeated header row, and columns sized by their text."""
    rows = table.rows
    count = len(table.columns)
    need = []
    for c in range(count):
        cells = [rows[r].cells[c].text for r in range(len(rows))]
        longest_word = max((len(w) for t in cells for w in t.split()), default=1)
        need.append((max(longest_word * 0.23, 1.6), max(sum(map(len, cells)) / len(cells), 6)))
    spare = TEXT_WIDTH - sum(n[0] for n in need)
    if spare < 0:
        widths = [TEXT_WIDTH * n[0] / sum(m[0] for m in need) for n in need]
    else:
        widths = [n[0] + spare * n[1] / sum(m[1] for m in need) for n in need]

    props = table._tbl.tblPr
    for tag in ("w:tblW", "w:tblLayout", "w:tblBorders", "w:tblCellMar"):
        for old in props.findall(qn(tag)):
            props.remove(old)
    props.append(element("w:tblW", type="dxa", w=round(TEXT_WIDTH * 567)))
    borders = element("w:tblBorders")
    for side in ("top", "left", "bottom", "right", "insideH", "insideV"):
        borders.append(element("w:" + side, val="single", sz=4, space=0, color="BFC7D1"))
    props.append(borders)
    props.append(element("w:tblLayout", type="fixed"))
    margins = element("w:tblCellMar")
    for side, size in (("top", 50), ("left", 100), ("bottom", 50), ("right", 100)):
        margins.append(element("w:" + side, w=size, type="dxa"))
    props.append(margins)
    look = props.find(qn("w:tblLook"))  # the schema wants this one last
    if look is not None:
        props.remove(look)
        props.append(look)
    following = table._tbl.getnext()  # leave room between a table and its next line
    if following is not None and following.tag == qn("w:p"):
        Paragraph(following, table._parent).paragraph_format.space_before = Pt(9)
    for grid, width in zip(table._tbl.tblGrid.findall(qn("w:gridCol")), widths):
        grid.set(qn("w:w"), str(round(width * 567)))

    for r, row in enumerate(rows):
        row_props = row._tr.get_or_add_trPr()
        for old in list(row_props):
            row_props.remove(old)
        row_props.append(element("w:cantSplit"))
        if r == 0:
            row_props.append(element("w:tblHeader"))
        group = r > 0 and not any(cell.text.strip() for cell in row.cells[1:])
        for cell, width in zip(row.cells, widths):
            cell.width = Cm(width)
            if r == 0 or group:
                shade(cell._tc.get_or_add_tcPr(), "DCE8F4" if r == 0 else "F3F5F7")
            for paragraph in cell.paragraphs:
                paragraph.paragraph_format.space_before = paragraph.paragraph_format.space_after = Pt(0)
                paragraph.paragraph_format.keep_with_next = r == 0 or group
                for run in paragraph.runs:
                    run.font.size = Pt(9 if run.style.name == "Verbatim Char" else 10)
                    if r == 0:
                        run.font.bold = True


def build(name, tmp):
    source = os.path.join(ROOT, "docs", name + ".md")
    with open(source, "rb") as f:
        raw = f.read()
    text = draw_charts(raw.decode("utf-8"), tmp, name)
    for other in GUIDES:  # links between the guides lead to the Word versions
        text = re.sub(rf"\]\({other}\.md(#[^)]*)?\)", f"]({other}.docx)", text)
    md = os.path.join(tmp, name + ".md")
    with open(md, "w", encoding="utf-8") as f:
        f.write(text)
    out = os.path.join(tmp, name + ".docx")
    subprocess.run(
        ["pandoc", "-f", "gfm+attributes-yaml_metadata_block", "--shift-heading-level-by=-1", "--syntax-highlighting=none", md, "-o", out],
        check=True,
    )

    doc = docx.Document(out)
    title = re.match(r"# (.*)", text)[1]
    style_document(doc, title)
    for table in doc.tables:
        style_table(table)
    # No personal details: these files are public.
    props = doc.core_properties
    props.title, props.author, props.last_modified_by = title, "ACP Enhanced", "ACP Enhanced"
    props.created = props.modified = datetime.datetime(2026, 1, 1)
    props.comments = "source-sha256:" + hashlib.sha256(raw.replace(b"\r\n", b"\n")).hexdigest()
    doc.save(out)

    target = os.path.join(ROOT, "docs", "word", name + ".docx")
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with zipfile.ZipFile(out) as src, zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as dst:
        for item in src.infolist():
            if not item.is_dir():
                dst.writestr(zipfile.ZipInfo(item.filename, (2026, 1, 1, 0, 0, 0)), src.read(item), zipfile.ZIP_DEFLATED)
    print("built", os.path.relpath(target, ROOT))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp_dir:
        for guide in GUIDES:
            build(guide, tmp_dir)
