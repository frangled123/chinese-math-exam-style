# 试卷、讲义与数学符号

## 在材料中接入

新试卷沿用 A4 单栏、11pt、22mm 页边距，西文用 TeX Gyre Termes，数学用 XITS Math，中文用 Fandol。用 LuaLaTeX 编译。样卷和解答使用同一套版式，可分别修改加入正文的题目和答案。[试卷入口](../assets/examples/exam.tex) · [题目](../assets/examples/paper/questions.tex) · [答案](../assets/examples/paper/answers.tex)

~~~tex
\documentclass[a4paper,11pt,oneside]{cmeexam}
\begin{document}
\CMEtitle{数学练习}
\CMEsection{一、填空题}
\begin{CMEquestion}{1}
设 $a=\CMEfloor{-1.2}$，则 $a^2=$\underline{\hspace{3em}}．
\end{CMEquestion}
\end{document}
~~~

在已有讲义中，用原文档类加载 `cme-math` 即可接入数学符号。标题、页面、页码和正文的文字字体由讲义自行决定。包会加载 Unicode 数学和 XITS Math。希望保留自选数学字体时，可在加载后以 `\setmathfont` 指定，并复查向量、直立希腊字母和关系符号的字形。单独绘图的导言区加载 `cme-figure`，它也加载相同的数学定义。[讲义接入示例](../assets/examples/handout.tex) · [实印符号表源文件](../assets/examples/symbols.tex)

## 按数学含义录入

v0.4.0 的[通用规范](general-math.md)和[命令手册](commands.md)列出分科用法。只加载数学记号用 `\usepackage{cme-math}`，单独使用某一模块时不要求加载文档类。

| 含义 | 可直接使用的写法 | 容易混淆之处 |
|---|---|---|
| 普通波浪关系（默认） | `a\sim b`、`X\sim \mathcal{N}(0,1)`、`\sin x\sim x`（`x\to0`） | 一般等价关系、概率分布、渐近关系等一律写 `\sim`。 |
| 几何平行、相似、全等 | `AB\CMEparallel CD`、`\triangle ABC\CMEsim\triangle DEF`、`\triangle ABC\CMEcong\triangle DEF` | 几何相似必须用 `\CMEsim`。数论和代数中保留标准 `\cong`。相似与全等都要核对对应顶点的次序。 |
| 真包含、可含等号的包含 | `A\subset B`、`A\subseteq B` | 先确定题设是否允许两集合相等。 |
| 不等号与取整 | `\leqslant`、`\geqslant`、`\CMEfloor{-1.2}=-2` | 地板函数取不超过自变量的最大整数。区间、分组或面积的方括号保留原义。 |
| 虚数单位、自然常数、圆周率 | `\iu`、`\eu`、`\uppi` | 编号或求和下标 `i`、离心率 `e` 等变量保持斜体。其他希腊字母依其含义定体。 |
| 微分、积分、算子 | `\CMEint_^1 2x\dif x`、`\sin x`、`\operatorname{Im}z` | `\CMEint` 单独使用 `cmupint` 字体，标准 `\int` 保留原状，微分前由 `\dif` 处理间距。乘积中的变量 `d` 用斜体。 |
| 闭合曲线与曲面 | `\CMEoint_L f\dif s`、`\CMEoiint_{\Sigma} f\dif S` | 闭合三重积分写 `\CMEoiiint_V`。普通二重、三重积分写 `\CMEiint`、`\CMEiiint`。 |
| 常用对数与反三角函数 | `\lg x`、`\ln x`、`\log_a x`、`\arcsin x`、`\arccos x`、`\arctan x` | 常用对数底为 10。反三角函数取主值，若求所有角，写三角方程并交代角的范围。 |
| 排列、组合 | `\CMEperm{n}{r}`、`\CMEcomb{n}{r}` | 正体 A、C 的下标是总数，上标是所取个数。点名或概率中的 P 按其本义保留。 |
| 单字母向量、零向量 | `\CMEvec{a}_i`、`\CMEzero` | 向量字母用粗斜体，零向量中的 0 为粗正体，索引和分量依各自含义排。 |
| 有向线段、长度、点名 | `\overrightarrow{AB}`、`AB`、`A` | 点的位置向量可用粗斜体，点名字母保持普通斜体。矩阵用粗斜体字母，矩阵元素单独判断。 |
| 数集与约定 | `\mathbb N`、`\mathbb Z`、`\mathbb R` | 本套样式沿用自然数含 0 的约定。求正整数可直接写“正整数”，原题另有约定时遵从其定义。 |

