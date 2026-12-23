# 数学命令参考手册

v0.4.0 共 75 个入口。加载 `cme-math` 可使用全部入口，也可单独加载对应模块。每个学科模块按需引入通用符号。示例放入数学环境，花括号包住必需参数。

偏导和增量的专用字形分别是 `\CMEpartial` 与 `\CMEDelta`。原生 `\partial`、`\Delta` 不受影响。导数命令的可选方括号表示阶数，根式的可选方括号表示根指数。转置和伴随为后缀。

## 通用　`cme-symbols`

| 命令 | 用途 | 示例 |
| --- | --- | --- |
| `\eu` | 自然常数 | `\eu` |
| `\iu` | 虚数单位 | `\iu` |
| `\uppi` | 圆周率 | `\uppi` |
| `\dif` | 微分 | `\dif x` |
| `\CMEunit` | 单位 | `\CMEunit{cm}` |
| `\CMEperm` | 排列 | `\CMEperm{n}{r}` |
| `\CMEcomb` | 组合 | `\CMEcomb{n}{r}` |
| `\CMEfloor` | 向下取整 | `\CMEfloor{x}` |
| `\CMEceil` | 向上取整 | `\CMEceil{x}` |
| `\CMEabs` | 绝对值 | `\CMEabs{x}` |
| `\CMEnorm` | 范数 | `\CMEnorm{x}` |
| `\CMEset` | 集合 | `\CMEset{x\mid x>0}` |
| `\CMEinner` | 内积 | `\CMEinner{x}{y}` |
| `\CMEsqrt` | 根式 | `\CMEsqrt[3]{x+1}` |
| `\CMElcm` | 最小公倍数 | `\CMElcm(a,b)` |
| `\CMEsgn` | 符号函数 | `\CMEsgn(x)` |
| `\arccot` | 反余切 | `\arccot x` |
| `\arsinh` | 反双曲正弦 | `\arsinh x` |
| `\arcosh` | 反双曲余弦 | `\arcosh x` |
| `\artanh` | 反双曲正切 | `\artanh x` |
| `\arcoth` | 反双曲余切 | `\arcoth x` |

## 几何　`cme-geometry`

| 命令 | 用途 | 示例 |
| --- | --- | --- |
| `\CMEsim` | 几何相似 | `\triangle ABC\CMEsim\triangle DEF` |
| `\CMEcong` | 几何全等 | `\triangle ABC\CMEcong\triangle DEF` |
| `\CMEparallel` | 斜平行号 | `AB\CMEparallel CD` |
| `\CMEparallelogram` | 平行四边形 | `\CMEparallelogram ABCD` |
| `\CMEarc` | 圆弧 | `\CMEarc{ABC}` |
| `\CMEangle` | 向量夹角 | `\CMEangle{a}{b}` |

## 微积分　`cme-calculus`

| 命令 | 用途 | 示例 |
| --- | --- | --- |
| `\CMEpartial` | 直立偏导 | `\CMEpartial` |
| `\CMEDelta` | 增量 | `\CMEDelta x` |
| `\CMEnabla` | 粗直立算子 | `\CMEnabla` |
| `\CMEderiv` | 普通导数 | `\CMEderiv[2]{y}{x}` |
| `\CMEpderiv` | 偏导数 | `\CMEpderiv[2]{f}{x}` |
| `\CMEeval` | 指定点求值 | `\CMEeval{f(x)}{x=1}` |
| `\CMEjacobian` | 雅可比行列式 | `\CMEjacobian{x,y}{u,v}` |
| `\CMEgrad` | 梯度 | `\CMEgrad f` |
| `\CMEdiv` | 散度 | `\CMEdiv F` |
| `\CMErot` | 旋度 | `\CMErot F` |
| `\CMEcurl` | 旋度 | `\CMEcurl F` |
| `\CMEdiam` | 直径 | `\CMEdiam D` |
| `\CMEpunctured` | 去心邻域 | `\CMEpunctured{x_0}` |
| `\CMEint` | 一重积分 | `\CMEint_a^b` |
| `\CMEiint` | 二重积分 | `\CMEiint_D` |
| `\CMEiiint` | 三重积分 | `\CMEiiint_\Omega` |
| `\CMEiiiint` | 四重积分 | `\CMEiiiint_V` |
| `\CMEoint` | 闭合曲线积分 | `\CMEoint_L` |
| `\CMEoiint` | 闭合曲面积分 | `\CMEoiint_\Sigma` |
| `\CMEoiiint` | 带圈三重积分 | `\CMEoiiint_V` |
| `\CMEfrac` | 繁分数 | `\CMEfrac{1}{1+\CMEfrac{1}{n}}` |
| `\CMEupper` | 含大运算符的上标 | `x^{\CMEupper{\sum_{k=1}^n a_k}}` |
| `\CMElower` | 含大运算符的下标 | `F_{\CMElower{\CMEint_0^1 t\dif t}}(x)` |
| `\CMEtallint` | 高分式前的定高积分号 | `\CMEtallint_0^1\CMEbody{\CMEfrac{t}{1+t^2}}\dif t` |
| `\CMEbody` | 居中并加圆括号的被积式 | `\CMEbody{\CMEfrac{a}{b}}` |

