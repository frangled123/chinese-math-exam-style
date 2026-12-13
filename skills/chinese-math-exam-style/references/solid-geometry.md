# 立体几何的视角与消隐

先写三维点和实体的面，再选能读清题设的平行投影。遮挡以不透明表面为准。视角改变后重新投影、比较深度，一条棱在不同区段可以呈现不同线型。

## 从独立图开始

用 LuaLaTeX 编译独立图，将同尺寸矢量 PDF 插入 LuaLaTeX 主文。以下两条命令从技能目录运行，将产物放在工作项目中。

```sh
python3 scripts/build.py tex assets/examples/cone.tex --svg -o /path/to/project/out
python3 scripts/build.py tex assets/examples/occlusion.tex --svg -o /path/to/project/out
```

复制示例到自己的工作目录后，把上面的输入路径换成该副本。脚本根据文件首行选择 LuaLaTeX，同时设置 `TEXINPUTS` 和 `LUAINPUTS`。若使用自己的构建工具，在这两个搜索路径中分别加入技能的 `assets/tex` 和 `assets/lua`，并保留 TeX 发行版的默认搜索路径。上游依赖由 TeX Live 提供。[lua-tikz3dtools](https://ctan.org/pkg/lua-tikz3dtools)

## 视角如何选

| 图的用途 | 设置 | 核对的几何关系 |
| --- | --- | --- |
| 多面体的标准斜二测 | `view=oblique,recede angle=45,recede scale=0.5` | 正面为 `xz` 平面，正 `y` 轴沿 45° 后退。同一单位在后退轴上投影为半长，正面的水平和竖直单位等长。 |
| 比较三个轴的缩短比例 | `view=isometric` | 三轴的单位长度有相同投影长度。 |
| 竖直放置的圆锥、圆柱或圆台 | `view=orthographic,azimuth=115,elevation=22,roll=0` | 无滚转时，水平底圆的椭圆长轴水平，旋转轴竖直。按题意调整俯角，兼顾底面深度和轴高。 |

俯角以水平面为基准。投影比例取 1、底圆半径为 $r$、轴高为 $h$ 时，在 $0<\alpha<90^\circ$ 下，底面椭圆的半轴为 $r$ 与 $r\sin\alpha$，轴高为 $h\cos\alpha$。圆锥示例的 22° 是这幅图的取景。若题设指定正视、俯视或截面，则按指定视图绘制。

## 建模及判读

- 在一个 `tikzpicture` 内先 `\HLSetup[...]`。用 `\HLVertex{M}{x,y,z}` 登记点，用 `\HLFace{A,B,C,D}` 按周界顺序登记共面的面。共边自动合并。只参与遮挡的面用 `\HLOccluder{A,B,C,D}`，额外的线段用 `\HLEdge{A}{B}`。最后调用一次 `\HLRender`，随后用 `\HLLabel[above left]{M}{$M$}` 标注。
- 给单条边设样式时，两个可选参数依次控制可见段、隐藏段。例如 `\HLEdge[cme auxiliary][cme auxiliary]{S}{O}` 会把整条轴高画成细虚线。用默认的 `\HLEdge{S}{O}` 可保留自动计算的虚实。需要有意省去某段时，在相应样式中写 `draw=none`。
- 台阶体示例有 10 个面，其中顶面含凹角。背后的长棱 $MN$ 在中央凸台的投影范围内用虚线，两端用实线。把 `\StepView` 从 `oblique` 改为 `orthographic` 可观察分界移动。切换后按新位置检查标签锚点。
- 多面体的每个面会三角化。程序先裁出线段与各三角形在图面上的重合区间，再比较这些区间内的深度，并合并被遮区间。允许按边界顺序给最外轮廓的简单凹面。有内孔的面先拆为几个简单面，自交轮廓先按真实表面分解。
- `\HLRevolvedSolid[z bottom=0,z top=3.35,radius bottom=2.15,radius top=0]` 建立轴平行于 $z$ 的圆锥，两个端面半径均为正时可表示圆柱或圆台。侧面和非零端盘都参与遮挡。`draw bottom rim=false`、`draw top rim=false` 只控制对应圆周的绘制。用 `\HLRevolvedVertex[radius=2.15,angle=1.14]{T}` 声明圆周上的固定点，`angle` 以弧度计。`azimuth`、`elevation` 和 `roll` 以度计。
- 轮廓母线按当前投影的切面条件确定，随相机和尺寸更新。只有轮廓有两个分支时才把左右切点用作不同的命名点。沿轴俯视或视线落在圆锥的切锥内部时，侧面通常没有独立的两条轮廓母线。顶点、圆心或题设指定点应显式登记。改视角后检查母线与椭圆在切点附近接续，并检查远近两段圆弧的虚实。
- 一般参数曲面由 `\HLSurface[...]` 采样成三角面，可与 `\HLCurve[...]` 一起使用。例如 `\HLSurface[u periodic=true,u samples=64,v min=0,v max=2,v samples=12]{return {cos(u),sin(u),v}}` 建立圆柱侧面；闭合实体还须登记端面。曲线用 Lua 的 `u`，曲面用 `u,v`。可用 `sin`、`cos`、`sqrt`、`pi` 等。临近相切时，增加曲面和相交曲线的采样数，再对照更细采样的切点、轮廓和短虚线段。多面体共面边优先保留可见的边界。
- 可见主线默认 0.8pt，被遮部分为 0.4pt 虚线。题意要求单独添加辅助线时，可给 `\HLEdge[可见部分样式][被遮部分样式]{A}{B}` 填入 TikZ 样式。隐藏线和作图辅助线分别由遮挡和题意决定。图形选项的实虚、交点、点线关系会参与判题，须核对原选项。
- 在单图 PDF、SVG 与插入文稿后的印刷尺寸下查看端点、切线接头、虚实分界以及每个字母的墨迹。优先移动锚点或调整视角和模型尺寸，既留出字线间隙，也让读者看得出点名属于哪个点。
