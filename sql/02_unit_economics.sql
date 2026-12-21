-- ZIPPTO NIGHT OWL | M2: UNIT ECONOMICS
-- Analyst: Venkatesh Ravva | DuckDB SQL
-- Prerequisite: load raw tables and run sql/01_data_cleaning.sql.
-- Reproduces all saved M2 SQL checks, transformations and analysis queries.
-- Snapshot parameters from the actual cost sheet and verified observation period:
-- gross margin 0.22; packaging INR 7; store-night INR 2300;
-- launch 2026-09-28; observation end 2026-11-22, inclusive.
-- If costs or observation dates change, update these bindings or rerun the
-- parameterized notebook. Results are for delivered orders only; refunds
-- are attributed to original orders, and cancelled fulfillment costs
-- are excluded because the cost sheet does not specify them.
-- No rounding of individual store-cost allocations.
-- Inspect validation results before interpreting the analytical outputs.

-- 02. Verify the analytical transaction table
-- Confirm the M1 status counts: 316,981 delivered, 10,005 refunded and 8,661 cancelled;
-- refunds are adjustment records rather than separate deliveries.
SELECT
    status,
    COUNT(*) AS total_records
FROM clean_orders
GROUP BY status
ORDER BY total_records DESC;

-- 05. Inspect the hourly rider-cost schedule
-- Convert raw text hours and amounts to numeric types. Rider cost is ₹58 at 00–04, ₹42 at
-- 04–06 and 22–24, and ₹34 at 06–22 IST. All interval end points are exclusive.
SELECT
    CAST(hour AS INTEGER) AS hour,
    CAST(rider_cost_per_order AS DECIMAL(10,2))
        AS rider_cost_per_order
FROM raw_cost_rider_by_hour
ORDER BY CAST(hour AS INTEGER);

-- 06. Validate hourly cost lookup
-- The table contains 24 unique hours from 0 to 23, with zero invalid hours or costs. This
-- protects against missing or duplicated matches when joining individual orders.
SELECT
    COUNT(*) AS total_rows,

    COUNT(DISTINCT TRY_CAST(hour AS INTEGER))
        AS unique_hours,

    MIN(TRY_CAST(hour AS INTEGER)) AS first_hour,

    MAX(TRY_CAST(hour AS INTEGER)) AS last_hour,

    COUNT(*) FILTER (
        WHERE TRY_CAST(hour AS INTEGER) IS NULL
           OR TRY_CAST(hour AS INTEGER) NOT BETWEEN 0 AND 23
    ) AS invalid_hours,

    COUNT(*) FILTER (
        WHERE TRY_CAST(rider_cost_per_order AS DOUBLE) IS NULL
           OR TRY_CAST(rider_cost_per_order AS DOUBLE) <= 0
    ) AS invalid_costs

FROM raw_cost_rider_by_hour;

-- 07. Identify night-enabled stores
-- Four of seven stores in each city are enabled, for 16 enabled stores out of 28 total. Store
-- cost applies only to eligible nights after launch.
SELECT
    city,

    COUNT(*) AS total_stores,

    COUNT(*) FILTER (
        WHERE CAST(night_enabled AS BOOLEAN) = TRUE
    ) AS night_enabled_stores,

    COUNT(*) FILTER (
        WHERE CAST(night_enabled AS BOOLEAN) = FALSE
    ) AS non_night_stores

FROM raw_stores
GROUP BY city
ORDER BY city;

-- 08. Check experiment assignment dates
-- All 42,000 assigned customers share 28 September 2026. This is evidence of the launch date
-- when combined with the observed night-order trend.
SELECT
    assigned_at,
    COUNT(*) AS assigned_customers
FROM raw_experiment_assignment
GROUP BY assigned_at
ORDER BY assigned_at;

