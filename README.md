# 中国数学考试排版与绘图

简体中文 · [English](README.en.md)

为中文数学试卷、大学数学材料、解答、讲义和独立配图提供可复用的 AI 技能。试卷采用 A4 单栏、11pt 排版。已有讲义可以单独引入数学符号或配图，沿用自己的页面设置。每幅图都保留可编辑的 TeX 源稿，可导出矢量 PDF 和 SVG。

| 想先看什么 | 成品 |
| --- | --- |
| 图形选择题、多空与分问 | [原创样卷](previews/exam.pdf) · [配套解答](previews/solutions.pdf) · [答题卡](previews/answersheet.pdf) |
| 讲义与试卷共用数学记号 | [讲义样张](previews/handout.pdf) · [数学符号印样](previews/symbols.pdf) |
| 立体图的视角与遮挡 | [22° 俯角圆锥](previews/cone.svg) · [一条棱局部被挡的台阶体](previews/occlusion.svg) |

## v0.4.0 升级

[两页运算符印样](previews/operators.pdf) · [可编辑源稿](skills/chinese-math-exam-style/assets/examples/operators.tex) · [字号、上下限与无穷大](skills/chinese-math-exam-style/references/operators.md)

繁分数按 100%、88%、80% 分层。大型运算符在角标内使用当前字体的普通角标字号。闭合积分短记号放右下，长条件放正下。有方向的无穷大写明正负，原题特殊约定优先。

[四页分科印样](previews/subjects.pdf) · [75 条命令与示例](skills/chinese-math-exam-style/references/commands.md) · [AI 语义判断](skills/chinese-math-exam-style/references/semantic-checks.md)

`cme-math` 统一加载 `cme-symbols`、`cme-geometry`、`cme-calculus`、`cme-algebra` 和 `cme-probability`。也可以按学科单独使用。`\CMEpartial` 表示直立偏导，`\partial` 保留原生边界符号。支持圆弧、分块虚线、矩阵转置、常用分布和专用讲义环境。展示公式的普通多重积分默认下置积分域。请完整更新样式目录。


LuaLaTeX 统一编译所有示例。新文档类 `cmeexam` 使用 `ctexart` 和 `exam-zh-choices`，纸张、栏距和数学符号分别设置。标准数学命令保持原有含义。旧稿请先读[迁移说明](skills/chinese-math-exam-style/references/migration.md)，也可继续下载 [v0.1.0](https://github.com/frangled123/chinese-math-exam-style/releases/tag/v0.1.0)。

## 安装与调用

下载并解压技能 ZIP，将得到的 `chinese-math-exam-style` 文件夹放入 Codex 的用户技能目录，通常为 `~/.codex/skills/`。从仓库安装时，复制 `skills/chinese-math-exam-style` 即可。使用其他能读取本地文件的 AI 时，可让它先读解压目录中的 `SKILL.md`，再给它自己的题稿。[下载 v0.4.0 技能包](https://github.com/frangled123/chinese-math-exam-style/releases/download/v0.4.0/chinese-math-exam-style-v0.4.0.zip)

在任意项目里新开 Codex 会话，可以直接输入下面的请求。

> 用 $chinese-math-exam-style 把下面三道题排成一张 A4 练习卷，解答另存。几何图按题设画出一般情形，给我可编辑的题稿和 PDF。

> 用 $chinese-math-exam-style 单独画一个直圆锥。让底面椭圆的长轴水平，标出高，试两个俯角，导出 PDF 和 SVG。

## 在空目录试排

需要 Python 3.9+、含中文组件的 TeX Live 或 MacTeX，以及 Poppler。试卷、答题卡、讲义与所有配图统一用 LuaLaTeX。按默认路径安装后，运行下列命令。

```sh
SKILL="$HOME/.codex/skills/chinese-math-exam-style"
python3 "$SKILL/scripts/build.py" init 我的试排
python3 "$SKILL/scripts/build.py" samples 我的试排
python3 "$SKILL/scripts/check.py" 我的试排/out
```

`我的试排` 中是可编辑稿件。`out` 中有试卷、解答、答题卡、讲义、符号印样、分科印样、运算符印样七份 PDF，`out/figures` 中有八幅图各自的 PDF 与 SVG。也可将 `SKILL` 指向解压所得的技能目录。已有自己的题稿和配图时，可逐份编译。

```sh
python3 "$SKILL/scripts/build.py" tex 几何图.tex --svg -o 成品/图
python3 "$SKILL/scripts/build.py" tex 练习卷.tex -I 成品/图 -o 成品
```

## 符号与绘图约定

- 题干、选项、解答和图内共用数学符号定义。普通波浪关系用 `\sim`，几何相似用 `\CMEsim`，几何全等用 `\CMEcong`，斜平行用 `\CMEparallel`。直立积分写 `\CMEint`。闭合积分写 `\CMEoint`、`\CMEoiint`、`\CMEoiiint`，圆心随字号和竖笔位置对齐。[排版与符号](skills/chinese-math-exam-style/references/typography.md)
- 题设允许一般位置时，选取能看出一般性的构图。点名靠近所属点并避开图线，在单图和嵌入后的题页上都核对实际字形。[平面图与标签](skills/chinese-math-exam-style/references/plane-geometry.md)
- 立体图按遮挡面把同一条棱切分为实线段和虚线段。可选标准斜二测、正等测或可调俯角的正投影。圆锥样图的 22° 是一个可调整的取景参数。[立体几何与消隐](skills/chinese-math-exam-style/references/solid-geometry.md) · [成品核验](skills/chinese-math-exam-style/references/print-checks.md)

## 许可

Fred Cheung 的技能、模板、原创示例与三维消隐扩展采用 MIT 许可。排版约定来自中文数学试卷、大学数学材料的编校实践。第三方宏包及字体沿用各自许可。[MIT 许可](LICENSE) · [依赖与来源](skills/chinese-math-exam-style/references/dependencies.md)
