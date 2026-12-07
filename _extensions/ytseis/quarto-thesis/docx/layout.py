"""Generate the Pandoc reference DOCX and finish a rendered thesis book."""

import argparse
from copy import deepcopy
from io import BytesIO
import json
import os
from pathlib import Path
import re
import subprocess
from tempfile import NamedTemporaryFile
from xml.etree import ElementTree as ET
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

HERE = Path(__file__).resolve().parent
W = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
CAPTION_STYLES = {"Caption": "figure", "TableCaption": "table", "ImageCaption": "figure"}
R = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
REL = "http://schemas.openxmlformats.org/package/2006/relationships"
CT = "http://schemas.openxmlformats.org/package/2006/content-types"
ET.register_namespace("", REL)
ET.register_namespace("w", W)
ET.register_namespace("r", R)
ET.register_namespace("m", "http://schemas.openxmlformats.org/officeDocument/2006/math")
ET.register_namespace("wp", "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing")
ET.register_namespace("a", "http://schemas.openxmlformats.org/drawingml/2006/main")
ET.register_namespace("pic", "http://schemas.openxmlformats.org/drawingml/2006/picture")


def w(name):
    return f"{{{W}}}{name}"


def word(name, **attributes):
    return ET.Element(w(name), {w(key): str(value) for key, value in attributes.items()})


# Insert properties in schema order. Word may repair a document with misplaced properties.
PROPERTY_ORDER = {
    "pPr": "pStyle keepNext keepLines pageBreakBefore framePr widowControl numPr "
           "suppressLineNumbers pBdr shd tabs suppressAutoHyphens kinsoku wordWrap "
           "overflowPunct topLinePunct autoSpaceDE autoSpaceDN bidi adjustRightInd "
           "snapToGrid spacing ind contextualSpacing mirrorIndents suppressOverlap jc "
           "textDirection textAlignment textboxTightWrap outlineLvl divId cnfStyle rPr sectPr pPrChange",
    "rPr": "rStyle rFonts b bCs i iCs caps smallCaps strike dstrike outline shadow "
           "emboss imprint noProof snapToGrid vanish webHidden color spacing w kern "
           "position sz szCs highlight u effect bdr shd fitText vertAlign rtl cs em "
           "lang eastAsianLayout specVanish oMath rPrChange",
    "sectPr": "headerReference footerReference footnotePr endnotePr type pgSz pgMar "
              "paperSrc pgBorders lnNumType pgNumType cols formProt vAlign noEndnote "
              "titlePg textDirection bidi rtlGutter docGrid printerSettings sectPrChange",
    "style": "name aliases basedOn next link autoRedefine hidden uiPriority semiHidden "
             "unhideWhenUsed qFormat locked personal personalCompose personalReply "
             "rsid pPr rPr tblPr trPr tcPr tblStylePr",
    "tcPr": "cnfStyle tcW gridSpan hMerge vMerge tcBorders shd noWrap tcMar textDirection "
            "tcFitText vAlign hideMark headers cellIns cellDel cellMerge tcPrChange",
    "tblPr": "tblStyle tblpPr tblOverlap bidiVisual tblStyleRowBandSize tblStyleColBandSize "
             "tblW jc tblCellSpacing tblInd tblBorders shd tblLayout tblCellMar tblLook "
             "tblCaption tblDescription tblPrChange",
}


def put(parent, name, **attributes):
    element = word(name, **attributes)
    existing = parent.find(element.tag)
    if existing is not None:
        index = list(parent).index(existing)
        parent.remove(existing)
    else:
        layout = PROPERTY_ORDER.get(parent.tag.split("}")[-1], "").split()
        order = {tag: i for i, tag in enumerate(layout)}
        index = next((i for i, child in enumerate(parent)
                      if order.get(child.tag.split("}")[-1], -1) > order.get(name, -1)),
                     len(parent))
    parent.insert(index, element)
    return element


def ensure(parent, name):
    element = parent.find(w(name))
    return put(parent, name) if element is None else element