-- 09. Establish actual order-placement coverage
-- Exclude refund event dates, which can extend beyond original order dates. Actual placements
-- span 3 August–22 November 2026, 112 days.
SELECT
    MIN(order_date) AS first_order_date,

    MAX(order_date) AS last_order_date,

    COUNT(DISTINCT order_date) AS observed_days

FROM clean_orders

WHERE status IN ('DELIVERED', 'CANCELLED');

-- 10. Check weekly demand before and after launch
-- The first eight weeks have zero fulfilled night orders. The eight weeks beginning 28
-- September have night orders, supporting that as the launch date. Night volume falls from
-- 3,946 to 3,538 between the first and last post-launch week (−10.34%).
SELECT
    DATE_TRUNC('week', order_date)::DATE AS week_start,

    COUNT(*) FILTER (
        WHERE time_band = 'Day'
    ) AS day_orders,

    COUNT(*) FILTER (
        WHERE time_band = 'Night'
    ) AS night_orders,

    COUNT(*) AS total_orders

FROM clean_orders

WHERE status = 'DELIVERED'

GROUP BY week_start
ORDER BY week_start;

-- 11. Verify night-store eligibility
-- All 29,343 fulfilled night orders belong to night-enabled stores. No observed night delivery
-- falls outside the eligible network.
SELECT
    CAST(s.night_enabled AS BOOLEAN) AS night_enabled,
    COUNT(*) AS night_delivered_orders

FROM clean_orders o

INNER JOIN raw_stores s
    ON o.store_id = s.store_id

WHERE o.status = 'DELIVERED'
  AND o.time_band = 'Night'

GROUP BY CAST(s.night_enabled AS BOOLEAN);

-- 13. Review financial values by status
-- Inspect GMV, discounts and fees separately for delivered, cancelled and refunded rows.
-- Cancellation values are not recognized revenue in this model; cancellation expenses are not
-- specified in the cost sheet.
SELECT
    status,
    COUNT(*) AS total_records,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(SUM(discount), 2) AS total_discount,
    ROUND(SUM(delivery_fee), 2) AS total_delivery_fee
FROM clean_orders
GROUP BY status
ORDER BY status;

-- 14. Aggregate refund adjustments
-- Group negative refund GMV and other signed financial fields by original_order_id before
-- joining. This avoids multiplying the original delivery when a customer has multiple
-- adjustments.
CREATE OR REPLACE TABLE order_refunds AS

SELECT
    original_order_id,

    COUNT(*) AS refund_count,

    SUM(gmv) AS refund_gmv,

    SUM(discount) AS refund_discount,

    SUM(delivery_fee) AS refund_delivery_fee

FROM clean_orders

WHERE status = 'REFUNDED'

GROUP BY original_order_id;

-- 15. Validate the refund summary
-- There are 10,005 matched original orders and 10,005 refund transactions with −₹3,374,553.45
-- GMV. Refund discounts and fees aggregate to zero in the observed data.
SELECT
    COUNT(*) AS orders_with_refunds,

    SUM(refund_count) AS total_refund_transactions,

    ROUND(SUM(refund_gmv), 2) AS total_refund_gmv,

    ROUND(SUM(refund_discount), 2) AS total_refund_discount,

    ROUND(SUM(refund_delivery_fee), 2)
        AS total_refunded_delivery_fee

FROM order_refunds;

-- 16. Create one row per delivered order
-- LEFT JOIN original deliveries to the refund summary. COALESCE substitutes zero for orders
-- without refunds. Adjusted GMV equals original GMV plus signed refund GMV; original
-- timestamps determine the cost and time-band attribution.
CREATE OR REPLACE TABLE delivered_orders_base AS

