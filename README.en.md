# Chinese Math Exam Typesetting and Diagrams

[简体中文](README.md) · English

An AI skill for typesetting Chinese school and university math exams, worked solutions, and handouts, and for drawing standalone mathematical figures. The exam template uses 11-point type in a single A4 column. An existing handout can use the same notation or figures while keeping its own page layout. Each diagram has editable TeX source and can be exported as vector PDF and SVG.

| What to look for | Preview |
| --- | --- |
| Graphical answer choices, multiple blanks, and multi-part questions | [Sample exam](previews/exam.pdf) · [Worked solutions](previews/solutions.pdf) · [Answer sheet](previews/answersheet.pdf) |
| Consistent notation across handouts and exams | [Sample handout](previews/handout.pdf) · [Printed notation guide](previews/symbols.pdf) |
| Projection and hidden lines | [Cone viewed at 22° elevation](previews/cone.svg) · [Stepped solid with a partly hidden edge](previews/occlusion.svg) |

## Upgrading to v0.4.0

[Operators and fractions](previews/operators.pdf) · [Editable TeX](skills/chinese-math-exam-style/assets/examples/operators.tex)

Compound fractions use 100%, 88% and then 80% of local size. Operators in scripts retain their display shape at the font’s native script size. Closed integrals use side labels for short boundaries and centered labels for long conditions. Write explicit signs for directional infinity, including series and sequences. Preserve original definitions and non-directional symbols.

[Subject specimens](previews/subjects.pdf) · [Command catalog](skills/chinese-math-exam-style/assets/commands.json)

The `cme-math` entry point now loads five modules. Load `cme-symbols`, `cme-geometry`, `cme-calculus`, `cme-algebra` or `cme-probability` separately for a smaller setup. Keep the whole style directory together. Use `\CMEpartial` for upright partial derivatives while preserving native `\partial` for boundaries. Ordinary multiple CME integrals use centered limits in display style. Use `\nolimits` to retain side labels.


Use LuaLaTeX with the `cmeexam` class built on `ctexart` and `exam-zh-choices`. Standard math commands keep their Unicode math behavior. For manuscripts written specifically for v0.1.0, change geometric `\sim` to `\CMEsim` and ordinary `\sim*` to `\sim` in a single pass. Check the mathematical context before editing other sources. See the [migration guide](skills/chinese-math-exam-style/references/migration.md) or keep using [v0.1.0](https://github.com/frangled123/chinese-math-exam-style/releases/tag/v0.1.0).

## Install and use the skill

Download and unzip the skill archive. Place the extracted `chinese-math-exam-style` folder in your Codex user skills directory, usually `~/.codex/skills/`. If you cloned this repository, copy `skills/chinese-math-exam-style` instead. With another AI that can read local files, ask it to read `SKILL.md` in the extracted folder before giving it your problems. The skill instructions and sample materials are in Chinese. [Download the v0.4.0 skill archive](https://github.com/frangled123/chinese-math-exam-style/releases/download/v0.4.0/chinese-math-exam-style-v0.4.0.zip)

In a new Codex session, try either of these prompts.

> Use $chinese-math-exam-style to typeset the following three problems as a Chinese A4 worksheet. Put the worked solutions in a separate PDF. Draw a general configuration wherever the givens allow it, and give me the editable source and PDFs.

> Use $chinese-math-exam-style to draw a right circular cone. Keep the major axis of the projected base horizontal, mark the height, and show the cone at two elevations. Export the diagrams as PDF and SVG.

## Build the samples in a fresh directory

Install Python 3.9+, TeX Live or MacTeX with Chinese language support, and Poppler. All documents and figures use LuaLaTeX with LuaTeX-ja. For the default installation path, run the following commands.

```sh
SKILL="$HOME/.codex/skills/chinese-math-exam-style"
python3 "$SKILL/scripts/build.py" init my-exam
python3 "$SKILL/scripts/build.py" samples my-exam
python3 "$SKILL/scripts/check.py" my-exam/out
```

The editable manuscripts are in `my-exam`. The `out` folder contains seven PDFs covering the exam, solutions, answer sheet, handout, notation guide, subject specimens and operators. The `out/figures` folder contains eight diagrams in both PDF and SVG. You can also point `SKILL` at the extracted skill folder. To build your own figure and include it in an exam, run these commands with your filenames.

```sh
python3 "$SKILL/scripts/build.py" tex diagram.tex --svg -o output/figures
python3 "$SKILL/scripts/build.py" tex exam.tex -I output/figures -o output
```

## Notation and drawing conventions

- Problems, answer choices, solutions, and figure labels share the same symbol definitions. Use `\sim` for ordinary tilde relations, including asymptotic equivalence and probability distributions. For geometric similarity, congruence and slanted parallel lines, use `\CMEsim`, `\CMEcong` and `\CMEparallel`. Use `\CMEint` for an upright integral. The closed forms `\CMEoint`, `\CMEoiint` and `\CMEoiiint` draw centered circles in all four math styles. [Typesetting and notation](skills/chinese-math-exam-style/references/typography.md)
- When the givens allow a general configuration, choose one that makes this clear. Place each point label close to its point and clear of nearby lines. Inspect the glyphs in both the standalone figure and the printed page. [Plane geometry and labels](skills/chinese-math-exam-style/references/plane-geometry.md)
- The solid geometry renderer splits an edge into visible and hidden segments wherever a surface obscures it. It supports cabinet projection, isometric projection, and orthographic views with adjustable elevation. The 22° elevation in the cone example is a parameter you can change. [Solid geometry and hidden lines](skills/chinese-math-exam-style/references/solid-geometry.md) · [Checking the printed result](skills/chinese-math-exam-style/references/print-checks.md)

## License

Fred Cheung's skill, templates, original examples, and hidden-line extension are licensed under the MIT License. The typesetting conventions reflect editorial practice for Chinese school and university math exams. Third-party packages and fonts retain their own licenses. [MIT License](LICENSE) · [Dependencies and credits](skills/chinese-math-exam-style/references/dependencies.md)
