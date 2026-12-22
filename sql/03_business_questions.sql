-- ZIPPTO NIGHT OWL | M3: Official 12 business questions
-- Analyst: Venkatesh Ravva | Dataset v1.1 | DuckDB SQL
-- Prerequisites: M1 and M2 analytical tables already created.
-- Post-launch: 2026-09-28 onwards; Night: [00:00,04:00) IST.
-- Saved order_economics includes all delivered orders and linked refunds.
-- All queries copied from the user's executed M3 notebook.


-- Q1 — Delivered orders after cleaning
-- Official question: How many delivered orders are there after cleaning (all 16 weeks)?
-- Objective: Establish the valid full-period order volume after M1.
-- Method: Count delivered rows in clean_orders over all 16 weeks; retain only status
-- DELIVERED. Refund rows and cancellations are not new delivered orders.
-- Verified result: 316,981 delivered orders.
-- Limitation: The count is deliveries, not all cleaned transaction records or attempted
-- orders.
SELECT
    COUNT(*) AS delivered_orders
FROM clean_orders
WHERE status = 'DELIVERED';


-- Q2 — Rank cities by net GMV
-- Official question: What is the net GMV (GMV minus refunds) by city since launch? Rank the cities.
-- Objective: Identify the largest merchandise-volume markets after refunds.
-- Method: Group post-launch deliveries by normalized city; sum original GMV, signed
-- refunds and adjusted GMV. Rank unrounded net GMV descending with DENSE_RANK.
-- Verified result: Bengaluru ₹32,123,771.74; Mumbai ₹29,164,027.49; Gurugram
-- ₹17,017,372.66; Hyderabad ₹16,815,852.52.
-- Limitation: Refunds follow original order timestamps; observed later refunds are
-- included.
SELECT

    DENSE_RANK() OVER (
        ORDER BY SUM(adjusted_gmv) DESC
    ) AS city_rank,

    city,

    ROUND(SUM(original_gmv), 2) AS gross_gmv,

    ROUND(-SUM(refund_gmv), 2) AS refunded_gmv,

    ROUND(SUM(adjusted_gmv), 2) AS net_gmv

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY city

ORDER BY city_rank;


-- Q3 — Night-order share
-- Official question: What share of orders since launch are night orders (%)?
-- Objective: Measure uptake of the midnight service relative to all post-launch
-- deliveries.
-- Method: Count Night (00:00–03:59:59 IST) order rows and divide by all post-launch
-- delivered rows; multiply by 100. NULLIF protects against division by zero.
-- Verified result: 29,343 of 173,726 deliveries = 16.89%.
-- Limitation: Share is descriptive, not proof that night orders are incremental rather
-- than displaced day orders.
SELECT

    COUNT(*) AS total_orders,

    COUNT(*) FILTER (
        WHERE time_band = 'Night'
    ) AS night_orders,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE time_band = 'Night'
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS night_order_share_pct

FROM order_economics

WHERE launch_period = 'Post-launch';


-- Q4 — Gross average order value
-- Official question: What is the average order value (GMV) of night orders and of day orders since launch?
-- Objective: Compare the basket value of day and night customers.
-- Method: AVG(original_gmv) over post-launch delivered orders grouped by time_band; gross
-- GMV is deliberately used rather than adjusted GMV.
-- Verified result: Day ₹575.30; Night ₹475.08.
-- Limitation: AOV differences may reflect customer/product mix and not a causal time-of-
-- day effect.
SELECT

    time_band,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(original_gmv), 2) AS gross_gmv,

    ROUND(AVG(original_gmv), 2) AS aov

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band

ORDER BY time_band;


-- Q5 — On-time delivery percentage
-- Official question: What is the on-time % (delivered within the promised minutes) for night and for day orders since launch?
-- Objective: Compare delivery performance relative to each order’s promise.
-- Method: Count is_on_time = TRUE (delivered_minutes <= promised_minutes) divided by all
-- delivered orders within each post-launch time band.
-- Verified result: Day 96,136/144,383 = 66.58%; Night 23,566/29,343 = 80.31%.
-- Limitation: This does not establish shorter absolute delivery times or a causal
-- improvement; promises and order mix may differ.
SELECT

    time_band,

    COUNT(*) AS delivered_orders,

    COUNT(*) FILTER (
        WHERE is_on_time = TRUE
    ) AS on_time_orders,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE is_on_time = TRUE
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS on_time_pct

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band

ORDER BY time_band;