SELECT

    o.order_id,
    o.customer_id,
    o.store_id,
    o.rider_id,
    o.city,
    o.created_at_ist,
    o.order_date,
    o.order_hour,
    o.time_band,

    o.gmv AS original_gmv,

    COALESCE(r.refund_gmv, 0) AS refund_gmv,

    o.gmv + COALESCE(r.refund_gmv, 0)
        AS adjusted_gmv,

    o.discount + COALESCE(r.refund_discount, 0)
        AS discount,

    o.delivery_fee + COALESCE(r.refund_delivery_fee, 0)
        AS delivery_fee,

    COALESCE(r.refund_count, 0) AS refund_count,

    o.promo_code,
    o.promised_minutes,
    o.delivered_minutes,
    o.is_on_time

FROM clean_orders o

LEFT JOIN order_refunds r
    ON o.order_id = r.original_order_id

WHERE o.status = 'DELIVERED';

-- 17. Validate order grain and refund coverage
-- 316,981 delivered orders and unique IDs, 10,005 orders with refunds and zero negative
-- adjusted-GMV rows. This detects duplication or lost refund adjustments.
SELECT
    COUNT(*) AS total_orders,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNT(*) FILTER (
        WHERE refund_count > 0
    ) AS orders_with_refunds,

    SUM(refund_count) AS total_refund_transactions,

    COUNT(*) FILTER (
        WHERE adjusted_gmv < 0
    ) AS negative_adjusted_gmv

FROM delivered_orders_base;

-- 18. Reconcile GMV and refund capture
-- Original GMV ₹179,631,206.20 minus ₹3,374,553.45 refund GMV equals ₹176,256,652.75 adjusted
-- GMV. Both reconciliation differences are zero; the scientific notation display is only
-- formatting.
SELECT
    ROUND(SUM(original_gmv), 2) AS original_gmv,

    ROUND(SUM(refund_gmv), 2) AS refund_gmv,

    ROUND(SUM(adjusted_gmv), 2) AS adjusted_gmv,

    ROUND(
        SUM(original_gmv)
        + SUM(refund_gmv)
        - SUM(adjusted_gmv),
        2
    ) AS reconciliation_difference,

    ROUND(
        SUM(refund_gmv) -
        (
            SELECT SUM(gmv)
            FROM clean_orders
            WHERE status = 'REFUNDED'
        ),
        2
    ) AS refund_capture_difference

FROM delivered_orders_base;

-- 19. Inspect individual refund-adjusted orders
-- Review sampled original and adjusted GMV values. Discounts may exceed remaining GMV after a
-- partial refund; apply the supplied signed accounting model rather than silently clipping
-- amounts or undoing an original discount.
SELECT
    order_id,
    city,
    time_band,
    original_gmv,
    refund_gmv,
    adjusted_gmv,
    discount,
    delivery_fee

FROM delivered_orders_base

WHERE refund_count > 0

LIMIT 10;

-- 20. Calculate net revenue and variable costs
-- Net revenue = 22% × (adjusted GMV − discount) + delivery fee. Join rider cost using IST
-- original order hour and charge ₹7 packaging once per fulfilled delivery. Parameterized SQL
-- gets the values from Python cost-sheet variables. Fixed cost is calculated separately.
CREATE OR REPLACE TABLE order_variable_economics AS

SELECT

    o.*,

    CASE
        WHEN o.order_date >= CAST('2026-09-28' AS DATE)
        THEN 'Post-launch'
        ELSE 'Pre-launch'
    END AS launch_period,

    CAST(0.22 AS DECIMAL(5,2))
        * (o.adjusted_gmv - o.discount)
        AS merchandise_revenue,

    (
        CAST(0.22 AS DECIMAL(5,2))
        * (o.adjusted_gmv - o.discount)
    ) + o.delivery_fee AS net_revenue,

    CAST(c.rider_cost_per_order AS DECIMAL(10,2))
        AS rider_cost,

    CAST(7.0 AS DECIMAL(10,2)) AS packaging_cost

FROM delivered_orders_base o

LEFT JOIN raw_cost_rider_by_hour c
    ON o.order_hour = CAST(c.hour AS INTEGER);

