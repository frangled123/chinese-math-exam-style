"""Real-engine checks. Run with Python, Pillow, TeX Live, Poppler and resvg installed."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from xml.etree import ElementTree as ET

try:
    from PIL import Image, ImageChops
except ImportError:
    Image = None

SKILL = Path(__file__).resolve().parents[1] / "skills" / "chinese-math-exam-style"
BUILD = SKILL / "scripts" / "build.py"
CHECK = SKILL / "scripts" / "check.py"
PROGRAMS = ("lualatex", "pdftoppm", "pdftocairo", "pdfinfo", "pdftotext", "resvg")


def call(*args, success=True):
    result = subprocess.run([str(a) for a in args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors="replace")
    if success and result.returncode:
        raise AssertionError(result.stdout[-5000:])
    return result


@unittest.skipUnless(Image and all(shutil.which(p) for p in PROGRAMS), "requires TeX, Poppler, resvg and Pillow")
class PrintTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="cme-print-")
        self.addCleanup(self.temp.cleanup)
        self.project = Path(self.temp.name) / "数学 新项目"
        self.project.mkdir()
        self.out = self.project / "out"

    def manuscript(self, name, body):
        source = self.project / (name + ".tex")
        source.write_text(body, encoding="utf-8")
        return source

    def test_symbols_agree_in_choices_lecture_and_standalone_figures(self):
        symbols = (r"\textcolor{red}{$\CMEparallel$}\quad\textcolor{green}{$\CMEsim$}"
                   r"\quad\textcolor{blue}{$\sim$}\quad$\CMEvec{u},\iu,i,\uppi,\leqslant$")
        contexts = {
            "choice": (r"\documentclass[11pt]{cmeexam}",
                       r"\begin{choices}\item " + symbols + r"\item $0$\end{choices}", "lualatex"),
            "lecture": (r"\documentclass[11pt,fontset=fandol]{ctexart}\usepackage{cme-math}",
                        symbols, "lualatex"),
            "figure": (r"\documentclass[11pt,border=3pt]{standalone}\usepackage{cme-figure}",
                       symbols, "lualatex"),
        }
        baseline = None
        for name, (header, content, engine) in contexts.items():
            src = self.manuscript(name, header + r"\usepackage{xcolor}\begin{document}"
                                  + content + r"\end{document}")
            call(sys.executable, BUILD, "tex", src, "--engine", engine)
            pdf = self.out / (name + ".pdf")
            printed = call("pdftotext", "-raw", pdf, "-").stdout
            for char in ("𝒖", "i", "𝑖", "π", "⩽", "∼"):
                self.assertIn(char, printed, (name, char, printed))
            prefix = self.project / name
            call("pdftoppm", "-r", "600", "-f", "1", "-l", "1", "-png", "-singlefile", pdf, prefix)
            with Image.open(prefix.with_suffix(".png")) as page:
                channels = page.convert("RGB").split()
                shapes = []
                for i in range(3):
                    other = ImageChops.lighter(channels[(i+1) % 3], channels[(i+2) % 3])
                    mask = ImageChops.subtract(channels[i], other).point(lambda x: 255 if x > 70 else 0)
                    self.assertIsNotNone(mask.getbbox(), name)
                    shapes.append(mask.crop(mask.getbbox()))
            # The parallel sign slants to the right at the top.
            slash = shapes[0]
            row_center = lambda y: sum(x for x in range(slash.width) if slash.getpixel((x, y))) / sum(
                bool(slash.getpixel((x, y))) for x in range(slash.width))
            self.assertGreater(row_center(slash.height // 5) - row_center(4 * slash.height // 5), 2, name)
            # The geometric similarity glyph is visibly taller than a normal wave.
            self.assertGreater(shapes[1].height, shapes[2].height * 1.35, name)
            normalized = [s.resize((56, 48)).point(lambda x: 255 if x > 115 else 0) for s in shapes]
            if baseline is None:
                baseline = normalized
            else:
                for first, second in zip(baseline, normalized):
                    area = ImageChops.lighter(first, second).histogram()[255]
                    overlap = ImageChops.darker(first, second).histogram()[255]
                    self.assertGreater(overlap / area, 0.69, name)

    def test_standard_commands_match_unicode_math(self):
        formula = (r"$a\sim b,\ x\parallel y,\ c\cong d,\ a\le b\ge c,\ u\leq v\geq w,"
                   r"A\subseteq B,\ A\cap B,\ A\cup B,\ \vec{x},\ \partial,\ \Delta,\ \nabla,\ \sqrt{x},\ \frac12,\ \int_0^1f(x)\,dx,\ \oint,\ \oiint,\ \oiiint$")
        raster = []
        for name, packages in (
            ("standard", r"\usepackage{amsmath,unicode-math}"
             r"\setmathfont{XITSMath-Regular.otf}"),
            ("extended", r"\usepackage{cme-math}"),
        ):
            src = self.manuscript(name, r"\documentclass[11pt,border=3pt]{standalone}"
                                  + packages + r"\begin{document}" + formula + r"\end{document}")
            call(sys.executable, BUILD, "tex", src)
            prefix = self.project / name
            call("pdftoppm", "-r", "240", "-png", "-singlefile", self.out / (name + ".pdf"), prefix)
            with Image.open(prefix.with_suffix(".png")) as page:
                raster.append((page.size, page.tobytes()))
        self.assertEqual(raster[0][0], raster[1][0])
        self.assertTrue(raster[0][1] == raster[1][1], "Standard math changed after loading cme-math")

    def test_contour_integrals_across_all_four_styles(self):
        # Separate the stems and the circles by ink color, then check the
        # printed centers in points. A one-em horizontal correction cannot
        # work across different glyph sizes.
        src = self.manuscript("闭合积分", r"""% !TeX program = lualatex