-- Q6 — Fully allocated contribution margin per delivery
-- Official question: What is the contribution margin per order for night and for day orders since launch (net revenue after discounts, minus rider cost, packaging and night store cost, including store-nights with no orders)?
-- Objective: Resolve the CFO’s unit economics question.
-- Method: AVG(contribution_margin) in each post-launch time band; margin = 22% ×
-- (adjusted GMV − discount) + delivery fee − hourly rider cost − packaging − allocated
-- fixed store cost. M2 generated all 896 eligible store-nights, including zero-delivery
-- nights; none were empty.
-- Verified result: Day +₹94.88/order; Night −₹24.36/order. Night revenue ₹110.87, rider
-- ₹58.00, packaging ₹7.00 and fixed store cost ₹70.23 per order.
-- Limitation: No unspecified cancellation sunk costs or overheads are included. If data
-- has zero-delivery store-nights, unallocated fixed cost must be included separately. It
-- is zero in v1.1.
SELECT

    time_band,

    COUNT(*) AS delivered_orders,

    ROUND(AVG(net_revenue), 2)
        AS net_revenue_per_order,

    ROUND(AVG(rider_cost), 2)
        AS rider_cost_per_order,

    ROUND(AVG(packaging_cost), 2)
        AS packaging_cost_per_order,

    ROUND(AVG(allocated_store_cost), 2)
        AS store_cost_per_order,

    ROUND(AVG(contribution_margin), 2)
        AS contribution_margin_per_order

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band

ORDER BY time_band;


-- Q7 — Worst city by night margin per order
-- Official question: Which city has the most negative contribution margin per night order?
-- Objective: Identify the city requiring the most attention per delivery.
-- Method: Filter post-launch Night deliveries; group by city; sort unrounded average
-- contribution ascending and limit to one row.
-- Verified result: Hyderabad: 5,061 night deliveries, −₹54.67/order, −₹276,700.42 total.
-- Limitation: City-level associations reflect volume, cost allocation and customer mix;
-- closing stores requires capacity and coverage evaluation.
SELECT

    city,

    COUNT(*) AS night_orders,

    ROUND(SUM(contribution_margin), 2)
        AS total_contribution_margin,

    ROUND(AVG(contribution_margin), 2)
        AS margin_per_night_order

FROM order_economics

WHERE launch_period = 'Post-launch'
  AND time_band = 'Night'

GROUP BY city

ORDER BY AVG(contribution_margin)

LIMIT 1;


-- Q8 — Night customer repeat rate
-- Official question: What is the night repeat rate: of customers with at least one night order since launch, what % placed 2 or more?
-- Objective: Assess repeat use of the midnight service.
-- Method: Group post-launch night deliveries by customer_id, count orders per customer,
-- and divide customers with at least 2 night deliveries by customers with at least 1.
-- Verified result: 7,687 repeat night customers / 8,968 night customers = 85.72%.
-- Limitation: This is conditional on adopting night delivery and does not prove causal
-- habit formation or incremental day behavior.
WITH customer_night_orders AS (

    SELECT

        customer_id,

        COUNT(*) AS night_orders

    FROM order_economics

    WHERE launch_period = 'Post-launch'
      AND time_band = 'Night'

    GROUP BY customer_id

)

SELECT

    COUNT(*) AS night_customers,

    COUNT(*) FILTER (
        WHERE night_orders >= 2
    ) AS repeat_night_customers,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE night_orders >= 2
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS night_repeat_rate_pct

FROM customer_night_orders;


-- Q9 — Refund rate by time band
-- Official question: What is the refund rate (refunded GMV as % of GMV) for night and for day orders since launch?
-- Objective: Compare losses in merchandise value due to refunds.
-- Method: Sum negative refund GMV attached to the original post-launch delivery; negate
-- to a positive refunded amount; divide by gross original GMV and multiply by 100.
-- Verified result: Day ₹1,503,782.75 / ₹83,063,651.18 = 1.81%; Night ₹378,998.28 /
-- ₹13,940,154.26 = 2.72%.
-- Limitation: This is value-based, not the share of orders refunded; observed refund
-- timing determines coverage.
SELECT

    time_band,

    ROUND(SUM(original_gmv), 2)
        AS gross_gmv,

    ROUND(-SUM(refund_gmv), 2)
        AS refunded_gmv,

    ROUND(
        100.0 * (-SUM(refund_gmv))
        / NULLIF(SUM(original_gmv), 0),
        2
    ) AS refund_rate_pct

FROM order_economics

WHERE launch_period = 'Post-launch'

GROUP BY time_band

ORDER BY time_band;