-- 21. Validate revenue and variable costs
-- 316,981 unique deliveries have no missing revenue, rider or packaging costs. Packaging
-- expense reconciles to ₹2,218,867 (316,981 × ₹7).
SELECT
    COUNT(*) AS total_orders,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNT(*) FILTER (
        WHERE net_revenue IS NULL
    ) AS missing_revenue,

    COUNT(*) FILTER (
        WHERE rider_cost IS NULL
    ) AS missing_rider_cost,

    COUNT(*) FILTER (
        WHERE packaging_cost IS NULL
    ) AS missing_packaging_cost,

    ROUND(SUM(packaging_cost), 2)
        AS total_packaging_cost

FROM order_variable_economics;

-- 22. Compare post-launch margins before store costs
-- Day: ₹94.88 per delivery; night: ₹45.87 per delivery before fixed night-store costs. Night
-- orders yield positive variable contribution, but this is not the fully allocated
-- contribution margin.
SELECT
    time_band,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(original_gmv), 2) AS gross_gmv,

    ROUND(SUM(adjusted_gmv), 2) AS adjusted_gmv,

    ROUND(AVG(net_revenue), 2) AS revenue_per_order,

    ROUND(AVG(rider_cost), 2) AS rider_cost_per_order,

    ROUND(AVG(packaging_cost), 2)
        AS packaging_cost_per_order,

    ROUND(
        AVG(net_revenue - rider_cost - packaging_cost),
        2
    ) AS margin_before_store_cost

FROM order_variable_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band
ORDER BY time_band;

-- 23. Generate the complete enabled store-night calendar
-- GENERATE_SERIES creates each of 56 nights; CROSS JOIN with 16 stores guarantees 896 store-
-- night rows. LEFT JOIN delivered demand so zero-order nights are visible. The store-night
-- cost is ₹2,300 regardless of volume.
CREATE OR REPLACE TABLE night_store_costs AS

WITH calendar AS (

    SELECT
        CAST(night_date AS DATE) AS night_date

    FROM GENERATE_SERIES(
        CAST('2026-09-28' AS DATE),
        CAST('2026-11-22' AS DATE),
        INTERVAL '1 day'
    ) AS d(night_date)

),

night_orders AS (

    SELECT
        store_id,
        order_date,
        COUNT(*) AS delivered_orders

    FROM order_variable_economics

    WHERE time_band = 'Night'
      AND launch_period = 'Post-launch'

    GROUP BY store_id, order_date

)

SELECT

    s.store_id,
    s.city,
    c.night_date,

    COALESCE(o.delivered_orders, 0)
        AS delivered_orders,

    CAST(2300.0 AS DECIMAL(10,2))
        AS fixed_store_cost

FROM raw_stores s

CROSS JOIN calendar c

LEFT JOIN night_orders o
    ON s.store_id = o.store_id
    AND c.night_date = o.order_date

WHERE CAST(s.night_enabled AS BOOLEAN) = TRUE;

-- 24. Validate complete fixed-cost coverage
-- 896 store-nights, 29,343 deliveries, zero zero-order nights, minimum 10 and maximum 66
-- deliveries per store-night. Required cost is ₹2,060,800. If a future dataset has empty
-- store-nights, separately account for their unallocated fixed cost before reporting total
-- profit.
SELECT

    COUNT(*) AS total_store_nights,

    COUNT(DISTINCT store_id) AS enabled_stores,

    COUNT(DISTINCT night_date) AS operating_nights,

    SUM(delivered_orders) AS total_night_orders,

    COUNT(*) FILTER (
        WHERE delivered_orders = 0
    ) AS zero_order_store_nights,

    MIN(delivered_orders) AS minimum_nightly_orders,

    MAX(delivered_orders) AS maximum_nightly_orders,

    ROUND(SUM(fixed_store_cost), 2)
        AS total_fixed_store_cost

FROM night_store_costs;

