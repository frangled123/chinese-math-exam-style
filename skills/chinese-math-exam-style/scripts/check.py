#!/usr/bin/env python3
"""Inspect printed PDFs, exported SVGs and their TeX logs. Optional ink checks use Pillow and resvg."""

import argparse
import copy
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from xml.etree import ElementTree as ET

SVG = "{http://www.w3.org/2000/svg}"
HREF = "{http://www.w3.org/1999/xlink}href"
LOG_ERRORS = re.compile(r"Missing character:|Overfull \\[hv]box|There were undefined references|"
                        r"There were undefined citations|Reference .+ undefined|Label\(s\) may have changed")


def run_tool(command, *args, warnings=None):
    binary = shutil.which(command)
    if not binary:
        raise ValueError(f"未找到 {command}。PDF 检查需要 Poppler，墨迹检查还需要 resvg。")
    run = subprocess.run([binary, *map(str, args)], check=True, capture_output=True,
                         env=dict(os.environ, LC_ALL="C"), text=True, errors="replace")
    if warnings is not None:
        warnings.update(line.strip() for line in run.stderr.splitlines() if "warning" in line.lower())
    return run.stdout


def audit_pdf(path):
    problems, notes = [], []
    info = run_tool("pdfinfo", path)
    page_match = re.search(r"^Pages:\s+(\d+)", info, re.M)
    if not page_match or int(page_match.group(1)) < 1:
        problems.append("读不到有效页面")
    font_rows = run_tool("pdffonts", path).splitlines()[2:]
    for row in font_rows:
        embedded = re.search(r"\s+(yes|no)\s+(yes|no)\s+(yes|no)\s+\d+\s+\d+\s*$", row)
        if embedded and embedded.group(1) == "no":
            problems.append("字体未嵌入 " + row.split()[0])
    printed = run_tool("pdftotext", "-raw", "-enc", "UTF-8", path, "-")
    for char, name in (("∥", "竖平行号"), ("≤", "横线小于等于号"), ("≥", "横线大于等于号")):
        if char in printed:
            notes.append(f"文本层含{name} {char}，对照实际字形和语义")
    if "\ufffd" in printed:
        notes.append("文本层存在替代字符，放大对应公式检查字形")
    return problems, notes


def layers(root):
    """Split Poppler's glyph uses and stroked geometry, preserving defs, groups and transforms."""
    line_layer, type_layer = copy.deepcopy(root), copy.deepcopy(root)
    usage = [0, 0]

    def select(node, for_type):
        for child in list(node):
            if child.tag == SVG + "defs":
                continue
            if child.tag == SVG + "use":
                ref = child.get(HREF, child.get("href", ""))
                glyph = ref.startswith("#glyph")
                if for_type and glyph:
                    usage[0] += 1
                if for_type != glyph:
                    node.remove(child)
            elif child.tag in {SVG + name for name in ("path", "line", "polyline", "polygon",
                                                        "rect", "circle", "ellipse")}:
                style = child.get("style", "")
                stroked = child.get("stroke", "none") != "none" or bool(
                    re.search(r"(?:^|;)\s*stroke\s*:\s*(?!none\b)[^;]+", style))
                if for_type or not stroked:
                    node.remove(child)
                else:
                    child.set("fill", "none")
                    child.set("style", style + ";fill:none")
                    usage[1] += 1
            else:
                select(child, for_type)

    select(line_layer, False)
    select(type_layer, True)
    return line_layer, type_layer, usage


