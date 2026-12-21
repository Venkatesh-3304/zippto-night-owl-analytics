# Zippto Night Owl — M2 Unit Economics Report

**Analyst:** Venkatesh Ravva  
**Competition:** India AI Open, Round 2 — Data Analyst (Gen AI)  
**Analysis period:** 3 August–22 November 2026 (112 order-placement days)  
**Sources:** Cleaned M1 transactions, hourly rider costs, store eligibility, cost sheet and experiment assignment dates. All figures in INR. Results are from the saved, executed M2 notebook.

## Executive finding

**The night delivery service is loss-making on a fully allocated contribution basis.** During the eight weeks following launch, 29,343 delivered night orders generated a contribution loss of ₹714,893.05 (₹7.15 lakh), or ₹24.36 per delivery. Night orders generated ₹45.87 per delivery before fixed store operating costs, but incurred ₹70.23 per delivery of allocated night-store cost.

All four cities, all 16 enabled stores and all eight post-launch weeks recorded negative night contribution. Bengaluru is closest to break-even. Do not expand the current operating footprint until the experiment and customer-habit analyses are available. Test demand, pricing and cost improvements in the strongest cities and evaluate service/capacity implications of consolidation in lower-volume cities.

## 1. Scope and metric definitions

- Launch date inferred from the first week with delivered night orders and the common experiment assignment date (28 September 2026), consistent with the brief.
- Pre-launch: 3 August–27 September (56 days); post-launch: 28 September–22 November (56 days).
- Night: 00:00 inclusive to 04:00 exclusive, IST. Day in the primary comparison is all other hours.
- Unit of analysis: a delivered order. Refund rows are financial adjustments linked to the original delivery, not additional orders. Cancelled orders are excluded from recognized revenue and fulfilled-order costs.
- Gross GMV is original merchandise value for delivered orders; adjusted GMV includes signed refunds. AOV is gross GMV divided by delivered orders.
- Margin per order is the sum of contributions divided by the count of delivered orders; it is not an unweighted mean of city/store averages.

## 2. Cost model and financial reconciliation

| Input | Rule |
|---|---:|
| Merchandise margin | 22% × (refund-adjusted GMV − discount) |
| Packaging | ₹7 per delivered order |
| Rider, 00–04 | ₹58 |
| Rider, 04–06 and 22–24 | ₹42 |
| Rider, 06–22 | ₹34 |
| Fixed night store operating cost | ₹2,300 per enabled store-night |
| Enabled stores | 16 (4 per city) |
| Operating nights | 56 |

Formulas:

- Adjusted GMV = original GMV + signed refund GMV.
- Net revenue = 0.22 × (adjusted GMV − discount) + delivery fee.
- Variable contribution = net revenue − rider cost − packaging cost.
- Allocated store cost = ₹2,300 / delivered night orders for that store and date; zero for day orders.
- Contribution margin = variable contribution − allocated store cost.

The original order timestamp determines the order's hour, week, launch period and rider cost. Refund discount and refund fee adjustments were both zero in the observed dataset. No additional rider or packaging cost is charged for the refund transaction. Individual fixed allocations are not rounded before aggregation.

### Entire 16-week accounting reconciliation

| Metric | Value |
|---|---:|
| Delivered orders | 316,981 |
| Refund transactions | 10,005 |
| Cancelled orders (excluded from financial fact) | 8,661 |
| Original delivered GMV | ₹179,631,206.20 |
| Signed refund GMV | −₹3,374,553.45 |
| Adjusted GMV | ₹176,256,652.75 |
| Net revenue | ₹42,615,139.23 |
| Rider cost | ₹11,714,970.00 |
| Packaging cost | ₹2,218,867.00 |
| Night store operating cost | ₹2,060,800.00 |
| Contribution margin | ₹26,620,502.23 |