[繁分数、角标、积分与方向的用法](operators.md)

## 线性代数　`cme-algebra`

| 命令 | 用途 | 示例 |
| --- | --- | --- |
| `\CMEvec` | 向量 | `\CMEvec{\alpha}` |
| `\CMEzero` | 零向量 | `\CMEzero` |
| `\CMEmat` | 矩阵字母 | `\CMEmat{A}` |
| `\CMEtranspose` | 转置 | `\CMEmat{A}\CMEtranspose` |
| `\CMEadjugate` | 伴随矩阵 | `\CMEmat{A}\CMEadjugate` |
| `\CMEidentity` | 单位矩阵 | `\CMEidentity_n` |
| `\CMEzeromat` | 零矩阵 | `\CMEzeromat` |
| `\CMErank` | 秩 | `\CMErank(A)` |
| `\CMEtrace` | 迹 | `\CMEtrace(A)` |
| `\CMEdiag` | 对角矩阵 | `\CMEdiag(a,b)` |
| `\CMEaugmented` | 增广矩阵 | `\CMEaugmented{\CMEmat{A}}{\CMEvec{b}}` |
| `\CMEmatrix` | 矩阵 | `\CMEmatrix{a&b\\c&d}` |
| `\CMEblockmatrix` | 分块矩阵 | `\CMEblockmatrix{c:c}{1&2\\\CMEhdash 3&4}` |

## 概率统计　`cme-probability`

| 命令 | 用途 | 示例 |
| --- | --- | --- |
| `\CMEprob` | 概率 | `\CMEprob{A\mid B}` |
| `\CMEexpect` | 期望 | `\CMEexpect{X}` |
| `\CMEvar` | 方差 | `\CMEvar{X}` |
| `\CMEcov` | 协方差 | `\CMEcov{X}{Y}` |
| `\CMEcorr` | 相关系数 | `\CMEcorr{X}{Y}` |
| `\CMEnormal` | 正态分布 | `\CMEnormal{\mu}{\sigma^2}` |
| `\CMEbinomial` | 二项分布 | `\CMEbinomial{n}{p}` |
| `\CMEpoisson` | 泊松分布 | `\CMEpoisson{\lambda}` |
| `\CMEuniform` | 均匀分布 | `\CMEuniform{a}{b}` |
| `\CMEexponential` | 指数分布 | `\CMEexponential{\lambda}` |

## 局部修饰和标准语法

`\CMEhdash` 仅在 `\CMEblockmatrix` 内紧跟换行使用。`\CMEmatrixstyle{square}` 仅用于版面设置。函数可写 `\operatorname{sgn}` 等正体算子。上下极限支持 `\varlimsup`、`\varliminf`。长箭头支持 `\xrightarrow`、`\xleftarrow`、`\xlongequal`。标准命令由 LuaLaTeX、amsmath 和 unicode-math 提供，库仅在缺少名称时补充兼容写法。