同一题的正文、图形选项、坐标刻度、题图和解图应共用这些定义。几何相似与全等符号由 `cme-math` 用 `pict2e` 绘成矢量路径，自动提取 PDF 文字时可能看不到它。放大比较印样中的几何相似号、普通波浪号和斜平行号，再核题中实际字形。

### 闭合积分

普通多重积分展示时共享区域居下。一重和累次积分用侧标。带圈的一重、二重、三重积分用右下短记号或正下长条件。详见[排版方法](operators.md)。

排版规范使用直立积分与单个正圆。独立公式、行内、上下标和二级上下标分别取值，按当前积分字形的宽度、高度和深度计算圆心。保留 `\oint`、`\oiint`、`\oiiint` 的原生样式。已有稿件中以 `\tikzoint`、`\tikzoiint` 绘制的闭合积分，核实含义后依次改用 `\CMEoint`、`\CMEoiint`。显式顺逆时针箭头等特殊记号要另行核对，不省略方向信息。

## 试卷与答题卡参数

默认页面是 A4 单栏。可在导言区用 `\CMEgeometry{paperwidth=420mm,paperheight=297mm,margin=18mm}` 改为 A3 横向，`\CMEcolumns{8mm}` 设置栏距及分隔线。正文用 `multicols*` 环境指定两栏。分组标题可写入首题的可选参数，如 `\begin{CMEquestion}[\CMEsection{一、填空题}]{1}`，减少孤立标题。

答题卡额外加载 `cme-answersheet`。每页调用一次 `\CMEanswerpage{…}`。`\CMElabel{x}{y}{宽度}{对齐}{灰度}{字号}{内容}` 的位置、宽度及字号均按毫米计，原点在纸张左上角，y 向下。对齐取 l、c 或 r，灰度从 0 黑色到 1 白色。画框用原生 `\put(x,-y)`。[对应样卷的答题卡](../assets/examples/answersheet.tex)

## 题型、文字与分页

- 按原来的题序、作答对象和选项编号排印。多空题保留每一空，逐项判断或分类用普通编号列表。题册与解答分别排版，题册中只放解题所给的图形和标记。
- 文字选项和图形选项均使用 `exam-zh-choices` 提供的 `choices` 环境，每项一个 `\item`。例如 `[label=\Alph*．,max-columns=4]` 让短项自动排成合适的列数。四幅较大的选项图可用 `[columns=2,label-pos=left]` 排成两行两列，按自然大小嵌入。逐项检查列宽、选项标签的对应及印刷字号。
- 中文正文用全角句点“．”。数学环境中的中文标点放入 `\text{…}`。行内公式保持原生尺寸，需要展示样式时单独写 `\displaystyle`，长公式在等号、递推关系或分支边界处拆行，保持运算符对齐。
- `CMEquestion` 将能放下一页的题干和配图一起排。跨页长题可在段落、公式或小问之间断开。独立矢量 PDF 以 `\includegraphics{文件名.pdf}` 原寸嵌入，过宽时改几何尺度并重新生成，保留标签字号。
- 校录旧题先核原始条件和说明。题意有多种读法时，把影响求解的条件单独列给出题者。解答按当前题面推导，复核定义域、端点、退化情形和可达性。答案选项应唯一，多选题则逐项检验。