def literal(source, key):
    return re.search(rf"^#let {key} = (.+)$", source, re.MULTILINE)[1]


def twips(value, em=None):
    """Convert an absolute Typst length, or an em length with a known font size."""
    match = re.fullmatch(r"\s*(-?[0-9]+(?:\.[0-9]+)?)\s*(pt|cm|mm|in|em)\s*", str(value))
    if match:
        unit = match[2]
        factor = {"pt": 20, "cm": 1440 / 2.54, "mm": 1440 / 25.4, "in": 1440, "em": em}[unit]
        if factor is not None:
            return round(float(match[1]) * factor)
    raise ValueError(f"Unsupported DOCX length: {value!r}")


def typography(config):
    layouts = HERE.parent / "typst"
    defaults = (layouts / "defaults.typ").read_text(encoding="utf-8")
    spacing = {
        name: (layouts / f"{name}.typ").read_text(encoding="utf-8")
        for name in ("body", "acknowledgment", "contents", "references")
    }
    formats = config.get("format", {})

    def options(name):
        value = formats.get(name)
        return value if isinstance(value, dict) else {}

    sources = [config, options("quarto-thesis-typst"), options("typst"), options("docx"),
               options("quarto-thesis-docx")]

    def setting(key, default):
        return next((source[key] for source in reversed(sources) if key in source), default)

    def font(role, key):
        for source in reversed(sources):
            new_role = "main" if key == "mainfont" else "heading"
            value = (source.get("fonts", {}).get(new_role)
                     or source.get("thesis-fonts", {}).get(role) or source.get(key))
            if value:
                return (value["en"], value["ja"]) if isinstance(value, dict) else (value, value)
        return ("Noto Serif", "Noto Serif JP")

    size = twips(next(
        (source.get("font-size", {}).get("main") or source["fontsize"]
         for source in reversed(sources)
         if source.get("font-size", {}).get("main") or "fontsize" in source),
        literal(defaults, "text-size"),
    ))
    heading = {}
    for source in sources:
        heading.update(source.get("thesis-heading", {}))
    heading = {key: twips(heading.get(key, literal(defaults, key)), size) for key in (
        "title-size", "section-size", "subsection-size", "chapter-above", "chapter-below"
    )}

    base_margin = dict(re.findall(r"(\w+):\s*([^,)]+)", literal(defaults, "page-margins")))
    margins = {side: twips(base_margin[axis]) for axis, sides in
               (("x", ("left", "right")), ("y", ("top", "bottom"))) for side in sides}
    for source in sources:
        override = source.get("margin", {})
        for axis, sides in (("x", ("left", "right")), ("y", ("top", "bottom"))):
            for side in sides:
                if side in override or axis in override:
                    margins[side] = twips(override.get(side, override.get(axis)), size)

    paper = str(setting("papersize", "a4")).lower()
    paper_sizes = {
        "a3": ("297mm", "420mm"), "a4": ("210mm", "297mm"),
        "a5": ("148mm", "210mm"), "b5": ("176mm", "250mm"),
        "us-letter": ("8.5in", "11in"), "letter": ("8.5in", "11in"),
        "us-legal": ("8.5in", "14in"), "legal": ("8.5in", "14in"),
    }
    if paper not in paper_sizes:
        raise ValueError(f"Unsupported DOCX papersize: {paper}")
    width, height = map(twips, paper_sizes[paper])
    stretch = setting("linestretch", None)
    leading = setting("leading", None)

    def line(role):
        # Word's exact line height includes the text size and the extra leading.
        if leading is not None:
            return size + twips(leading, size)
        if stretch is not None:
            return round(size * (1 + 0.65 * float(stretch)))
        return size + twips(literal(spacing[role], "line-spacing"), size)

    def gap(role, key):
        return twips(literal(spacing[role], key), size)

    docx_options = options("quarto-thesis-docx")
    project_caption = config.get("caption", {})
    format_caption = docx_options.get("caption", {})
    caption = project_caption | format_caption
    captions = {}
    for kind in ("figure", "table"):
        entry = project_caption.get(kind, {}) | format_caption.get(kind, {})
        align = caption.get("align", entry.get("align", "left"))
        caption_width = caption.get("width", entry.get("width", "auto"))
        captions[kind] = {
            "align": docx_options.get("caption-align", config.get("caption-align", align)),
            "width": docx_options.get("caption-width", config.get("caption-width", caption_width)),
        }

    lang = str(setting("lang", "en")).lower().replace("_", "-").split("-")[0]
    return {
        "size": size, "font": font("body", "mainfont"),
        "heading_font": font("heading", "headingfont"), "heading": heading,
        "margins": margins, "width": width, "height": height,
        "captions": captions,
        "body_line": line("body"), "ack_line": line("acknowledgment"),
        "refs_line": line("references"),
        "body_gap": gap("body", "paragraph-spacing"),
        "body_indent": gap("body", "first-line-indent"),
        "japanese": lang == "ja",
        "ack_gap": gap("acknowledgment", "paragraph-spacing"),
        "ack_indent": gap("acknowledgment", "first-line-indent"),
        "refs_gap": gap("references", "paragraph-spacing"),
        "refs_indent": gap("references", "hanging-indent"),
        "toc_title": setting("toc-title", "目次" if lang == "ja" else "Contents"),
        "toc_depth": int(setting("toc-depth", 3)),
        "toc_indent": twips("1em", size),
        "toc_gap": gap("contents", "entry-spacing"),
        "toc_title_gap": gap("contents", "title-gap"),
        "toc_above": gap("contents", "title-above-gap"),
        "ack_title_gap": gap("acknowledgment", "title-gap"),
        "ack_above": gap("acknowledgment", "title-above-gap"),
        "refs_title_gap": gap("references", "title-gap"),
        "refs_above": gap("references", "title-above-gap"),
    }


