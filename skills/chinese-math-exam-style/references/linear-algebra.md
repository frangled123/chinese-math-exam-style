# 线性代数排版规范

## 必须遵守

- 单字母向量和矩阵本体采用粗斜体。示例为 `\CMEvec{\alpha}_i`、`\CMEvec{x}` 和 `\CMEmat{A}`。基向量 i、j、k 与虚数单位、下标分开。矩阵元素 `a_{ij}`、普通标量、特征值、编号、指数、运算符和等号保持各自字形。勿整式加粗。
- 零向量写 `\CMEzero`。零矩阵按课本选 O 或 0，单位矩阵选 E 或 I。`\CMEzeromat` 选择粗斜体 O，`\CMEidentity` 选择粗斜体 E。
- 转置优先用无衬线正体 `^{\mathsf{T}}` 或后缀 `\CMEtranspose`。逆矩阵的 `^{-1}` 保持普通字重。伴随矩阵与共轭转置可能共用星号，须查原题定义。矩阵相似一律使用普通 `\sim`。

## 推荐与可选

用 `\cdot`、`\times` 和方括号区别点积、叉积和混合积。内积可用原书的圆括号或 `\CMEinner{u}{v}`。向量范数可用 `\CMEnorm{x}`。

矩阵默认圆括号。导言区 `\CMEmatrixstyle{square}` 使用方括号，`\CMEmatrixstyle{round}` 恢复圆括号。仅作用于 `\CMEmatrix`、`\CMEblockmatrix`、`\CMEaugmented`。已有 `pmatrix`、`bmatrix`、`vmatrix` 保留原本定界符。方程组按等号、系数和常数列对齐。

~~~tex
\CMEblockmatrix{rr:rr}{1&2&3&4\\5&6&7&8\\\CMEhdash 0&0&1&0\\0&0&0&1}
\qquad \CMEmat{A}\CMEtranspose\CMEmat{A}
~~~

列格式仅用 l、c、r，单竖线表示实线，冒号表示虚线。换行后写 `\CMEhdash` 加水平虚线，`\hline` 加实线。用 `\xrightarrow{r_2-r_1}` 等说明初等行列变换。行列式用竖线，余子式与代数余子式分别保留元素下标。秩、迹和对角矩阵可用 `\CMErank`、`\CMEtrace`、`\CMEdiag`。教材的 `r(A)` 同样有效。
