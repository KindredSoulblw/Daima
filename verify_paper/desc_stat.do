/*==============================================================================
  描述统计表 —— 人工智能与财政收入质量
  变量：FRQ AI DIG UIS SYS ED FD ID SIR HD
  输出：desc_stat.docx（Word格式）
==============================================================================*/

clear all
set more off

* ── 读入数据（请将路径替换为实际数据文件路径）──────────────────────────────────
* use "your_data.dta", clear

* ── 安装所需命令（首次运行时取消注释）──────────────────────────────────────────
* ssc install asdoc, replace
* ssc install estout, replace

/*------------------------------------------------------------------------------
  方法一：使用 asdoc 直接输出 Word（推荐，格式最整洁）
------------------------------------------------------------------------------*/

* 定义变量标签（便于表格显示）
label variable FRQ "财政收入质量（FRQ）"
label variable AI  "人工智能（AI）"
label variable DIG "数字基建（DIG）"
label variable UIS "产业升级（UIS）"
label variable SYS "制度适配（SYS）"
label variable ED  "经济发展水平（ED）"
label variable FD  "金融发展水平（FD）"
label variable ID  "社会投资水平（ID）"
label variable SIR "工业化水平（SIR）"
label variable HD  "人口密度（HD）"

* 输出描述统计表（观测值、均值、标准差、最小值、最大值）
asdoc sum FRQ AI DIG UIS SYS ED FD ID SIR HD, ///
    stat(N mean sd min max) ///
    dec(4) ///
    title(表1  主要变量描述统计) ///
    save(desc_stat.doc) ///
    replace

/*------------------------------------------------------------------------------
  方法二：使用 estout / esttab 输出 Word（.rtf 可用 Word 打开）
  若 asdoc 未安装，使用此方法
------------------------------------------------------------------------------*/

estpost summarize FRQ AI DIG UIS SYS ED FD ID SIR HD

esttab using "desc_stat.rtf", ///
    cells("count(label(观测值)) mean(label(均值) fmt(4)) sd(label(标准差) fmt(4)) min(label(最小值) fmt(4)) max(label(最大值) fmt(4))") ///
    noobs nonumber ///
    title("表1  主要变量描述统计") ///
    replace

/*------------------------------------------------------------------------------
  方法三：使用 putdocx 输出标准 Word .docx（Stata 15+，无需第三方命令）
------------------------------------------------------------------------------*/

* 计算各变量统计量
local vars FRQ AI DIG UIS SYS ED FD ID SIR HD
local labels `" "财政收入质量（FRQ）" "人工智能（AI）" "数字基建（DIG）" "产业升级（UIS）" "制度适配（SYS）" "经济发展水平（ED）" "金融发展水平（FD）" "社会投资水平（ID）" "工业化水平（SIR）" "人口密度（HD）" "'

putdocx begin

* 标题
putdocx paragraph, style(Heading1)
putdocx text ("表1  主要变量描述统计")

* 创建表格（行数=变量数+1标题行，列数=6）
local nvar : word count `vars'
local nrow = `nvar' + 1
putdocx table tbl = (`nrow', 6), border(all, single) width(100%)

* 表头
putdocx table tbl(1,1) = ("变量"),    bold halign(center) bgcolor(e0e0e0)
putdocx table tbl(1,2) = ("观测值"),  bold halign(center) bgcolor(e0e0e0)
putdocx table tbl(1,3) = ("均值"),    bold halign(center) bgcolor(e0e0e0)
putdocx table tbl(1,4) = ("标准差"),  bold halign(center) bgcolor(e0e0e0)
putdocx table tbl(1,5) = ("最小值"),  bold halign(center) bgcolor(e0e0e0)
putdocx table tbl(1,6) = ("最大值"),  bold halign(center) bgcolor(e0e0e0)

* 填充数据行
local row = 2
local lnum = 1
foreach v of local vars {
    quietly summarize `v'
    local lab : word `lnum' of `labels'

    putdocx table tbl(`row',1) = ("`lab'"),             halign(left)
    putdocx table tbl(`row',2) = ("`r(N)'"),            halign(center)
    putdocx table tbl(`row',3) = ("`: display %10.4f `r(mean)''"),  halign(center)
    putdocx table tbl(`row',4) = ("`: display %10.4f `r(sd)''"),   halign(center)
    putdocx table tbl(`row',5) = ("`: display %10.4f `r(min)''"),  halign(center)
    putdocx table tbl(`row',6) = ("`: display %10.4f `r(max)''"),  halign(center)

    local ++row
    local ++lnum
}

* 注释行
putdocx paragraph
putdocx text ("注：观测值为5022个城市-年度样本，样本期为2007—2024年。"), ///
    font("仿宋", 10)

putdocx save desc_stat.docx, replace

display "✓ 描述统计已保存至 desc_stat.docx"
