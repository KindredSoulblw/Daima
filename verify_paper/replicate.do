/*==============================================================================
  数字普惠金融对贵州省城乡收入差距的影响研究 —— 数据复原验证
  学生：刘奎  学号：223040646
  验证人：Claude Code  日期：2026-05-10

  说明：本 do 文件完整复原论文中所有回归结果，并标注发现的数据/方法问题。
==============================================================================*/

clear all
set more off

* ── 读入数据 ──────────────────────────────────────────────────────────────────
import excel using "3a2dd1d8-880.xlsx", sheet("Sheet2") firstrow clear

rename 地州市       city
rename 县域样本     county
rename 年份         year
rename `ind3（%）'  ind3
rename `urban（%）' urban
rename `edu（年）'  edu
rename `城镇居民人均可支配收入(元)' urban_income
rename `农村居民人均可支配收入(元)' rural_income

* ── 生成对数变量 ──────────────────────────────────────────────────────────────
gen ln_difi     = ln(difi)
gen ln_coverage = ln(coverage)
gen ln_depth    = ln(depth)
gen ln_digital  = ln(digital)
gen ln_pgdp     = ln(pgdp)

* 稳健性检验二的被解释变量（城乡收入倍差，不是对数！）
gen gap_ratio = (urban_income - rural_income) / rural_income

* 设置面板结构
encode county, gen(county_id)
xtset county_id year

* ── 表1：描述统计 ─────────────────────────────────────────────────────────────
estpost summarize theil ln_difi ln_coverage ln_depth ln_digital ln_pgdp ind3 urban edu
esttab using "table1_desc.rtf", cells("count mean sd min max") replace

* ── 表3：VIF ──────────────────────────────────────────────────────────────────
regress theil ln_difi ln_pgdp ind3 urban edu
estat vif

* ── 表4：基准回归（双向固定效应，聚类标准误按县级政区）────────────────────────
* 需要安装 reghdfe 和 ftools：
*   ssc install reghdfe
*   ssc install ftools

* 模型(1)
reghdfe theil ln_difi ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store m1

* 模型(2)
reghdfe theil ln_coverage ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store m2

* 模型(3)
reghdfe theil ln_depth ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store m3

* 模型(4)
reghdfe theil ln_digital ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store m4

esttab m1 m2 m3 m4 using "table4_baseline.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* ── 表5：稳健性检验一（Winsorize 1%）─────────────────────────────────────────
foreach v in theil ln_difi ln_coverage ln_depth ln_digital ln_pgdp ind3 urban edu {
    winsor2 `v', replace cuts(1 99)
}

reghdfe theil ln_difi    ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob1_m1
reghdfe theil ln_coverage ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob1_m2
reghdfe theil ln_depth   ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob1_m3
reghdfe theil ln_digital  ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob1_m4

esttab rob1_m1 rob1_m2 rob1_m3 rob1_m4 using "table5_robust1.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* 恢复原始数据（重新读入）
use cleaned_data.dta, clear   /* 应事先保存原始处理后的数据 */

* ── 表6：稳健性检验二（替换被解释变量）────────────────────────────────────────
* 注意：论文描述"ln(城镇/农村收入)"，但实际系数对应的是
*       gap_ratio = (城镇收入 - 农村收入) / 农村收入
*       下面用 gap_ratio 可完全复原论文数值。

reghdfe gap_ratio ln_difi    ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob2_m1
reghdfe gap_ratio ln_coverage ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob2_m2
reghdfe gap_ratio ln_depth   ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob2_m3
reghdfe gap_ratio ln_digital  ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob2_m4

esttab rob2_m1 rob2_m2 rob2_m3 rob2_m4 using "table6_robust2.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* ── 表7：稳健性检验三（去掉2023年，N=792）────────────────────────────────────
drop if year == 2023

reghdfe theil ln_difi    ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob3_m1
reghdfe theil ln_coverage ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob3_m2
reghdfe theil ln_depth   ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob3_m3
reghdfe theil ln_digital  ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store rob3_m4

esttab rob3_m1 rob3_m2 rob3_m3 rob3_m4 using "table7_robust3.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* 恢复完整数据
use cleaned_data.dta, clear

* ── 表8：内生性检验（滞后一期核心解释变量）──────────────────────────────────
xtset county_id year
gen L1_ln_difi     = L.ln_difi
gen L1_ln_coverage = L.ln_coverage
gen L1_ln_depth    = L.ln_depth
gen L1_ln_digital  = L.ln_digital

reghdfe theil L1_ln_difi    ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store endo_m1
reghdfe theil L1_ln_coverage ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store endo_m2
reghdfe theil L1_ln_depth   ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store endo_m3
reghdfe theil L1_ln_digital  ln_pgdp ind3 urban edu, absorb(county_id year) cluster(county_id)
estimates store endo_m4

esttab endo_m1 endo_m2 endo_m3 endo_m4 using "table8_endogeneity.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* ── 表9：异质性分析（按人均GDP三等分：低29县、中29县、高30县）─────────────────
* 计算各县平均 ln_pgdp
bysort county_id: egen avg_pgdp = mean(ln_pgdp)

* 按均值排序分三组（低29/中29/高30，对应 N=290/290/300）
xtile pgdp_group = avg_pgdp, nq(3)
* 但 nq(3) 可能不给出29/29/30的分组，改用 pctile 手动
_pctile avg_pgdp, nq(3)
scalar p33 = r(r1)
scalar p67 = r(r2)
gen hetero_group = 1 if avg_pgdp <= p33
replace hetero_group = 2 if avg_pgdp > p33 & avg_pgdp <= p67
replace hetero_group = 3 if avg_pgdp > p67

tab hetero_group   /* 应看到 290 / 290 / 300 */

* 低经济发展水平组
reghdfe theil ln_difi ln_pgdp ind3 urban edu if hetero_group==1, absorb(county_id year) cluster(county_id)
estimates store het_low

* 中等经济发展水平组
reghdfe theil ln_difi ln_pgdp ind3 urban edu if hetero_group==2, absorb(county_id year) cluster(county_id)
estimates store het_mid

* 高经济发展水平组
reghdfe theil ln_difi ln_pgdp ind3 urban edu if hetero_group==3, absorb(county_id year) cluster(county_id)
estimates store het_high

esttab het_low het_mid het_high using "table9_heterogeneity.rtf", ///
    b(4) t(3) star(* 0.1 ** 0.05 *** 0.01) r2 scalars(N) replace

* ── 相关系数矩阵（表2）────────────────────────────────────────────────────────
pwcorr theil ln_difi ln_coverage ln_depth ln_digital ln_pgdp ind3 urban edu, star(0.01)

log close
