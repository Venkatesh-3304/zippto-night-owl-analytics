# Zippto Night Owl — M4 Experiment Analysis

**Analyst:** Venkatesh Ravva | **Dataset:** Zippto Night Owl v1.1 | **Experiment:** 28 September–22 November 2026 (IST)

## Executive decision

**Do not extend the blanket free night delivery waiver in its current form.** A randomized targeted alternative with a basket threshold, fee cap or short introductory eligibility is a better candidate for a follow-up test. At existing capacity, use variable contribution margin per assigned user as the financial guardrail, not just night order growth.

The treatment increased night frequency 14.85%, but did not significantly increase customer adoption or AOV. Variable contribution fell INR 12.73 per assigned customer. The observed frequency lift fell from 36.57% in week 1 to approximately zero in week 8. These are eight-week estimates, not long-run lifetime-value findings.

## 1. Design, quality and randomization

- Customer-level randomized assignment, expected 50:50; control 20,902 (49.77%), free delivery 21,098 (50.23%), total 42,000.
- All assignments unique, valid and nonmissing; no multi-group assignments.
- Chi-square goodness-of-fit statistic 0.914667, p = 0.338879: no detected sample ratio mismatch at alpha 0.05.
- Baseline window: 3 August–27 September 2026. All assigned users retained (including 5,756 without a delivered baseline order); 143,255 baseline orders.
- All 316,981 delivered orders in M1/M2 are unique. Post-launch night orders reconcile to 29,343; 8,968 converted customers; 33,032 did not convert.

| Baseline metric | Control | Treatment | Absolute SMD |
|---|---:|---:|---:|
| Purchase rate | 85.77% | 86.82% | 0.0306 |
| Orders/user | 3.4141 | 3.4076 | 0.0021 |
| Gross GMV/user (INR) | 1,972.91 | 1,961.78 | 0.0061 |
| Customer tenure (days) | 256.57 | 253.62 | — |

City shares (control / treatment): Bengaluru 34.06% / 34.39%; Gurugram 18.17% / 17.67%; Hyderabad 17.85% / 17.67%; Mumbai 29.92% / 30.27%. No missing/invalid signup dates or post-launch signups. Behavioural SMDs are below the 0.1 diagnostic guideline. These observations support, but do not prove, successful randomization.

## 2. Observed fee compliance and descriptive KPIs

| Metric | Control | Free delivery |
|---|---:|---:|
| Assigned users | 20,902 | 21,098 |
| Delivered night orders | 13,589 | 15,754 |
| Converted customers | 4,426 | 4,542 |
| Orders per assigned user | 0.650129 | 0.746706 |
| Gross GMV (INR) | 6,448,561.05 | 7,491,593.21 |
| Total contribution (INR) | -151,791.18 | -563,101.87 |
| Checkout fee (INR) | 25 | 0 |
| Zero fee orders | 0 | 15,754 |

All observed delivered night orders received the intended fee, with zero missing/negative fee values. This only validates compliance for observed orders; non-orderers remain in the assigned denominator. Total allocated margin reconciles to INR -714,893.05 across groups.

## 3. Experiment effects and uncertainty

All customer-level outcomes use all assigned users, including zero-order customers. Conversion is at least one delivered night order, not checkout/session conversion. AOV and per-order margin are ratios of totals. Contribution margin reuses M2 refund-adjusted revenue and variable costs; full margin also includes allocated night-store costs. Welch two-sided tests compare user-level means; the delta method estimates customer-level ratio uncertainty. The significance cutoff is 0.05; intervals are nominal individual 95% CIs, without multiple testing adjustment.

