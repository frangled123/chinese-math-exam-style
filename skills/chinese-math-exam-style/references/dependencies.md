# 依赖与来源

本技能整理自 Fred Cheung 的中文中学数学试卷编校实践。三维消隐扩展经作者授权收录，原为其 NHSML 项目的扩展；本版调整了查找路径、绘图默认值与示例。技能、原创模板和示例采用 [MIT 许可](../LICENSE)。第三方工具由使用者通过各自的发行版安装。

| 使用范围 | 依赖 |
| --- | --- |
| 编译工具 | Python 3.9 或更高版本、TeX Live/MacTeX。所有稿件用 LuaLaTeX（LuaHBTeX），需安装 LuaTeX-ja。 |
| 文档与字形 | `exam-zh` 中的 `exam-zh-choices`、`ctex`、`unicode-math`、`pict2e`、`cmupint` 字体、`geometry`、`fancyhdr`、`enumitem`、`multicol`、`standalone`、PGF/TikZ，配 TeX Gyre Termes、XITS 和 Fandol。试卷与讲义接入方式见排版说明。 |
| 立体图 | `lua-tikz3dtools` 提供投影所用的矩阵和向量。绘图模型和按遮挡分段的扩展随本技能提供。 |
| PDF 与 SVG | Poppler 负责 PDF 信息、字体、文字提取和单图 SVG 导出。单独生成 PDF 时只需相应的 TeX 环境。 |
| 可选墨迹检查 | `resvg` 与 Pillow；用于逐图比较标签与描边。 |

`exam-zh` 和 `lua-tikz3dtools` 的发行许可均为 LPPL 1.3c。其他宏包和字体的来源及许可可查各自 TeX Live 包说明。[exam-zh](https://ctan.org/pkg/exam-zh) · [lua-tikz3dtools](https://ctan.org/pkg/lua-tikz3dtools) · [TeX Live](https://tug.org/texlive/) · [Poppler](https://poppler.freedesktop.org/)
