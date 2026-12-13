"""Compile the public command catalog, including isolated module imports."""
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

SKILL = Path(__file__).resolve().parents[1] / "skills/chinese-math-exam-style"
CATALOG = json.loads((SKILL / "assets/commands.json").read_text())


class ModuleTests(unittest.TestCase):
    def compile(self, folder, name, preamble, content):
        path = Path(folder) / (name + ".tex")
        path.write_text(r"\documentclass[11pt]{article}" + "\n" + preamble
                        + "\n" + r"\begin{document}" + "\n" + content + "\n"
                        + r"\end{document}", encoding="utf-8")
        subprocess.run([sys.executable, SKILL / "scripts/build.py", "tex", path],
                       check=True, stdout=subprocess.DEVNULL)
        log = (path.parent / "out/logs" / (name + ".log")).read_text()
        self.assertNotRegex(log, r"Missing character:|Overfull |Undefined control sequence")
        return subprocess.check_output(["pdftotext", "-raw", path.parent / "out" / (name + ".pdf"), "-"],
                                       text=True)

    def test_each_module_works_without_entry_point(self):
        with tempfile.TemporaryDirectory() as folder:
            for module in CATALOG["modules"]:
                with self.subTest(module=module):
                    examples = [v["sample"] for v in CATALOG["commands"].values() if v["module"] == module]
                    self.assertTrue(examples)
                    preamble = r"\usepackage{cme-" + module + "}"
                    body = "\n".join(r"\noindent $" + f + r"$\par" for f in examples)
                    self.compile(folder, module, preamble, body)

    def test_existing_names_and_standard_partial_survive(self):
        with tempfile.TemporaryDirectory() as folder:
            text = self.compile(folder, "coexist", r"""
\usepackage{unicode-math}
\setmathfont{XITSMath-Regular.otf}
\newcommand{\arsinh}{\mathrm{existing}}
\newcommand{\xlongequal}[1]{\mathrm{kept}}
\usepackage{cme-calculus,cme-math,cme-geometry}
""", r"""
$\partial\quad\CMEpartial\quad\partial\Omega\quad\arsinh\quad\xlongequal{u=t}$
\[\CMEderiv{u}{v} \quad \CMEpderiv{z}{x} \quad \CMEsqrt{x}
  \quad\CMEiint\nolimits_D \quad\CMEint\limits_0^1\]
""")
            self.assertIn("𝜕∂𝜕", re.sub(r"\s", "", text))
            self.assertIn("existing", text)
            self.assertIn("kept", text)

    def test_no_global_math_redefinitions(self):
        for module in [*CATALOG["modules"], "math"]:
            path = SKILL / "assets/tex" / ("cme-" + module + ".sty")
            body = re.sub(r"%.*", "", path.read_text())
            self.assertNotRegex(body, r"\\(?:renewcommand|RenewDocumentCommand|everymath|everydisplay|let|unimathsetup)\b")
        for name, item in CATALOG["commands"].items():
            self.assertIn(item["module"], CATALOG["modules"])
            self.assertRegex(item["sample"], r"\\" + name + "(?![A-Za-z])")


if __name__ == "__main__":
    unittest.main()