Both refund-capture and GMV reconciliation differences are ₹0. All 316,981 delivered order identifiers remain unique following joins; no missing revenue, rider cost, packaging, allocated store cost or margin. Total contribution reconciles to net revenue less the modeled costs (₹0 difference after rounding).

The complete date/store calendar generates 16 × 56 = 896 store-nights including nights that could have zero orders. All 896 actually had deliveries (minimum 10, maximum 66). The complete ₹2,060,800 fixed cost obligation was allocated and unallocated cost equals ₹0.

## 3. Post-launch profitability — day versus night

| Metric | Day | Night |
|---|---:|---:|
| Delivered orders | 144,383 | 29,343 |
| Gross GMV (₹) | 83,063,651.18 | 13,940,154.26 |
| Adjusted GMV (₹) | 81,559,868.43 | 13,561,155.98 |
| Gross AOV (₹) | 575.30 | 475.08 |
| Net revenue/order (₹) | 136.69 | 110.87 |
| Rider/order (₹) | 34.81 | 58.00 |
| Packaging/order (₹) | 7.00 | 7.00 |
| Variable contribution/order (₹) | 94.88 | 45.87 |
| Allocated store cost/order (₹) | 0.00 | 70.23 |
| **Fully allocated contribution/order (₹)** | **94.88** | **−24.36** |
| **Total contribution (₹)** | **13,699,481.55** | **−714,893.05** |

Night deliveries have lower average basket value and higher rider cost than other hours. The fixed store-night expenses turn positive variable contribution into negative fully allocated contribution. This comparison is descriptive; differences in demand or customer mix are not causal proof.

## 4. City-level night profitability and break-even

| City | Orders | Store cost/order (₹) | Contribution/order (₹) | Total contribution (₹) | Break-even orders | Additional orders | Required growth |
|---|---:|---:|---:|---:|---:|---:|---:|
| Bengaluru | 10,070 | 51.16 | −4.69 | −47,252.86 | 11,087 | 1,017 | 10.10% |
| Mumbai | 8,973 | 57.42 | −12.34 | −110,717.87 | 11,430 | 2,457 | 27.38% |
| Gurugram | 5,239 | 98.34 | −53.49 | −280,221.90 | 11,487 | 6,248 | 119.26% |
| Hyderabad | 5,061 | 101.80 | −54.67 | −276,700.42 | 10,933 | 5,872 | 116.02% |
| **Overall** | **29,343** | **70.23** | **−24.36** | **−714,893.05** | **44,929** | **15,586** | **53.12%** |

Gurugram and Hyderabad account for approximately 77.9% of aggregated night losses. Both operate four stores but have substantially less demand than Bengaluru and Mumbai. The cost obligation is ₹515,200 per city.

Break-even demand = CEIL(total fixed cost / unrounded average variable contribution per order), only meaningful when variable contribution is positive. Overall and city thresholds are separate scenarios with different average contribution assumptions, so city totals need not equal the overall break-even scenario. These are conditional targets, not demand forecasts.

## 5. Operating hour bands by city (post-launch)

| City | IST band | Delivered orders | Net revenue/order (₹) | Cost/order (₹) | Contribution/order (₹) | Total contribution (₹) |
|---|---|---:|---:|---:|---:|---:|
| Bengaluru | 00–04 | 10,070 | 111.47 | 116.16 | −4.69 | −47,252.86 |
| Bengaluru | 06–22 | 43,722 | 136.60 | 41.00 | 95.60 | 4,179,913.34 |
| Bengaluru | 22–24 | 4,957 | 135.48 | 49.00 | 86.48 | 428,684.62 |
| Gurugram | 00–04 | 5,239 | 109.85 | 163.34 | −53.49 | −280,221.90 |
| Gurugram | 06–22 | 23,159 | 137.15 | 41.00 | 96.15 | 2,226,704.40 |
| Gurugram | 22–24 | 2,611 | 137.24 | 49.00 | 88.24 | 230,394.94 |
| Hyderabad | 00–04 | 5,061 | 112.12 | 166.80 | −54.67 | −276,700.42 |
| Hyderabad | 06–22 | 23,025 | 136.55 | 41.00 | 95.55 | 2,199,964.95 |
| Hyderabad | 22–24 | 2,556 | 138.17 | 49.00 | 89.17 | 227,911.49 |
| Mumbai | 00–04 | 8,973 | 110.08 | 122.42 | −12.34 | −110,717.87 |
| Mumbai | 06–22 | 39,821 | 136.62 | 41.00 | 95.62 | 3,807,796.87 |
| Mumbai | 22–24 | 4,532 | 136.84 | 49.00 | 87.84 | 398,110.94 |

