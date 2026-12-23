#!/usr/bin/env python3
"""Build editable exam manuscripts and standalone vector figures with the installed skill."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

SKILL = Path(__file__).resolve().parents[1]
EXAMPLES = SKILL / "assets" / "examples"
FIGURES = ("plane", "function", "option-a", "option-b", "option-c", "option-d", "cone", "occlusion")
DOCUMENTS = ("exam", "solutions", "handout", "symbols", "answersheet", "subjects", "operators")
ENGINES = ("lualatex",)
MAGIC = re.compile(r"^\s*%\s*!TeX\s+(?:TS-)?program\s*=\s*(xelatex|lualatex)\s*$", re.I | re.M)


def executable(name):
    command = shutil.which(name)
    if not command:
        raise ValueError(f"找不到 {name}。TeX 引擎来自 TeX Live，PDF/SVG 工具来自 Poppler。")
    return command


def tex_environment(includes):
    env = os.environ.copy()
    for key, paths in (
        ("TEXINPUTS", [*includes, ".", SKILL / "assets" / "tex"]),
        ("LUAINPUTS", [".", SKILL / "assets" / "lua"]),
    ):
        env[key] = os.pathsep.join([*(str(path) for path in paths), env.get(key, ""), ""])
    return env


def publish_file(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    # Stage on the target filesystem so readers never see a partially written asset.
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as tmp:
        temporary = Path(tmp.name)
    try:
        shutil.copyfile(source, temporary)
        temporary.chmod(0o644)
        os.replace(temporary, target)
    finally:
        temporary.unlink(missing_ok=True)


def page_count(pdf):
    env = dict(os.environ, LC_ALL="C")
    result = subprocess.run([executable("pdfinfo"), str(pdf)], check=True, env=env,
                            capture_output=True, text=True, errors="replace")
    match = re.search(r"^Pages:\s+(\d+)", result.stdout, re.M)
    if not match:
        raise ValueError(f"无法读取页数：{pdf}")
    return int(match.group(1))


def compile_source(source, products, logs, failures, includes, engine=None, svg=False):
    source = source.resolve(strict=True)
    if source.suffix.lower() != ".tex":
        raise ValueError(f"需要 .tex 稿件：{source}")
    if engine is None:
        magic = MAGIC.search(source.read_text(encoding="utf-8")[:3000])
        if magic and magic.group(1).lower() != "lualatex":
            raise ValueError("请把旧稿迁移到 LuaLaTeX，或用 v0.1.0 构建 XeLaTeX 稿。")
        engine = "lualatex"
    env = tex_environment(includes)
    with tempfile.TemporaryDirectory(prefix="cme-tex-") as directory:
        work = Path(directory)
        command = [executable(engine), "-interaction=nonstopmode", "-halt-on-error",
                   "-file-line-error", "-no-shell-escape", f"-output-directory={work}",
                   "./" + source.name]
        for iteration in range(3):
            run = subprocess.run(command, cwd=source.parent, env=env, capture_output=True,
                                 text=True, errors="replace")
            log_file = work / (source.stem + ".log")
            if not log_file.exists():
                log_file.write_text(run.stdout + run.stderr, encoding="utf-8")
            if run.returncode:
                diagnostic = failures / f"{source.stem}.failed.log"
                publish_file(log_file, diagnostic)
                tail = "\n".join((run.stdout + run.stderr).splitlines()[-18:])
                raise ValueError(f"{source.name} 编译失败。完整记录 {diagnostic}\n{tail}")
            log = log_file.read_text(encoding="utf-8", errors="replace")
            rerun = "Rerun to get" in log or "Rerun LaTeX" in log
            if not rerun:
                break
        pdf = work / (source.stem + ".pdf")
        if not pdf.is_file():
            raise ValueError(f"{source.name} 编译后没有生成 PDF")
        if svg:
            if page_count(pdf) != 1:
                raise ValueError(f"{source.name} 有多页，SVG 导出需要单页图。PDF 稿请省略 --svg。")
            vector = pdf.with_suffix(".svg")
            subprocess.run([executable("pdftocairo"), "-svg", "-f", "1", "-l", "1",
                            str(pdf), str(vector)], check=True)
            publish_file(vector, products / vector.name)
        publish_file(pdf, products / pdf.name)
        publish_file(log_file, logs / log_file.name)


def init_project(project):
    if project.exists() and (not project.is_dir() or any(project.iterdir())):
        raise ValueError(f"请为样例选一个空目录。已有项目可以直接使用 tex 命令：{project}")
    source_files = sorted(EXAMPLES.rglob("*.tex"))
    if not source_files:
        raise ValueError(f"技能包缺少示例稿：{EXAMPLES}")
    project.mkdir(parents=True, exist_ok=True)
    for source in source_files:
        target = project / source.relative_to(EXAMPLES)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
    print(f"已建可编辑样例稿：{project}")


def build_samples(project, output):
    missing = [s for s in (*FIGURES, *DOCUMENTS) if not (project / (s + ".tex")).is_file()]
    if missing:
        raise ValueError("样例目录缺少 " + "、".join(s + ".tex" for s in missing)
                         + "。自编稿可用 tex 命令单独构建。")
    with tempfile.TemporaryDirectory(prefix="cme-samples-") as directory:
        stage = Path(directory)
        figures = stage / "figures"
        logs = stage / "logs"
        failures = output / "logs"

        def figure(name):
            compile_source(project / (name + ".tex"), figures, logs, failures, [project], svg=True)

        def document(name):
            compile_source(project / (name + ".tex"), stage, logs, failures, [figures, project])

        with ThreadPoolExecutor(max_workers=3) as pool:
            list(pool.map(figure, FIGURES))
            list(pool.map(document, DOCUMENTS))
        for result in sorted(stage.rglob("*")):
            if result.is_file():
                publish_file(result, output / result.relative_to(stage))
    print(f"试卷、解答、答题卡、讲义、符号印样、分科印样和运算符印样：{output}\n单图 PDF 与 SVG：{output / 'figures'}")


def main():
    parser = argparse.ArgumentParser(description="编译中文数学试卷、讲义和矢量配图。")
    commands = parser.add_subparsers(dest="mode", required=True)
    init = commands.add_parser("init", help="将可编辑示例复制到新的空目录")
    init.add_argument("project", type=Path)
    samples = commands.add_parser("samples", help="构建 init 生成的整套样例")
    samples.add_argument("project", type=Path)
    samples.add_argument("-o", "--out", type=Path, help="输出目录，默认项目下的 out")
    tex = commands.add_parser("tex", help="编译一篇自有稿件或一幅独立图")
    tex.add_argument("source", type=Path)
    tex.add_argument("-o", "--out", type=Path, help="输出目录，默认源文件旁的 out")
    tex.add_argument("-I", "--include", type=Path, action="append", default=[], help="额外的插图或 TeX 搜索目录")
    tex.add_argument("--engine", choices=ENGINES, help="优先于文件首部的 TeX program 注释")
    tex.add_argument("--svg", action="store_true", help="同时导出单页矢量 SVG")
    args = parser.parse_args()
    if args.mode == "init":
        init_project(args.project.resolve())
    elif args.mode == "samples":
        project = args.project.resolve()
        build_samples(project, (args.out or project / "out").resolve())
    else:
        source = args.source.resolve()
        output = (args.out or source.parent / "out").resolve()
        includes = [p.resolve() for p in args.include] + [output / "figures", output]
        compile_source(source, output, output / "logs", output / "logs", includes, args.engine, args.svg)
        print(output / (source.stem + ".pdf"))
        if args.svg:
            print(output / (source.stem + ".svg"))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