-- Safety guard added to the standalone script: the allocation below is valid
-- only when every enabled store-night has at least one delivered order.
SELECT CASE WHEN COUNT(*) FILTER (WHERE delivered_orders = 0) > 0
    THEN error('Unallocated fixed cost: zero-delivery store-night; reconcile separately')
    ELSE 'PASS: all enabled store-nights have deliveries' END AS allocation_guard
FROM night_store_costs;

-- 25. Inspect store-night cost per order
-- Divide fixed cost by delivered volume with NULLIF to avoid division by zero. For example, a
-- night with ten deliveries allocates ₹230 per delivery. Do not round allocations before
-- summing.
SELECT

    store_id,
    city,
    night_date,
    delivered_orders,
    fixed_store_cost,

    ROUND(
        fixed_store_cost /
        NULLIF(delivered_orders, 0),
        2
    ) AS store_cost_per_order

FROM night_store_costs

ORDER BY delivered_orders

LIMIT 15;

-- 26. Create fully allocated order economics
-- Join each delivery to its store-night ledger, assigning fixed cost only to post-launch night
-- deliveries. Margin = net revenue − rider − packaging − allocated nightly cost. Each delivery
-- retains one row.
CREATE OR REPLACE TABLE order_economics AS

WITH allocated_costs AS (

    SELECT
        o.*,

        CASE

            WHEN o.time_band = 'Night'
             AND o.launch_period = 'Post-launch'

            THEN
                n.fixed_store_cost /
                NULLIF(n.delivered_orders, 0)

            ELSE 0

        END AS allocated_store_cost

    FROM order_variable_economics o

    LEFT JOIN night_store_costs n
        ON o.store_id = n.store_id
        AND o.order_date = n.night_date

)

SELECT

    *,

    net_revenue
        - rider_cost
        - packaging_cost
        AS margin_before_store_cost,

    rider_cost
        + packaging_cost
        + allocated_store_cost
        AS total_operating_cost,

    net_revenue
        - rider_cost
        - packaging_cost
        - allocated_store_cost
        AS contribution_margin

FROM allocated_costs;

-- 27. Validate the complete margin model
-- Across all 16 weeks, 316,981 unique deliveries have complete cost/margin values. Net revenue
-- ₹42,615,139.23, rider ₹11,714,970, packaging ₹2,218,867, night store ₹2,060,800 and
-- contribution ₹26,620,502.23. Rounded reconciliation difference is zero.
SELECT

    COUNT(*) AS total_orders,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNT(*) FILTER (
        WHERE allocated_store_cost IS NULL
    ) AS missing_store_cost,

    COUNT(*) FILTER (
        WHERE contribution_margin IS NULL
    ) AS missing_margin,

    ROUND(SUM(net_revenue), 2)
        AS total_net_revenue,

    ROUND(SUM(rider_cost), 2)
        AS total_rider_cost,

    ROUND(SUM(packaging_cost), 2)
        AS total_packaging_cost,

    ROUND(SUM(allocated_store_cost), 2)
        AS total_allocated_store_cost,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin,

    ROUND(
        SUM(net_revenue)
        - SUM(total_operating_cost)
        - SUM(contribution_margin),
        2
    ) AS reconciliation_difference

FROM order_economics;

-- 28. Reconcile required and allocated fixed costs
-- Required and allocated store costs both equal ₹2,060,800, leaving zero unallocated. This is
-- critical to the CFO profitability finding.
SELECT

    (SELECT ROUND(SUM(fixed_store_cost), 2)
     FROM night_store_costs)
        AS required_store_cost,

    (SELECT ROUND(SUM(allocated_store_cost), 2)
     FROM order_economics)
        AS allocated_store_cost,

    ROUND(

        (SELECT SUM(fixed_store_cost)
         FROM night_store_costs)

        -

        (SELECT SUM(allocated_store_cost)
         FROM order_economics),

        2

    ) AS unallocated_store_cost;