No delivered orders are observed for 04–06 in the post-launch interval; that band has no observed margin and must not be displayed as zero margin. Display rounding may create paise-level differences when summing separately rounded subtotals.

## 6. Weekly night contribution

| Week beginning | Night orders | Revenue/order (₹) | Store cost/order (₹) | Margin/order (₹) | Total contribution (₹) |
|---|---:|---:|---:|---:|---:|
| 28 Sep | 3,946 | 108.84 | 65.28 | −21.44 | −84,607.36 |
| 5 Oct | 3,766 | 110.96 | 68.40 | −22.45 | −84,531.52 |
| 12 Oct | 3,791 | 110.90 | 67.95 | −22.05 | −83,603.74 |
| 19 Oct | 3,560 | 110.54 | 72.36 | −26.82 | −95,488.10 |
| 26 Oct | 3,538 | 111.14 | 72.81 | −26.67 | −94,363.73 |
| 2 Nov | 3,637 | 111.52 | 70.83 | −24.31 | −88,409.17 |
| 9 Nov | 3,567 | 110.72 | 72.22 | −26.49 | −94,505.31 |
| 16 Nov | 3,538 | 112.55 | 72.81 | −25.26 | −89,384.13 |

Night volume fell 10.34% from the first through last post-launch week. Net revenue per order improved, but slower volume increased allocated operating cost per order and the loss per delivery. The pattern alone cannot establish a free-delivery novelty effect; treatment-versus-control weekly analysis is needed.

## 7. Store-level findings and operational implications

All 16 enabled stores recorded negative contribution over the post-launch period. SBEN01 (Bengaluru) was closest to break-even at −₹2.61 per order; SHYD02 (Hyderabad) had the lowest contribution per order, −₹56.10. This supports testing the most promising stores and modeling whether selective consolidation could reduce fixed cost while retaining demand. Do not presume that closures would preserve all sales, service coverage or delivery performance.

## 8. Limitations and next steps

- Contribution margin is not corporate net profit; overheads outside the provided cost model are not included. Cancellation-related sunk costs are not provided; excluding them may overstate contribution.
- Observed refunds are attributed to the original order, including later refund events in the provided data. Additional future refunds are not observable; no undocumented discount or fee adjustment is fabricated.
- Break-even assumes unchanged average variable contribution, fixed cost and order mix; demand growth, delivery capacity or price changes may change these.
- Experiment assignment date and order history support the launch date; there is no independent explicit launch-date field in the cost sheet.
- Day/night and between-city comparisons are descriptive. Evaluate randomized waiver assignment, user-level conversion/frequency/AOV/margin, confidence intervals, and novelty before recommending definitive pricing or store closures.
- Evaluate daytime behavior and retention before settling the Growth team's habit-building argument.

## Reproducibility

- M1 produces clean_orders and raw lookup tables.
- M2 notebook contains 36 executed cells; cells 14–28 build and validate refund, revenue, cost and delivered-order economics. Cells 29–36 report findings and break-even scenarios.
- The matching SQL file exports the 32 notebook SQL statements with the saved parameter values and an additional zero-order store-night safety guard. Use the parameterized notebook for changes in costs or dates.
- This report is based on the user's saved query outputs; it is not a separate independent execution or the final CFO memo.
