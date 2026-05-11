/*=============================================================
  自相关检验与修正 — 货物进出口总额(Y) 对 国内生产总值(X)
  数据：1985–2021，共37个观测值
=============================================================*/

* ── 0. 环境设置 ──────────────────────────────────────────
clear all
set more off
capture log close
log using "autocorrelation_log.txt", replace text

* ── 1. 导入 Excel 数据 ──────────────────────────────────
* 请将下面路径改为你的实际文件路径
import excel using "your_data.xlsx", firstrow clear

* 查看原始变量名（中文列名会被读进来，根据实际情况调整）
describe
list in 1/5

* ── 2. 变量重命名（按 Excel 实际列名修改） ─────────────
* 若 Excel 列名已是中文，Stata 可能自动命名为 A B C 等
* 请根据 describe 的结果对照修改以下命名
rename 年份                          year
rename 货物进出口总额                 Y      // 货物进出口总额（亿元）
rename 国内生产总值                   X      // 国内生产总值（亿元）

* ── 3. 声明时间序列 ─────────────────────────────────────
tsset year, yearly
xtline Y, overlay    // 粗略浏览 Y 的趋势（可选）

* ── 4. 描述统计 ──────────────────────────────────────────
summarize year Y X

* ── 5. OLS 基准回归 ─────────────────────────────────────
regress Y X
estimates store ols_result

* 保存残差和拟合值
predict e_ols, residuals
predict Yhat,  xb

* ── 6. 残差散点图（辅助直观判断） ───────────────────────
twoway (scatter e_ols year, mcolor(navy) msymbol(circle)) ///
       (line e_ols year, lcolor(red) lwidth(thin)),       ///
       yline(0, lcolor(gray) lpattern(dash))               ///
       title("OLS 残差序列图") xtitle("年份") ytitle("残差") ///
       name(res_plot, replace)
graph export "residual_plot.png", replace

* ── 7. 自相关检验 ────────────────────────────────────────

* 7-1  Durbin-Watson 检验（只适用于一阶自相关，无滞后因变量）
estat dwatson
/*  d < dL : 正自相关
    d > dU : 无自相关
    dL < d < dU : 结论不确定
    d 接近 2 : 无自相关 */

* 7-2  Breusch-Godfrey LM 检验（可检验高阶自相关）
estat bgodfrey, lags(1 2 3)
/*  H0: 无自相关
    若 p < 0.05，拒绝 H0，存在自相关 */

* 7-3  相关图（ACF / PACF）——直观判断自相关阶数
corrgram e_ols, lags(10)
ac  e_ols, lags(10) name(ac_plot,  replace)
pac e_ols, lags(10) name(pac_plot, replace)
graph combine ac_plot pac_plot, title("残差 ACF 与 PACF") name(acf_pacf, replace)
graph export "acf_pacf.png", replace

* 7-4  Box-Ljung Q 检验（全局白噪声检验）
wntestq e_ols, lags(6)
/*  H0: 序列是白噪声（无自相关）
    若 p < 0.05，拒绝 H0 */

* ── 8. 自相关修正方法（二选一，视检验结果决定） ──────────

/*------------------------------------------------------------
  方法 A：Prais-Winsten / Cochrane-Orcutt（一阶 AR 修正）
  适合：DW 检验或 BG(1) 显著，即一阶自相关
------------------------------------------------------------*/
prais Y X, rhotype(tscorr) corc
/*  corc 选项使用 Cochrane-Orcutt 迭代法
    去掉 corc 则使用 Prais-Winsten（保留第一个观测值）*/
estimates store prais_result

* 修正后残差的 DW 检验
predict e_prais, residuals
estat dwatson
estat bgodfrey, lags(1 2 3)

/*------------------------------------------------------------
  方法 B：Newey-West HAC 稳健标准误（不改变点估计，修正推断）
  适合：存在自相关或异方差，仅需修正标准误
------------------------------------------------------------*/
newey Y X, lag(2)
/*  lag() 选项建议设为 T^(1/4) ≈ 2~3（T=37）
    也可用 lag(4) 试验 */
estimates store newey_result

* ── 9. 结果汇总比较 ─────────────────────────────────────
estimates table ols_result prais_result newey_result, ///
    b se stats(N r2 r2_a) star(0.1 0.05 0.01)

* ── 10. 关闭日志 ─────────────────────────────────────────
log close