\documentclass[11pt,border=0pt]{standalone}
\usepackage{cme-figure}
\let\baseone\CMEint \let\basetwo\CMEiint \let\basethree\CMEiiint
\renewcommand{\CMEint}{\color{red}\baseone}
\renewcommand{\CMEiint}{\color{red}\basetwo}
\renewcommand{\CMEiiint}{\color{red}\basethree}
\newcommand{\cell}[2]{\hbox to 34pt{\hfil\vrule width0pt height19pt depth13pt $#1#2$\hfil}}
\newcommand{\rowof}[1]{\hbox{\cell{#1}\CMEoint\cell{#1}\CMEoiint\cell{#1}\CMEoiiint}}
\begin{document}
\vbox{\offinterlineskip\rowof\displaystyle\rowof\textstyle
  \rowof\scriptstyle\rowof\scriptscriptstyle}
\end{document}
""")
        call(sys.executable, BUILD, "tex", src)
        prefix = self.project / "rings"
        call("pdftocairo", "-r", "1440", "-png", "-singlefile", self.out / "闭合积分.pdf", prefix)
        with Image.open(prefix.with_suffix(".png")) as page:
            for row in range(4):
                for col in range(3):
                    tile = page.crop((col * page.width // 3, row * page.height // 4,
                                      (col + 1) * page.width // 3, (row + 1) * page.height // 4))
                    red, green, _ = tile.convert("RGB").split()
                    stems = ImageChops.subtract(red, green).point(lambda v: 255 if v > 128 else 0)
                    ring = red.point(lambda v: 255 if v < 128 else 0)
                    self.assertIsNotNone(stems.getbbox())
                    self.assertIsNotNone(ring.getbbox())
                    left, top, right, bottom = ring.getbbox()
                    _, y0, _, y1 = stems.getbbox()
                    y = (y0 + y1) // 2
                    shafts = stems.crop((0, y - 2, tile.width, y + 2))
                    x0, _, x1, _ = shafts.getbbox()
                    context = (row, col)
                    self.assertAlmostEqual(left + right, x0 + x1, delta=5, msg=context)
                    self.assertAlmostEqual(top + bottom, y0 + y1, delta=7, msg=context)
                    self.assertAlmostEqual(right - left, bottom - top, delta=2, msg=context)
                    self.assertLess(left, x0, context)
                    self.assertGreater(right, x1, context)

    def test_solid_styles_survive_export_to_strokes(self):
        source = self.manuscript("三维线型", r"""% !TeX program = lualatex
\documentclass[11pt,border=3pt]{standalone}
\usepackage{cme-figure}
\input{cme-hidden.tex}
\begin{document}
\begin{tikzpicture}
\path[use as bounding box] (-2,-1) rectangle (2,2);
\HLSetup[view=orthographic,azimuth=90,elevation=0,roll=0]
\HLVertex{S}{0,0,1.2}\HLVertex{O}{0,0,0}
\HLEdge[cme auxiliary][cme auxiliary]{S}{O}
\HLVertex{A}{1,0,0}\HLVertex{B}{1,0,1}
\HLEdge[draw=none][draw=none]{A}{B}
\HLCurve[min=0,max=1,samples=4,visible style={cme main}]{return {-1+u,0,-0.6}}
\HLRender
\end{tikzpicture}
\end{document}
""")
        call(sys.executable, BUILD, "tex", source, "--svg")
        root = ET.parse(self.out / "三维线型.svg")
        strokes = [p for p in root.iter("{http://www.w3.org/2000/svg}path")
                   if p.get("stroke", "none") != "none"]
        # One dashed axis and one solid sampled curve. The third, suppressed edge is absent.
        self.assertEqual(len(strokes), 2, [p.attrib for p in strokes])
        dashed = [p for p in strokes if p.get("stroke-dasharray", "none") != "none"]
        self.assertEqual(len(dashed), 1)
        self.assertAlmostEqual(float(dashed[0].get("stroke-width")), 0.4, delta=0.02)
        self.assertAlmostEqual(max(float(p.get("stroke-width")) for p in strokes), 0.8, delta=0.02)

    def test_ink_catches_crossing_and_failed_build_preserves_pdf(self):
        def model(height):
            return (r"\documentclass[11pt,border=3pt]{standalone}\usepackage{cme-figure}"
                    r"\begin{document}\begin{tikzpicture}\draw[cme main](-1,0)--(1,0);"
                    + rf"\node[cme label] at (0,{height}) {{$B$}};"
                    + r"\end{tikzpicture}\end{document}")
        source = self.manuscript("交点 图", model(0))
        call(sys.executable, BUILD, "tex", source, "--svg")
        vector = self.out / "交点 图.svg"
        result = call(sys.executable, CHECK, "--ink", vector, success=False)
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("墨迹相交", result.stdout)
        source.write_text(model(0.6), encoding="utf-8")
        call(sys.executable, BUILD, "tex", source, "--svg")
        call(sys.executable, CHECK, "--ink", vector)
        pdf = vector.with_suffix(".pdf")
        original = pdf.read_bytes()
        source.write_text(r"\documentclass{article}\begin{document}\undefinedcmetest", encoding="utf-8")
        self.assertNotEqual(call(sys.executable, BUILD, "tex", source, success=False).returncode, 0)
        self.assertEqual(original, pdf.read_bytes())
        self.assertTrue((self.out / "logs" / "交点 图.failed.log").is_file())


if __name__ == "__main__":
    unittest.main()