def apply_styles(root, o):
    styles = {s.get(w("styleId")): s for s in root.findall(w("style"))}

    def new_style(id_, name, base, type_="paragraph"):
        if id_ not in styles:
            style = word("style", type=type_, styleId=id_)
            put(style, "name", val=name)
            put(style, "basedOn", val=base)
            root.append(style)
            styles[id_] = style
        return styles[id_]

    def para(id_):
        return ensure(styles[id_], "pPr")

    def run(id_):
        return ensure(styles[id_], "rPr")

    def font(rpr, names, size):
        latin, japanese = names
        put(rpr, "rFonts", ascii=latin, hAnsi=latin, eastAsia=japanese, cs=latin)
        for name in ("sz", "szCs"):
            put(rpr, name, val=round(size / 10))

    defaults = ensure(ensure(ensure(root, "docDefaults"), "rPrDefault"), "rPr")
    font(defaults, o["font"], o["size"])
    font(run("Normal"), o["font"], o["size"])
    for id_ in ("Normal", "BodyText", "FirstParagraph"):
        p = para(id_)
        put(p, "spacing", before=0, after=o["body_gap"], line=o["body_line"], lineRule="exact")
        indent = id_ == "BodyText" or (id_ == "FirstParagraph" and o["japanese"])
        put(p, "ind", firstLine=o["body_indent"] if indent else 0)
        put(p, "jc", val="both")

    new_style("ThesisAcknowledgment", "Thesis Acknowledgment", "BodyText")
    p = para("ThesisAcknowledgment")
    put(p, "spacing", before=0, after=o["ack_gap"], line=o["ack_line"], lineRule="exact")
    put(p, "ind", firstLine=o["ack_indent"])

    for level in range(1, 10):
        id_ = f"Heading{level}"
        sizes = o["heading"]
        size = sizes[{1: "title-size", 2: "section-size"}.get(level, "subsection-size")]
        for heading_id in (id_, id_ + "Char"):
            font(run(heading_id), o["heading_font"], size)
            put(run(heading_id), "color", val="000000")
            put(run(heading_id), "b")
        p = para(id_)
        put(p, "ind", left=0, firstLine=0)
        put(p, "jc", val="left")
        put(p, "keepNext")
        put(p, "keepLines")
        if level == 1:
            put(p, "pageBreakBefore")
            put(p, "spacing", before=sizes["chapter-above"], after=sizes["chapter-below"],
                line=240, lineRule="auto")

    p = para("TOCHeading")
    font(run("TOCHeading"), o["heading_font"], o["heading"]["title-size"])
    put(run("TOCHeading"), "color", val="000000")
    put(run("TOCHeading"), "b")
    put(p, "outlineLvl", val=9)
    put(p, "keepNext")
    put(p, "pageBreakBefore")
    put(p, "ind", left=0, firstLine=0)
    put(p, "spacing", before=o["toc_above"], after=o["toc_title_gap"], line=240, lineRule="auto")

    content_width = o["width"] - o["margins"]["left"] - o["margins"]["right"]
    for level in range(1, 10):
        id_ = f"TOC{level}"
        new_style(id_, f"toc {level}", "Normal")
        p = para(id_)
        put(p, "ind", left=(level - 1) * o["toc_indent"], firstLine=0)
        put(p, "jc", val="left")
        put(p, "spacing", before=0, after=o["toc_gap"], line=240, lineRule="auto")
        tabs = put(p, "tabs")
        tabs.append(word("tab", val="right", leader="dot", pos=content_width))

    p = para("Bibliography")
    put(p, "ind", left=o["refs_indent"], hanging=o["refs_indent"])
    put(p, "spacing", before=0, after=o["refs_gap"], line=o["refs_line"], lineRule="exact")

    for id_, kind in CAPTION_STYLES.items():
        caption = o["captions"][kind]
        width = caption["width"]
        if width == "auto":
            indent = 0
        elif width.endswith("%"):
            indent = round(content_width * (1 - float(width[:-1]) / 100) / 2)
        else:
            indent = max(0, round((content_width - twips(width, o["size"])) / 2))
        p = para(id_)
        put(p, "ind", left=indent, right=indent, firstLine=0)
        put(p, "jc", val=caption["align"])
        put(p, "spacing", before=o["size"] // 2, after=o["size"] // 2,
            line=o["body_line"], lineRule="exact")
        font(run(id_), o["font"], o["size"])
        put(run(id_), "i", val=0)
        put(run(id_), "color", val="000000")
    put(para("TableCaption"), "keepNext")
    for id_ in ("Figure", "CaptionedFigure"):
        p = para(id_)
        put(p, "jc", val="center")
        put(p, "ind", left=0, firstLine=0)
    put(para("CaptionedFigure"), "keepNext")

    for id_ in ("FootnoteText", "FootnoteBlockText"):
        font(run(id_), o["font"], round(o["size"] * 0.85))
        p = para(id_)
        put(p, "ind", left=0, firstLine=0)
        put(p, "spacing", before=0, after=0, line=240, lineRule="auto")

    # Match the Quarto Typst template's 6 pt cell inset and header rule.
    t = ensure(new_style("ThesisTable", "Thesis Table", "Table", "table"), "tblPr")
    borders = put(t, "tblBorders")
    for side in ("top", "left", "bottom", "right", "insideH", "insideV"):
        borders.append(word(side, val="nil"))
    insets = put(t, "tblCellMar")
    for side in ("top", "left", "bottom", "right"):
        insets.append(word(side, w=120, type="dxa"))
    put(t, "jc", val="center")
    link = run("Hyperlink")
    put(link, "color", val="000000")
    put(link, "u", val="none")


