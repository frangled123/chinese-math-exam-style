# 升级到 v0.4.0

保留原稿、样式和已定稿 PDF。整体更新技能后，先编译 `operators.tex`。新增命令按需用于新排材料。标准命令保留原义，旧稿无需全局替换。三个闭合积分的短记号改用侧标，较长的关系条件放正下。保留原来的位置可显式写 `\limits`、`\nolimits`、`\displaylimits`。按[运算符规范](operators.md)逐项核对无穷大的原始约定。

## 从 v0.2.x 升级到 v0.3.0

请整体更新技能，手工打包时复制 `assets/tex` 中的所有依赖。入口 `cme-math` 现加载五个模块。手稿已有自定义数学字体时保留原设置。独立多重积分的域改为下置，需要保持旧侧标时显式写 `\nolimits`。分块矩阵的虚线用专用命令。已有样稿若定义同名 CME 命令，请先改名。原生偏导、积分和关系命令保留原义。

## 从 v0.1.0 升级到 v0.2.0

先备份旧稿和对应 PDF。查阅原导言区和样式版本，确认哪些符号经过重定义。普通 LaTeX 稿件中的 `\sim` 通常表示波浪关系，不能按旧版几何规则批量替换。

## 编译和导言区

1. 使用 LuaLaTeX，首行可写 `% !TeX program = lualatex`。新试卷用 `\documentclass[a4paper,11pt,oneside]{cmeexam}`，移除旧 `exam-zh` 文档类、重复加载的 `cme-exam` 及旧 `\examsetup` 设置。试卷仍需 TeX Live 的 `exam-zh-choices` 选项模块。
2. 选择题沿用 `choices`。题组和页面见[排版说明](typography.md)。旧类的其他专用环境需逐个核对。讲义可保留原文档类并单独加载 `cme-math`，配图加载 `cme-figure`。
3. 不额外加载 `exam-zh-symbols` 或 `cmupint.sty`。它们可能重定义标准命令。用 `\displaystyle` 指定需要放大的行内公式。删除旧中间文件或在新目录构建。

## 数学命令

下表仅适用于已确认使用 v0.1.0 的稿件。一次识别整个命令，避免先把 `\sim*` 改成 `\sim`，随后又误当成几何相似。注意命令后紧跟字母时必须留分隔空格。保留 `\simeq` 等名称不同的命令。

| 用途 | v0.1.0 | v0.2.0 |
| --- | --- | --- |
| 普通关系、分布、渐近 | `X\sim*N(0,1)` | `X\sim N(0,1)` |
| 几何相似 | `\triangle ABC\sim\triangle DEF` | `\triangle ABC\CMEsim\triangle DEF` |
| 斜平行号 | `AB\parallel CD` | `AB\CMEparallel CD` |
| 几何全等 | `\triangle ABC\cong\triangle DEF` | `\triangle ABC\CMEcong\triangle DEF` |
| 斜线不等号 | 被改写的 `\le`、`\leq`、`\ge`、`\geq` | `\leqslant`、`\geqslant` |
| 直立积分 | 被改写的 `\int`、`\iint`、`\oint` 等 | `\CMEint`、`\CMEiint`、`\CMEoint` 等 |

原生 `\parallel`、`\cong`、`\le`、`\ge`、`\int`、`\frac`、`\vec` 等均可照常使用。多重直立积分还支持 `\CMEiiint`、`\CMEiiiint`、`\CMEoiint`、`\CMEoiiint`。原来依赖星号切换关系符号的写法仅属于旧约定。新稿的星号遵循原生 TeX 规则。

最后检查数学语义、题图、选项表格、上下标和换页。几何相似、全等为矢量图形，需放大 PDF 查看。要精确复现未经迁移的原稿时，使用 [v0.1.0](https://github.com/frangled123/chinese-math-exam-style/releases/tag/v0.1.0) 和原来的工具链。
