# 中国数学考试排版与绘图

为中文中学数学试卷、解答、讲义和独立配图提供可复用的 Codex 技能。试卷沿用 A4 单栏 11pt 的印刷设置；已有讲义可以单独引入符号和配图。图形保留可编辑的 TeX 模型，输出 PDF、SVG。

| 想先看什么 | 成品 |
| --- | --- |
| 图形选择题、多空与分问 | [原创样卷](previews/exam.pdf) · [配套解答](previews/solutions.pdf) |
| 已有讲义接入同一套数学记号 | [讲义样张](previews/handout.pdf) · [数学符号印样](previews/symbols.pdf) |
| 自动处理立体遮挡 | [22° 俯角圆锥](previews/cone.svg) · [局部遮挡的多面体](previews/occlusion.svg) |

## 在 Codex 中使用

将仓库 `skills/chinese-math-exam-style` 目录完整放入本机的 Codex 技能目录，通常为 `~/.codex/skills/`。试卷和讲义可保存在任意工作目录。新开项目会话后，调用示例为：

> 用 $chinese-math-exam-style 把下面三道题排成一张 A4 练习卷，解答另存。几何图按一般位置绘制，给我可编辑的题稿和 PDF。

> 用 $chinese-math-exam-style 单独画一个直圆锥。让圆底的长轴水平，标出高，试两个俯角，导出 PDF 和 SVG。

## 在空目录试排

使用 Python 3.9+、含中文组件的 TeX Live 或 MacTeX，以及 Poppler。样例构建会同时运行 XeLaTeX 和 LuaLaTeX。已安装到默认位置时可运行：

```sh
SKILL="$HOME/.codex/skills/chinese-math-exam-style"
python3 "$SKILL/scripts/build.py" init 我的试排
python3 "$SKILL/scripts/build.py" samples 我的试排
python3 "$SKILL/scripts/check.py" 我的试排/out
```

`我的试排` 中保存可编辑的稿件。`out` 保存四份印样和各图的 PDF、SVG。将 `SKILL` 改为仓库中技能目录的路径，也可直接使用工作副本。自己的稿件可单独编译：

```sh
python3 "$SKILL/scripts/build.py" tex 几何图.tex --svg -o 成品/图
python3 "$SKILL/scripts/build.py" tex 练习卷.tex -I 成品/图 -o 成品
```

图内记号与正文共享定义，点名应靠近正确点位并避开图线。立体图按遮挡面切分同一条棱上的虚实段，支持标准斜二测、正等测和可调正投影。用 22° 示例可观察视角如何同时影响底圆、轮廓母线和投影高度。[使用入口](skills/chinese-math-exam-style/SKILL.md) · [成品核验方法](skills/chinese-math-exam-style/references/print-checks.md)

## 许可

Fred Cheung 的技能、模板、示例与消隐扩展采用 MIT 许可。排版约定来自中文中学数学试卷的实际编校经验。第三方宏包及字体沿用各自许可。[MIT 许可](LICENSE) · [依赖与来源](skills/chinese-math-exam-style/references/dependencies.md)