-- 29. Compare final day and night economics
-- During post-launch, day contribution is ₹94.88 per delivery; night is −₹24.36. Night
-- generated −₹714,893.05 across 29,343 deliveries. AOV here is defined as original gross GMV
-- per delivered order; adjusted GMV is shown separately.
SELECT

    time_band,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(original_gmv), 2) AS gross_gmv,

    ROUND(SUM(adjusted_gmv), 2) AS adjusted_gmv,

    ROUND(AVG(original_gmv), 2) AS aov,

    ROUND(AVG(net_revenue), 2)
        AS revenue_per_order,

    ROUND(AVG(rider_cost), 2)
        AS rider_cost_per_order,

    ROUND(AVG(packaging_cost), 2)
        AS packaging_cost_per_order,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band

ORDER BY time_band;

-- 30. Compare city-wise night profitability
-- All four cities are loss-making. Bengaluru is closest to break-even (−₹4.69/order), followed
-- by Mumbai (−₹12.34), Gurugram (−₹53.49) and Hyderabad (−₹54.67). Gurugram and Hyderabad
-- together generate about 77.9% of aggregate night losses.
SELECT

    city,

    COUNT(*) AS night_orders,

    ROUND(AVG(original_gmv), 2)
        AS aov,

    ROUND(AVG(net_revenue), 2)
        AS revenue_per_order,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order,

    CASE
        WHEN SUM(contribution_margin) >= 0
        THEN 'Profitable'
        ELSE 'Loss-making'
    END AS profitability_status

FROM order_economics

WHERE time_band = 'Night'
  AND launch_period = 'Post-launch'

GROUP BY city

ORDER BY margin_per_order DESC;

-- 31. Inspect city-hour profitability
-- Group by city and IST hour for the dashboard heatmap. There are 88 observed city-hour
-- groups; absent 04:00–06:00 delivery observations should appear as no data, not zero margin.
SELECT

    city,
    order_hour,

    COUNT(*) AS delivered_orders,

    ROUND(AVG(net_revenue), 2)
        AS revenue_per_order,

    ROUND(AVG(rider_cost), 2)
        AS rider_cost_per_order,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY city, order_hour

ORDER BY city, order_hour;

-- 32. Compare city and operating hour bands
-- Contrast night (00–04), early morning (04–06), day (06–22) and late evening (22–24). All
-- four cities have negative night contribution and positive observed day and late-evening
-- contribution. Early morning has no observed delivered orders.
WITH hour_bands AS (

    SELECT
        *,

        CASE
            WHEN order_hour BETWEEN 0 AND 3
                THEN 'Night (00-04)'

            WHEN order_hour BETWEEN 4 AND 5
                THEN 'Early morning (04-06)'

            WHEN order_hour BETWEEN 6 AND 21
                THEN 'Day (06-22)'

            ELSE 'Late evening (22-00)'
        END AS hour_band

    FROM order_economics

    WHERE launch_period = 'Post-launch'

)

SELECT

    city,
    hour_band,

    COUNT(*) AS delivered_orders,

    ROUND(AVG(net_revenue), 2)
        AS revenue_per_order,

    ROUND(AVG(total_operating_cost), 2)
        AS cost_per_order,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin

FROM hour_bands

GROUP BY city, hour_band
ORDER BY city, MIN(order_hour);

-- 33. Estimate overall break-even demand
-- Divide fixed cost by unrounded average variable contribution and round up. The estimate is
-- 44,929 deliveries versus 29,343 observed: 15,586 additional orders or 53.12% growth,
-- assuming constant cost and average revenue.
WITH night_summary AS (

    SELECT

        COUNT(*) AS actual_orders,

        SUM(allocated_store_cost) AS fixed_cost,

        AVG(margin_before_store_cost)
            AS variable_margin_per_order

    FROM order_economics

    WHERE time_band = 'Night'
      AND launch_period = 'Post-launch'

)