def section_layout(section, o, format_, start):
    put(ensure(section, "footnotePr"), "numRestart", val="continuous")
    put(section, "pgSz", w=o["width"], h=o["height"])
    footer = max(0, round(o["margins"]["bottom"] * 0.7 - o["size"] * 1.2))
    put(section, "pgMar", **o["margins"], header=720, footer=footer, gutter=0)
    put(section, "pgNumType", fmt=format_, start=start)


def xml(data):
    return ET.fromstring(data)


def xml_bytes(root):
    return ET.tostring(root, encoding="utf-8", xml_declaration=True)


def update_zip(output, source, replacements):
    # Quarto may render different profiles concurrently. Replace only a completed package.
    with NamedTemporaryFile(dir=output.parent, delete=False) as temp:
        temp_path = Path(temp.name)
    try:
        with ZipFile(temp_path, "w", ZIP_DEFLATED) as result:
            for entry in source.infolist():
                if entry.filename not in replacements:
                    result.writestr(entry, source.read(entry))
            for path, data in replacements.items():
                entry = source.getinfo(path) if path in source.namelist() else ZipInfo(path)
                result.writestr(entry, xml_bytes(data), compress_type=ZIP_DEFLATED)
        temp_path.chmod(output.stat().st_mode & 0o777 if output.exists() else 0o644)
        source.close()
        temp_path.replace(output)
    finally:
        temp_path.unlink(missing_ok=True)