| Metric | Control | Free delivery | Effect (T - C) | 95% CI | P-value |
|---|---:|---:|---:|---|---|
| Conversion (%) | 21.1750 | 21.5281 | +0.3531 pp | -0.4307 to +1.1369 pp | 0.377278 |
| Orders/user | 0.650129 | 0.746706 | +0.096577 | 0.066960 to 0.126193 | <0.001 |
| AOV (INR) | 474.54 | 475.54 | +0.99 | -4.21 to +6.19 | 0.708119 |
| Variable margin/user (INR) | 38.44 | 25.71 | -12.73 | -14.35 to -11.12 | <0.001 |
| Fully allocated margin/user (INR) | -7.26 | -26.69 | -19.43 | -20.81 to -18.05 | <0.001 |
| Fully allocated margin/order (INR) | -11.17 | -35.74 | -24.57 | -26.15 to -22.99 | <0.001 |
| Variable margin/order (INR) | 59.13 | 34.43 | -24.70 | -25.86 to -23.54 | <0.001 |

The frequency increase is statistically significant; conversion and AOV effects are inconclusive, not proof of no effect. Both variable and allocated margins worsen. The per-order treatment comparison is a ratio over potentially different order compositions; the more directly decision-relevant incremental outcome is variable margin per assigned customer at existing capacity.

## 4. Novelty effect

A complete customer-week panel includes 336,000 records (42,000 × 8), including zero-order weeks. Frequency is weekly delivered night orders per assigned customer.

| Week | Starts | Control | Treatment | Relative lift |
|---|---|---:|---:|---:|
| 1 | 2026-09-28 | 0.079370 | 0.108399 | 36.57% |
| 2 | 2026-10-05 | 0.078892 | 0.100341 | 27.19% |
| 3 | 2026-10-12 | 0.085111 | 0.095364 | 12.05% |
| 4 | 2026-10-19 | 0.079035 | 0.090435 | 14.42% |
| 5 | 2026-10-26 | 0.080136 | 0.088302 | 10.19% |
| 6 | 2026-11-02 | 0.081475 | 0.091667 | 12.51% |
| 7 | 2026-11-09 | 0.081858 | 0.087970 | 7.47% |
| 8 | 2026-11-16 | 0.084250 | 0.084226 | -0.03% |


The exploratory early (weeks 1–2) versus late (weeks 7–8) test first computes each customer's within-user change in mean weekly frequency. Welch's test compares those changes between randomized groups.

Early treatment effect = +0.025239; late effect = +0.003044; change = -0.022195 weekly orders/user (95% CI -0.027894 to -0.016495, p < 0.001). The observed treatment benefit declined about 88%. This is consistent with novelty or another time-varying mechanism; it does not establish that novelty caused the decline. A week-8 point estimate near zero does not prove equivalence.

## 5. Recommendation, risks and next experiment

1. Avoid blanket free delivery at current terms. Prioritize profitable pricing tests, such as capped or minimum-basket waivers.
2. Maintain an eligible randomized holdout; track variable contribution per assigned user, conversion, frequency, AOV, incremental all-day contribution and service quality.
3. Predefine the primary financial metric, minimum economically meaningful effect, observation horizon and multiple-testing plan for the next experiment. Evaluate city/store differences only with sufficient sample size.
4. Reassess fixed-night operating footprint separately using M2 break-even findings. Fixed costs are shared and allocated, not direct incremental treatment costs.

Risks: customer-level inference assumes independent randomized units, while shared stores and rider capacity can create spillovers. No session denominator is available; conversion means delivered-night-order adoption. The eight-week window does not establish long-term habits or daytime cannibalization. Nominal tests are not adjusted for multiple comparisons and the novelty contrast is exploratory. Store cost allocation can redistribute fixed cost across groups when demand changes. All-day contribution and longer-term retention need additional measurement.

## 6. Reproduce the analysis

Load the original dataset and run M1 data cleaning and M2 unit economics first. Run the final M4 notebook from notebooks/ with exclusive DuckDB access. SQL preparation and descriptive queries are exported in sql/04_experiment_analysis.sql. Statistical tests and the weekly plot are in notebooks/04_experiment_analysis_final.ipynb; experiment_results.csv reports the eight observed hypothesis contrasts, including units, confidence intervals and the method. P-values displayed as 0.000000 in the saved notebook are represented as <0.001, not zero.

Source: executed notebook outputs; the statistical values in this report are rounded. No customer-level records are included in the report or results CSV.
