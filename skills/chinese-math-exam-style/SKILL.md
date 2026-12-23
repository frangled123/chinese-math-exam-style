---
name: chinese-math-exam-style
description: 排版中文数学试卷、大学数学材料、解答和讲义，用 LuaLaTeX 绘制可编辑的平面、函数与立体几何图，或校核已有 PDF 的数学符号、标签和遮挡。适用于中文数学考试印刷风格、图形选项和单题配图。
license: MIT
---

# 中国数学考试排版与绘图

按用户提供的题面、题型和目的选择入口。所有路径均相对此技能目录。新稿保存在用户的项目中，编译脚本会从所在技能目录加载样式与三维模块。

**v0.4.0 全部使用 LuaLaTeX。保留 LaTeX 标准命令的含义与字形。**

- 概率分布、渐近等价和普通关系写 `\sim`。几何相似必须写 `\CMEsim`，几何全等写 `\CMEcong`，几何斜平行写 `\CMEparallel`。适用于题干、小问、选项、答案、解析、表格及图内标记。
- 直立积分写 `\CMEint`，微分写 `\dif`。闭合曲线、闭合曲面及带圈三重积分分别写 `\CMEoint`、`\CMEoiint`、`\CMEoiiint`。只有原式带闭合含义才加圈，保留方向、积分域和上下限。斜线不等号直接写 `\leqslant`、`\geqslant`。禁止用宏重定义标准符号来套用考试样式。
- 先判断原稿的数学语义。普通 LaTeX 中的 `\sim` 不自动改写。已确认使用 v0.1.0 的旧稿按[迁移说明](references/migration.md)处理。上下文不足时保留原稿，标明需要核对的题号。

- 行内大运算符默认局部展示。繁分数用 `\CMEfrac`，含大运算符的角标随普通角标缩放。闭合积分的短边界在右下，长条件放正下。先读[大小、位置与无穷方向](references/operators.md)，参照[可编辑印样](assets/examples/operators.tex)排版。
- 新稿所有有方向的无穷大写 `+\infty` 或 `-\infty`，含数列、级数、连乘和集合。原题约定优先，范数、复无穷远点等无方向记号保留。禁止全局替换。行内复杂自然指数可酌用 `\exp`，保留幂式合规。
- 偏导写 `\CMEpartial`，边界保留 `\partial`。增量写 `\CMEDelta`，普通变量或判别式保留原义。矩阵可写 `\CMEmat{A}`，向量写 `\CMEvec{\alpha}`。只加粗数学对象，转置用无衬线正体 T。
- 开始前读[通用规范](references/general-math.md)和[AI 语义与校验](references/semantic-checks.md)。严格区分必须、推荐、可选和模板四类规则。清晰等效的标准写法允许保留。
- 按材料选读[几何](references/geometry-notation.md)、[微积分](references/calculus.md)、[线性代数](references/linear-algebra.md)、[概率统计](references/probability.md)、[试卷与讲义](references/layout.md)。[命令手册](references/commands.md)与 `assets/commands.json` 列出全部输入示例。原始学科约定与题意优先。

| 当前工作 | 使用方法 |
| --- | --- |
| 排一份试卷或解答册 | 从 `assets/examples/exam.tex` 或 `solutions.tex` 取版式。对照[排版与符号](references/typography.md)保留题号、填空、选项及每问的作答对象，分别生成学生用卷和解答。 |
| 排答题卡 | 按 `assets/examples/answersheet.tex` 逐题核对选项、空数及作答区，使用 `cme-answersheet` 保存纸面坐标。 |
| 给已有讲义统一记号或插图 | 保留原文档类、标题和页面设置，接入 `cme-math`，参看 `assets/examples/handout.tex`。需要图时按原尺寸嵌入生成的 PDF。 |
| 画平面几何、函数或图形选项 | 读[平面配图与标签](references/plane-geometry.md)，从 `plane.tex`、`function.tex` 或 `option-a.tex` 选接近的模型。把题设中的几何关系落实为坐标或构造，再设定显示范围和标签。 |
| 画多面体或回转体 | 读[立体几何与消隐](references/solid-geometry.md)。输入三维点、遮挡面和边，选择投影，按深度自动拆分虚实。圆锥例中的 22° 是一次视角选择。 |
| 核对实印效果 | 对照[成品核验](references/print-checks.md)检查独立图与嵌入后的题页。以 PDF/SVG 的实际字形、图线和相互位置作为依据。 |

试排使用 Python 3.9+、带中文组件的 TeX Live 或 MacTeX 和 Poppler。[完整的工具与字体清单](references/dependencies.md)

例题文件均在 `assets/examples/`。新建样例项目时，将 `SKILL` 指向当前 `SKILL.md` 所在目录，在终端运行以下命令。

```sh
python3 "$SKILL/scripts/build.py" init 我的试排
python3 "$SKILL/scripts/build.py" samples 我的试排
python3 "$SKILL/scripts/check.py" 我的试排/out
```

只编当前任务需要的稿件时可直接处理已有源文件。试卷、答题卡、讲义和独立图均可在首行写 `% !TeX program = lualatex`。`-I` 指向已经编好的配图目录。

```sh
python3 "$SKILL/scripts/build.py" tex 图.tex --svg -o 成品/图件
python3 "$SKILL/scripts/build.py" tex 试卷.tex -I 成品/图件 -o 成品
```

题设允许一般位置时，选能看出一般性的构型；题设给出的等长、垂直、相切和对称要准确体现。题图只展示作答前已知的构造，解答需要的辅助线另放解图。提交前同时核对题面、选项、图内记号和最终页面；发现会改变题意的歧义时保留原文并指出需要厘清的条件。
