# 试卷与讲义版式规范

数学命令可单独用于已有讲义。排卷用 `cmeexam`，答题卡另加 `cme-answersheet`。基础模块不会改变纸张、页码、行距或选择题编号。页面接口和答题卡坐标见[排版说明](typography.md)。

- 由模板指定栏数、正文字号、行距、题间距、填空长度、作答留白、选项列数、子题编号、出处与图表编号。题号和选中小问的编号须与答题卡逐一核对。
- 行内大运算符默认局部 `\displaystyle`。尊重显式样式。版心紧张时，可改用侧标、单独成行或对复杂自然指数使用 `\exp`，均为可选建议。见[运算符位置与繁分数](operators.md)。
- 矩阵、分段函数和表格按内容选括号及行高。避免分式压线，合并单元格处的线条不要横穿文字。表题、图注与编号放在对应对象附近。
- `CMEdefinition`、`CMEtheorem`、`CMEproposition`、`CMEcorollary` 共用陈述计数器。`CMEexample`、`CMEexercise` 共用另一个计数器。`CMEproof`、`CMEhint`、`CMEsolution` 不编号。以上环境可加方括号标题，仅在加载考试版式后使用。
- [分科印样](../assets/examples/subjects.tex) 第四页展示完整讲义。已有讲义保留原文档类与定理环境。
