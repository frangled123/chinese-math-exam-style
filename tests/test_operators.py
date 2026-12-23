"""Use LuaLaTeX's actual boxes to check the operator rules, without raster thresholds."""
from pathlib import Path
import os
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1] / "skills/chinese-math-exam-style"
DOCUMENT = r"""
\documentclass[11pt]{cmeexam}
\newcommand{\probe}[2]{\setbox0=\hbox{$\displaystyle #2$}
  \typeout{TEST #1 \number\wd0,\number\ht0,\number\dp0}}
\newcommand{\sizes}[1]{%
 \setbox0=\hbox{$\displaystyle x$}%
 \typeout{FONT #1 \number\Umathquad\displaystyle\space\number\Umathquad\scriptstyle\space\number\Umathquad\scriptscriptstyle}%
 \probe{ordinary}{x^m+a_n}%
 \probe{first}{x^{\CMEupper{\typeout{SIZE #1 \number\Umathquad\displaystyle\space\number\Umathquad\scriptstyle}\CMEint_0^1 t\dif t}}}%
 \probe{second}{x^{a^{\CMEupper{\typeout{DEEP #1 \number\Umathquad\displaystyle}\sum_{k=1}^n k}}}}%
 \probe{after}{x^m+a_n}}
\begin{document}
\probe{bare}{\CMEoint\quad\CMEoiint\quad\CMEoiiint}
\probe{one}{\CMEint_a^b}
\probe{oneside}{\CMEint\nolimits_a^b}
\probe{common}{\CMEiint_D}
\probe{commonside}{\CMEiint\nolimits_D}
\probe{commoncenter}{\CMEiint\limits_D}
\newcommand{\circlecheck}[2]{%
 \probe{#1short}{#2_{\partial D}}%
 \probe{#1side}{#2\nolimits_{\partial D}}%
 \probe{#1long}{#2_{x+y=1}}%
 \probe{#1limits}{#2\limits_{x+y=1}}%
 \probe{#1override}{#2\nolimits_{x+y=1}}}
\circlecheck{a}{\CMEoint}\circlecheck{b}{\CMEoiint}\circlecheck{c}{\CMEoiiint}
\probe{regular}{\CMEint}\probe{tall}{\CMEtallint}
\sizes{normal}
{\fontsize{10}{12}\selectfont\sizes{ten}}
{\fontsize{12}{15}\selectfont\sizes{twelve}}
\probe{nested}{\CMEfrac{1}{1+\CMEfrac{2}{1+\CMEfrac{3}{1+\CMEfrac{4}{x}}}}}
\probe{fresh}{\CMEfrac{1}{x}}
\probe{direct}{\genfrac{}{}{\dimexpr\Umathfractionrule\displaystyle*6/5\relax}{0}
  {\displaystyle\mkern5mu 1\mkern5mu}{\displaystyle\mkern5mu x\mkern5mu}}
\noindent OK
\end{document}
"""


class OperatorTests(unittest.TestCase):
    def test_spacing_and_local_scope(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, 'probe.tex').write_text(DOCUMENT)
            env = dict(os.environ, TEXINPUTS=str(ROOT / 'assets/tex') + os.pathsep)
            run = subprocess.run(['lualatex', '-no-shell-escape', '-halt-on-error',
                                  '-interaction=nonstopmode', 'probe.tex'], cwd=tmp, env=env,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                 text=True, errors='replace', timeout=45)
            self.assertEqual(run.returncode, 0, run.stdout[-1500:])
            log = Path(tmp, 'probe.log').read_text()
        rows = re.findall(r'^TEST (\w+) (\d+),(\d+),(\d+)', log, re.M)
        boxes = {n: (int(w), int(h), int(d)) for n, w, h, d in rows}
        self.assertEqual(boxes['one'], boxes['oneside'])
        self.assertEqual(boxes['common'], boxes['commoncenter'])
        self.assertNotEqual(boxes['common'], boxes['commonside'])
        for op in 'abc':
            self.assertEqual(boxes[op+'short'], boxes[op+'side'])
            self.assertEqual(boxes[op+'long'], boxes[op+'limits'])
            self.assertNotEqual(boxes[op+'long'], boxes[op+'override'])
        self.assertEqual(boxes['fresh'], boxes['direct'])
        self.assertAlmostEqual(sum(boxes['tall'][1:]) / sum(boxes['regular'][1:]), 1.42, places=4)
        self.assertEqual([b for k,*b in rows if k == 'ordinary'], [b for k,*b in rows if k == 'after'])
        sizes = re.findall(r'^FONT (\w+) (\d+) (\d+) (\d+)', log, re.M)
        self.assertEqual(len(sizes), 3)
        for tag, _, first, second in sizes:
            self.assertIn(f'SIZE {tag} {first} {second}', log)
            self.assertIn(f'DEEP {tag} {second}', log)