SELECT

    actual_orders,

    ROUND(fixed_cost, 2)
        AS total_fixed_cost,

    ROUND(variable_margin_per_order, 2)
        AS variable_margin_per_order,

    CASE
        WHEN variable_margin_per_order > 0
        THEN CEIL(
            fixed_cost / variable_margin_per_order
        )
    END AS break_even_orders,

    CASE
        WHEN variable_margin_per_order > 0
        THEN CEIL(
            fixed_cost / variable_margin_per_order
        ) - actual_orders
    END AS additional_orders_required,

    CASE
        WHEN variable_margin_per_order > 0
        THEN ROUND(
            (
                CEIL(
                    fixed_cost / variable_margin_per_order
                ) / actual_orders - 1
            ) * 100,
            2
        )
    END AS required_growth_pct

FROM night_summary;

-- 34. Estimate city-specific break-even demand
-- Bengaluru requires 10.10% more orders, Mumbai 27.38%, Hyderabad 116.02%, Gurugram 119.26%.
-- These conditional scenarios are not forecasts; aggregate city targets need not sum to the
-- overall target because each uses a different contribution average.
WITH city_summary AS (

    SELECT

        city,

        COUNT(*) AS actual_orders,

        SUM(allocated_store_cost) AS fixed_cost,

        AVG(margin_before_store_cost)
            AS variable_margin_per_order

    FROM order_economics

    WHERE time_band = 'Night'
      AND launch_period = 'Post-launch'

    GROUP BY city

)

SELECT

    city,

    actual_orders,

    ROUND(fixed_cost, 2) AS fixed_cost,

    ROUND(variable_margin_per_order, 2)
        AS variable_margin_per_order,

    CASE
        WHEN variable_margin_per_order > 0
        THEN CEIL(
            fixed_cost / variable_margin_per_order
        )
    END AS break_even_orders,

    CASE
        WHEN variable_margin_per_order > 0
        THEN CEIL(
            fixed_cost / variable_margin_per_order
        ) - actual_orders
    END AS additional_orders_required,

    CASE
        WHEN variable_margin_per_order > 0
        THEN ROUND(
            (
                CEIL(
                    fixed_cost / variable_margin_per_order
                ) / actual_orders - 1
            ) * 100,
            2
        )
    END AS required_growth_pct

FROM city_summary

ORDER BY required_growth_pct;

-- 35. Review weekly night contribution trends
-- All eight post-launch weeks are loss-making. Week 1: 3,946 orders, −₹21.44/order; week 8:
-- 3,538 orders, −₹25.26/order. Higher fixed cost per order offsets improving revenue; this is
-- descriptive and does not establish a treatment novelty effect.
SELECT

    DATE_TRUNC('week', order_date)::DATE
        AS week_start,

    COUNT(*) AS night_orders,

    ROUND(AVG(original_gmv), 2)
        AS aov,

    ROUND(AVG(net_revenue), 2)
        AS revenue_per_order,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin

FROM order_economics

WHERE time_band = 'Night'
  AND launch_period = 'Post-launch'

GROUP BY week_start

ORDER BY week_start;

-- 36. Review store-level performance
-- All 16 night-enabled stores are loss-making over the eight weeks. SBEN01 is closest to
-- break-even at −₹2.61/order; SHYD02 has the lowest margin/order at −₹56.10. Store
-- consolidation requires separate capacity and service-coverage validation.
SELECT

    city,
    store_id,

    COUNT(*) AS night_orders,

    ROUND(AVG(original_gmv), 2)
        AS aov,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_order,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin,

    CASE
        WHEN SUM(contribution_margin) >= 0
        THEN 'Profitable'
        ELSE 'Loss-making'
    END AS profitability_status

FROM order_economics

WHERE time_band = 'Night'
  AND launch_period = 'Post-launch'

GROUP BY city, store_id

ORDER BY margin_per_order DESC;