def generate_reference(output):
    data = subprocess.check_output(["quarto", "pandoc", "--print-default-data-file", "reference.docx"])
    with ZipFile(BytesIO(data)) as source:
        doc = xml(source.read("word/document.xml"))
        styles = xml(source.read("word/styles.xml"))
        relations = xml(source.read("word/_rels/document.xml.rels"))
        content_types = xml(source.read("[Content_Types].xml"))
        section = doc.find(f".//{w('sectPr')}")
        settings = typography({})
        apply_styles(styles, settings)
        section_layout(section, settings, "decimal", 1)

        rel_id = "rIdThesisFooter"
        ref = put(section, "footerReference", type="default")
        ref.set(f"{{{R}}}id", rel_id)
        ET.SubElement(relations, f"{{{REL}}}Relationship", Id=rel_id,
                      Type=f"{R}/footer", Target="footer1.xml")
        ET.SubElement(content_types, f"{{{CT}}}Override", PartName="/word/footer1.xml",
                      ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml")
        footer = word("ftr")
        p = put(footer, "p")
        properties = put(p, "pPr")
        put(properties, "jc", val="center")
        put(properties, "ind", firstLine=0)
        put(properties, "spacing", before=0, after=0, line=240, lineRule="auto")
        field = word("fldSimple", instr="PAGE")
        put(put(field, "r"), "t").text = "1"
        p.append(field)

        update_zip(output, source, {
            "word/document.xml": doc, "word/styles.xml": styles,
            "word/_rels/document.xml.rels": relations, "[Content_Types].xml": content_types,
            "word/footer1.xml": footer,
        })


def paragraph_style(p):
    style = p.find(f"{w('pPr')}/{w('pStyle')}")
    return style.get(w("val")) if style is not None else None


def cover_paragraph(lines, size, gap, leading, indent=0):
    paragraph = word("p")
    p = put(paragraph, "pPr")
    put(p, "keepLines")
    put(p, "spacing", before=gap * 20, after=0, line=leading * 20, lineRule="exact")
    put(p, "ind", left=indent * 20, firstLine=0)
    put(p, "jc", val="left" if indent else "center")
    run = put(paragraph, "r")
    r = put(run, "rPr")
    put(r, "rFonts", ascii="New Computer Modern", hAnsi="New Computer Modern",
        eastAsia="Noto Serif JP", cs="New Computer Modern", hint="eastAsia")
    put(r, "sz", val=size * 2)
    put(r, "szCs", val=size * 2)
    put(r, "lang", val="en-US", eastAsia="ja-JP")
    for index, line in enumerate(lines):
        if index:
            run.append(word("br"))
        text = word("t")
        text.set("{http://www.w3.org/XML/1998/namespace}space", "preserve")
        text.text = line
        run.append(text)
    return paragraph


def insert_cover(body, metadata, front):
    if not metadata:
        raise ValueError("Thesis DOCX requires inside-cover metadata (see metadata.example.yml).")
    language = metadata.get("language")
    if language not in ("ja", "enja", "enen"):
        raise ValueError("inside-cover.language must be ja, enja, or enen.")

    def lines(key):
        value = metadata.get(key)
        values = value if isinstance(value, list) else [value]
        if not values or any(line is None or not str(line).strip() for line in values):
            raise ValueError(f"Thesis DOCX requires a value for inside-cover.{key}.")
        return [str(line) for line in values]

    def committee_lines():
        en = language == "enen"
        result = []
        for member in metadata["committee-en" if en else "committee-ja"]:
            parts = ([member["position"], member["name"]] if en
                     else [member["family"], member["given"], member["position"]])
            if member.get("misc"):
                left, right = ("(", ")") if en else ("（", "）")
                parts.append(left + member["misc"] + right)
            result.append(" ".join(parts))
        return result

    # Typst's cover uses its own A4 page margins and fixed positions for the
    # lower groups. Paragraph spacing in Word lets long metadata flow.
    paragraphs = []
    cursor = 54

    def add(content, top, size=16, leading=21, indent=0):
        nonlocal cursor
        if content:
            gap = max(0, top - cursor)
            paragraphs.append(cover_paragraph(content, size, gap, leading, indent))
            cursor += gap + len(content) * leading

    japanese = language == "ja"
    thesis_type_ja = metadata.get("thesis-type-ja", "修士論文")
    thesis_type_en = metadata.get("thesis-type-en", "Master's Thesis")
    if language == "enja":
        add([thesis_type_en, thesis_type_ja], 86)
    else:
        add([thesis_type_ja if japanese else thesis_type_en], 102)
    primary = lines("title-ja" if japanese else "title-en")
    secondary = lines("title-en" if japanese else "title-ja")
    secondary[0] = "［" + secondary[0]
    secondary[-1] += "］"
    add(primary, 152, size=18, leading=24)
    add(secondary, cursor + 8, size=18, leading=24)

    if language == "enen":
        add([*lines("author-en"), "（" + lines("author-ja")[0] + "）"], 440)
        add(lines("affiliation-en"), 499)
        add(["Thesis Committee Members"], 590)
        add(committee_lines(), 612, leading=19, indent=45)
        add(lines("year-en"), 758)
    else:
        add(lines("affiliation-ja"), 420)
        authors = lines("author-ja") if japanese else lines("author-en") + lines("author-ja")
        add(authors, cursor + 8)
        add(["論文審査委員"], 612)
        add(committee_lines(), cursor, leading=19, indent=55)
        year = lines("year-ja") if japanese else lines("year-en") + lines("year-ja")
        add(year, 758 if japanese else 737)

    cover = word("sectPr")
    put(cover, "pgSz", w=twips("210mm"), h=twips("297mm"))
    put(cover, "pgMar", top=1080, bottom=1080, left=1800, right=1800,
        header=720, footer=720, gutter=0)
    # The cover is the first section and has no footer. The following section
    # has an explicit footer and starts with lowercase Roman page i.
    put(front, "type", val="nextPage")
    ensure(paragraphs[-1], "pPr").append(cover)
    body[0:0] = paragraphs


def finish_book(path, settings, cover):
    with ZipFile(path) as source:
        doc = xml(source.read("word/document.xml"))
        body = doc.find(w("body"))
        start = next((p for p in body if paragraph_style(p) == "ThesisBodyStart"), None)
        if start is None:
            return  # A different DOCX output in the same project.
        styles = xml(source.read("word/styles.xml"))
        apply_styles(styles, settings)
        for paragraph in body.iter(w("p")):
            if paragraph_style(paragraph) in CAPTION_STYLES:
                properties = paragraph.find(w("pPr"))
                alignment = properties.find(w("jc"))
                if alignment is not None:
                    properties.remove(alignment)
        section = body.find(w("sectPr"))
        section_layout(section, settings, "decimal", 1)
        front = deepcopy(section)
        section_layout(front, settings, "lowerRoman", 1)
        put(section, "type", val="nextPage")

        toc = next((sdt for sdt in body.findall(w("sdt")) if sdt.find(
            f"{w('sdtPr')}/{w('docPartObj')}/{w('docPartGallery')}[@{w('val')}='Table of Contents']"
        ) is not None), None)
        if toc is not None:
            title = next(p for p in toc.iter(w("p")) if paragraph_style(p) == "TOCHeading")
            title.find(f".//{w('t')}").text = str(settings["toc_title"])
            for field in toc.iter(w("instrText")):
                field.text = re.sub(r'(\\o "1-)\d+(")', lambda m: (
                    f'{m[1]}{settings["toc_depth"]}{m[2]}'), field.text)
            body.remove(toc)
            body.insert(list(body).index(start), toc)

        p = ensure(start, "pPr")
        p.remove(p.find(w("pStyle")))
        put(p, "spacing", before=0, after=0, line=20, lineRule="exact")
        p.append(front)

        # Direct overrides retain the same built-in heading style and TOC outline level.
        before_main = True
        first_front_heading = True
        first_heading = True
        for node in body:
            if node is start:
                before_main = False
                continue
            style = paragraph_style(node)
            if before_main:
                if style == "Heading1":
                    properties = node.find(w("pPr"))
                    if first_front_heading:
                        put(properties, "pageBreakBefore", val=0)
                        first_front_heading = False
                    put(properties, "spacing", before=settings["ack_above"],
                        after=settings["ack_title_gap"], line=240, lineRule="auto")
                elif style in ("BodyText", "FirstParagraph"):
                    properties = node.find(w("pPr"))
                    put(properties, "pStyle", val="ThesisAcknowledgment")
                    if style == "FirstParagraph":
                        put(properties, "ind", firstLine=0)
            elif style == "Heading1":
                properties = node.find(w("pPr"))
                if first_heading:
                    put(properties, "pageBreakBefore", val=0)
                    first_heading = False
                if "".join(node.itertext()).strip() in ("References", "Bibliography", "文献"):
                    put(properties, "spacing", before=settings["refs_above"],
                        after=settings["refs_title_gap"], line=240, lineRule="auto")

        for table in body.findall(w("tbl")):
            table_style = table.find(f"{w('tblPr')}/{w('tblStyle')}")
            if table_style is None or table_style.get(w("val")) != "ThesisTable":
                continue
            for row in table.findall(w("tr")):
                header = row.find(f"{w('trPr')}/{w('tblHeader')}") is not None
                for cell in row.findall(w("tc")):
                    if header:
                        border = ensure(ensure(cell, "tcPr"), "tcBorders")
                        put(border, "bottom", val="single", sz=4, color="000000")
                    for paragraph in cell.findall(w("p")):
                        properties = ensure(paragraph, "pPr")
                        put(properties, "ind", firstLine=0)
                        put(properties, "spacing", before=0, after=0, line=240, lineRule="auto")

        for node in body.findall(w("p")):
            if node.find("{http://schemas.openxmlformats.org/officeDocument/2006/math}oMathPara") is not None:
                p = ensure(node, "pPr")
                put(p, "ind", left=0, firstLine=0)
                put(p, "spacing", before=settings["body_gap"], after=settings["body_gap"],
                    line=240, lineRule="auto")

        insert_cover(body, cover, front)
        update_zip(path, source, {"word/document.xml": doc, "word/styles.xml": styles})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reference", type=Path, metavar="DOCX",
                        help="build a reference document using Quarto's bundled Pandoc")
    args = parser.parse_args()
    if args.reference:
        generate_reference(args.reference)
        return

    outputs = os.environ.get("QUARTO_PROJECT_OUTPUT_FILES", "")
    if os.environ.get("QUARTO_USE_FILE_FOR_PROJECT_OUTPUT_FILES"):
        outputs = Path(os.environ["QUARTO_USE_FILE_FOR_PROJECT_OUTPUT_FILES"]).read_text(encoding="utf-8")
    files = [Path(name) for name in outputs.splitlines() if Path(name).suffix.lower() == ".docx"]
    if files:
        project = os.environ.get("QUARTO_PROJECT_DIR", ".")
        config = json.loads(subprocess.check_output(["quarto", "inspect", project]))["config"]
        settings = typography(config)
        for path in files:
            finish_book(path, settings, config.get("inside-cover"))


if __name__ == "__main__":
    main()