-- Q10 — Duplicate order rows removed
-- Official question: How many duplicate order rows did you remove?
-- Objective: Quantify the exact and logical duplicate fixes from M1.
-- Method: Compare raw count to exact-deduplicated count and then normalized distinct
-- count; the sum of those reductions is total duplicates.
-- Verified result: 1,133 exact + 2,569 logical = 3,702 rows. Raw 340,249 → 339,116 →
-- 336,547.
-- Limitation: Test orders are excluded separately; legitimate refund records are not
-- duplicates.
SELECT

    (SELECT COUNT(*) FROM raw_orders)
        AS raw_records,

    (SELECT COUNT(*) FROM orders_deduplicated)
        AS after_exact_deduplication,

    (SELECT COUNT(*) FROM orders_normalized)
        AS after_logical_deduplication,

    (SELECT COUNT(*) FROM raw_orders)
    -
    (SELECT COUNT(*) FROM orders_deduplicated)
        AS exact_duplicates_removed,

    (SELECT COUNT(*) FROM orders_deduplicated)
    -
    (SELECT COUNT(*) FROM orders_normalized)
        AS logical_duplicates_removed,

    (SELECT COUNT(*) FROM raw_orders)
    -
    (SELECT COUNT(*) FROM orders_normalized)
        AS total_duplicates_removed;


-- Q11 — Raw UTC timestamp count
-- Official question: How many raw rows have timestamps stamped in UTC?
-- Objective: Quantify mixed timestamp formatting before any transformation.
-- Method: Count raw created_at values ending in Z after trimming. Use raw_orders, before
-- exact deduplication.
-- Verified result: 102,224 UTC-marked rows out of 340,249 raw records.
-- Limitation: 102,044 was the count after exact deduplication, not the requested raw
-- count.
SELECT

    COUNT(*) AS total_raw_records,

    COUNT(*) FILTER (
        WHERE TRIM(created_at) LIKE '%Z'
    ) AS raw_utc_rows

FROM raw_orders;


-- Q12 prerequisite: Assignment counts and unique IDs
SELECT
    experiment_group,

    COUNT(*) AS assignment_records,

    COUNT(DISTINCT customer_id)
        AS assigned_users

FROM raw_experiment_assignment

GROUP BY experiment_group

ORDER BY experiment_group;


-- Q12 prerequisite: Night order assignment coverage
SELECT

    COUNT(*) AS unmatched_night_orders

FROM order_economics o

LEFT JOIN raw_experiment_assignment a
    ON o.customer_id = a.customer_id

WHERE o.launch_period = 'Post-launch'
  AND o.time_band = 'Night'
  AND a.customer_id IS NULL;


-- Q12 — Experiment frequency and lift
-- Official question: Experiment: how many night orders per assigned user did the free-delivery group and the control group place since launch, and what is the % lift?
-- Objective: Compare frequency for free-delivery and control assignments.
-- Method: Start from all assigned users, LEFT JOIN post-launch Night deliveries, count
-- orders per user including zero purchases, and average by randomized group. Lift = 100 ×
-- (free-delivery frequency/control frequency − 1).
-- Verified result: Control: 20,902 users, 13,589 orders, 0.650129/user. Free delivery:
-- 21,098 users, 15,754 orders, 0.746706/user. Lift: 14.85%.
-- Limitation: Group sizes and coverage are checked, but significance, confidence
-- intervals, baseline balance and incremental contribution are investigated in M4.
WITH user_orders AS (

    SELECT

        a.customer_id,
        a.experiment_group,

        COUNT(o.order_id) AS night_orders

    FROM raw_experiment_assignment a

    LEFT JOIN order_economics o
        ON a.customer_id = o.customer_id
        AND o.launch_period = 'Post-launch'
        AND o.time_band = 'Night'

    GROUP BY
        a.customer_id,
        a.experiment_group

),

group_summary AS (

    SELECT

        experiment_group,

        COUNT(*) AS assigned_users,

        SUM(night_orders) AS total_night_orders,

        AVG(night_orders)
            AS orders_per_assigned_user

    FROM user_orders

    GROUP BY experiment_group

)

SELECT

    experiment_group,

    assigned_users,

    total_night_orders,

    ROUND(
        orders_per_assigned_user,
        6
    ) AS night_orders_per_assigned_user,

    ROUND(
        100.0 * (
            orders_per_assigned_user /
            NULLIF(
                (
                    SELECT orders_per_assigned_user
                    FROM group_summary
                    WHERE experiment_group = 'control'
                ),
                0
            ) - 1
        ),
        2
    ) AS lift_vs_control_pct

FROM group_summary

ORDER BY experiment_group;