def examine_ink(root):
    try:
        from PIL import Image, ImageChops, ImageFilter
    except ImportError as error:
        raise ValueError("--ink 还需要在当前 Python 安装 Pillow。") from error
    lines, letters, usage = layers(root)
    if not all(usage):
        return [], ["没有同时识别出 Poppler 字形与几何描边，需目检"]
    view = list(map(float, root.get("viewBox", "").replace(",", " ").split()))
    if len(view) != 4 or view[2] <= 0:
        raise ValueError("SVG 缺少有效的 viewBox")
    width = max(1, round(5 * view[2]))

    render_warnings = set()

    def mask(layer, directory, name):
        src, png = directory / (name + ".svg"), directory / (name + ".png")
        ET.ElementTree(layer).write(src, encoding="utf-8", xml_declaration=True)
        run_tool("resvg", "--width", width, src, png, warnings=render_warnings)
        with Image.open(png) as bitmap:
            return bitmap.convert("RGBA").getchannel("A").point(lambda a: 255 if a >= 128 else 0)

    with tempfile.TemporaryDirectory(prefix="cme-ink-") as folder:
        directory = Path(folder)
        line = mask(lines, directory, "line")
        text = mask(letters, directory, "type")
    collision = ImageChops.multiply(line, text).getbbox()
    nearby = ImageChops.multiply(line.filter(ImageFilter.MaxFilter(7)), text).getbbox()

    def region(box):
        scale = width / view[2]
        return ", ".join(f"{a / scale + view[i % 2]:.1f}" for i, a in enumerate(box))

    notes = ["SVG 渲染提示 " + line for line in sorted(render_warnings)]
    if collision:
        return [f"字形与描边墨迹相交，左上原点坐标范围 ({region(collision)})"], notes
    if nearby:
        notes.append(f"字形靠近描边（约 0.6 pt 内），检查 ({region(nearby)})")
    return [], notes


def audit_svg(path, ink):
    root = ET.parse(path).getroot()
    if root.tag != SVG + "svg":
        return ["文件根节点不是 SVG"], []
    problems, notes = [], []
    for element in root.iter():
        if element.tag == SVG + "image":
            problems.append("矢量图含栅格或另行嵌入的图片，核对绘图源")
        ref = element.get(HREF, element.get("href", ""))
        if ref and not ref.startswith(("#", "data:")):
            problems.append("含需另外提供的外部资源 " + ref[:80])
    if ink:
        hits, near = examine_ink(root)
        problems.extend(hits)
        notes.extend(near)
    return list(dict.fromkeys(problems)), notes


def main():
    parser = argparse.ArgumentParser(description="检查真实 PDF、数学 SVG 和 TeX 日志，提示需放大查看的位置。")
    parser.add_argument("paths", type=Path, nargs="+", help="成品文件或目录")
    parser.add_argument("--ink", action="store_true", help="比较 Poppler SVG 中描边与字形的实际墨迹")
    args = parser.parse_args()
    files = set()
    for arg in args.paths:
        if not arg.exists():
            parser.error(f"找不到 {arg}")
        paths = arg.rglob("*") if arg.is_dir() else [arg]
        files.update(p for p in paths if p.is_file() and p.suffix.lower() in {".pdf", ".svg", ".log"}
                     and not p.name.endswith(".failed.log"))
    if not files:
        parser.error("没有找到 PDF、SVG 或本次构建日志")
    issues = notes_count = 0
    for path in sorted(files):
        try:
            if path.suffix.lower() == ".pdf":
                problems, notes = audit_pdf(path)
            elif path.suffix.lower() == ".svg":
                problems, notes = audit_svg(path, args.ink)
            else:
                lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
                problems, notes = [line.strip()[:180] for line in lines if LOG_ERRORS.search(line)], []
        except (OSError, ValueError, ET.ParseError, subprocess.CalledProcessError) as error:
            problems, notes = [str(error)], []
        for message in problems:
            print(f"检查项  {path}  {message}")
        for message in notes:
            print(f"核图    {path}  {message}")
        issues += len(problems)
        notes_count += len(notes)
    print(f"已检查 {len(files)} 个文件，发现 {issues} 项问题、{notes_count} 项目检提示。")
    return 1 if issues else 0


if __name__ == "__main__":
    sys.exit(main())
