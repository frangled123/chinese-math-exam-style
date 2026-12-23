# 微积分排版规范

## 必须遵守

- 有方向的无穷大必须显式标注正负，包含数列、级数与反常积分。原题约定及非方向记号见[无穷大的含义](operators.md)。

- 微分使用 `\dif`，偏导使用 `\CMEpartial`，增量使用 `\CMEDelta`。距离 d、平面名 π、普通字母 Δ、判别式与边界 `\partial D` 依据题意保留。偏导和边界可以出现在同一公式中。
- 低阶导数用一至三个撇号。四阶及以上优先写 `f^{(n)}(x)`。左右导数写 `f'_{-}(x_0)`、`f'_{+}(x_0)`。高阶微分形如 `\frac{\dif^n y}{\dif x^n}`。混合偏导保留教材规定的求导顺序，不能交换次序后假定相等。
- 直立积分使用 `\CMEint`、`\CMEiint`、`\CMEiiint` 和 `\CMEiiiint`。仅在题意包含闭合时使用 `\CMEoint`、`\CMEoiint`、`\CMEoiiint`。核对积分域、重数、方向与积分次序。弧长、面积、体积写 `\dif s`、`\dif S`、`\dif V`。向量微元写 `\dif\CMEvec{S}`。外积写 `\dif x\wedge\dif y`。积分常数 C 保持普通数学字母。

## 推荐写法

- 参照[运算符与角标](operators.md)。一重与累次积分用侧标，普通多重积分共享的积分域居下。闭合曲线、曲面与三重积分均按条件长度选择位置。尊重显式 `\limits`、`\nolimits` 和 `\displaylimits`。
- 写全极限过程及左右方向。区分 `+\infty`、`-\infty` 和 `\infty`。上下极限可用 `\varlimsup`、`\varliminf` 或 `\limsup`、`\liminf`。区分 `o(x)`、`O(x)`、`\mathcal{O}(x)`。Fourier 展开中的 `\sim` 不擅改为等号。
- 累次积分的内外层上下限各自对应变量。角标中的大运算符保留展示字形，按该层的普通角标字号缩放。避免散布手工缩放和固定偏移。反常积分保留瑕点、无穷端点和极限方向。
- 方向导数中的方向向量用粗斜体。向量分析可写 `\CMEnabla`，或正体 `\CMEgrad`、`\CMEdiv`、`\CMErot`、`\CMEcurl`。旋度名称按教材确定。

## 可选命令

`\CMEderiv[2]{y}{x}`、`\CMEpderiv[2]{z}{x}` 省略方括号时为一阶，完整分式同样可用。混合偏导用完整分式。`\CMEeval{\CMEpderiv{f}{x}}{\substack{x=1\\y=2}}` 可排多条件求值。`\CMEjacobian{x,y}{u,v}` 保留符号，需要绝对值时外加 `\CMEabs{…}`。
