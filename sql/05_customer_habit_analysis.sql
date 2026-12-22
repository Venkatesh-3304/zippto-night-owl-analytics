-- SQL query from notebook cell 5
SHOW TABLES;

-- SQL query from notebook cell 7
SELECT
        COUNT(*) AS delivered_orders,
        COUNT(DISTINCT order_id) AS unique_orders,
        COUNT(DISTINCT customer_id) AS ordering_customers,
        MIN(order_date) AS first_order_date,
        MAX(order_date) AS last_order_date
    FROM order_economics;

-- SQL query from notebook cell 8
SELECT
        launch_period,
        time_band,
        COUNT(*) AS delivered_orders,
        COUNT(DISTINCT customer_id) AS ordering_customers,
        ROUND(SUM(original_gmv), 2) AS gross_gmv,
        ROUND(SUM(contribution_margin), 2)
            AS total_contribution_margin
    FROM order_economics
    GROUP BY launch_period, time_band
    ORDER BY MIN(order_date), time_band;

-- SQL query from notebook cell 10
CREATE OR REPLACE TABLE customer_habit_metrics AS

    SELECT

        a.customer_id,
        a.experiment_group,

        COUNT(o.order_id) FILTER (
            WHERE o.launch_period = 'Pre-launch'
              AND o.time_band = 'Day'
        ) AS pre_day_orders,

        COUNT(o.order_id) FILTER (
            WHERE o.launch_period = 'Post-launch'
              AND o.time_band = 'Day'
        ) AS post_day_orders,

        COUNT(o.order_id) FILTER (
            WHERE o.launch_period = 'Post-launch'
              AND o.time_band = 'Night'
        ) AS post_night_orders,

        COALESCE(SUM(o.original_gmv) FILTER (
            WHERE o.launch_period = 'Pre-launch'
              AND o.time_band = 'Day'
        ), 0) AS pre_day_gmv,

        COALESCE(SUM(o.original_gmv) FILTER (
            WHERE o.launch_period = 'Post-launch'
              AND o.time_band = 'Day'
        ), 0) AS post_day_gmv,

        COALESCE(SUM(o.contribution_margin) FILTER (
            WHERE o.launch_period = 'Pre-launch'
              AND o.time_band = 'Day'
        ), 0) AS pre_day_margin,

        COALESCE(SUM(o.contribution_margin) FILTER (
            WHERE o.launch_period = 'Post-launch'
              AND o.time_band = 'Day'
        ), 0) AS post_day_margin,

        COALESCE(SUM(o.contribution_margin) FILTER (
            WHERE o.launch_period = 'Post-launch'
              AND o.time_band = 'Night'
        ), 0) AS post_night_margin

    FROM raw_experiment_assignment a

    LEFT JOIN order_economics o
        ON a.customer_id = o.customer_id

    GROUP BY
        a.customer_id,
        a.experiment_group;

-- SQL query from notebook cell 12
SELECT

        COUNT(*) AS total_customers,

        COUNT(DISTINCT customer_id)
            AS unique_customers,

        SUM(pre_day_orders)
            AS total_pre_day_orders,

        SUM(post_day_orders)
            AS total_post_day_orders,

        SUM(post_night_orders)
            AS total_night_orders,

        COUNT(*) FILTER (
            WHERE post_night_orders > 0
        ) AS night_customers,

        COUNT(*) FILTER (
            WHERE post_night_orders = 0
        ) AS non_night_customers,

        ROUND(SUM(post_night_margin), 2)
            AS total_night_margin

    FROM customer_habit_metrics;

-- SQL query from notebook cell 14
CREATE OR REPLACE TABLE customer_habit_segments AS

    SELECT

        *,

        CASE
            WHEN post_night_orders >= 1
                THEN 'Night User'
            ELSE 'Non-night User'
        END AS customer_segment,

        post_day_orders - pre_day_orders
            AS day_order_change,

        post_day_gmv - pre_day_gmv
            AS day_gmv_change,

        post_day_margin - pre_day_margin
            AS day_margin_change

    FROM customer_habit_metrics;

-- SQL query from notebook cell 14
SELECT

        customer_segment,

        COUNT(*) AS total_customers,

        ROUND(
            100.0 * COUNT(*) /
            SUM(COUNT(*)) OVER (),
            2
        ) AS customer_share_pct

    FROM customer_habit_segments

    GROUP BY customer_segment

    ORDER BY customer_segment;

-- SQL query from notebook cell 16
SELECT

        customer_segment,

        COUNT(*) AS total_customers,

        SUM(pre_day_orders)
            AS total_pre_day_orders,

        SUM(post_day_orders)
            AS total_post_day_orders,

        ROUND(
            100.0 * AVG(
                CASE WHEN pre_day_orders > 0
                    THEN 1.0 ELSE 0.0 END
            ), 2
        ) AS pre_purchase_rate_pct,

        ROUND(
            100.0 * AVG(
                CASE WHEN post_day_orders > 0
                    THEN 1.0 ELSE 0.0 END
            ), 2
        ) AS post_purchase_rate_pct,

        ROUND(AVG(pre_day_orders), 4)
            AS pre_orders_per_customer,

        ROUND(AVG(post_day_orders), 4)
            AS post_orders_per_customer,

        ROUND(AVG(day_order_change), 4)
            AS absolute_order_change,

        ROUND(
            100.0 * AVG(day_order_change) /
            NULLIF(AVG(pre_day_orders), 0),
            2
        ) AS order_growth_pct

    FROM customer_habit_segments

    GROUP BY customer_segment

    ORDER BY customer_segment;

-- SQL query from notebook cell 18
SELECT

        customer_segment,

        COUNT(*) AS total_customers,

        ROUND(SUM(pre_day_gmv), 2)
            AS pre_day_gmv,

        ROUND(SUM(post_day_gmv), 2)
            AS post_day_gmv,

        ROUND(AVG(pre_day_gmv), 2)
            AS pre_gmv_per_customer,

        ROUND(AVG(post_day_gmv), 2)
            AS post_gmv_per_customer,

        ROUND(AVG(day_gmv_change), 2)
            AS gmv_change_per_customer,

        ROUND(SUM(pre_day_margin), 2)
            AS pre_day_margin,

        ROUND(SUM(post_day_margin), 2)
            AS post_day_margin,

        ROUND(AVG(pre_day_margin), 2)
            AS pre_margin_per_customer,

        ROUND(AVG(post_day_margin), 2)
            AS post_margin_per_customer,

        ROUND(AVG(day_margin_change), 2)
            AS margin_change_per_customer,

        ROUND(SUM(day_margin_change), 2)
            AS total_day_margin_change,

        ROUND(SUM(post_night_margin), 2)
            AS total_night_margin

    FROM customer_habit_segments

    GROUP BY customer_segment

    ORDER BY customer_segment;

-- SQL query from notebook cell 20
SELECT *
    FROM customer_habit_segments;

-- SQL query from notebook cell 24
SELECT

        experiment_group,

        COUNT(*) AS assigned_users,

        ROUND(AVG(pre_day_orders), 4)
            AS pre_day_orders_per_user,

        ROUND(AVG(post_day_orders), 4)
            AS post_day_orders_per_user,

        ROUND(AVG(day_order_change), 4)
            AS day_order_change_per_user,

        ROUND(AVG(post_day_gmv), 2)
            AS post_day_gmv_per_user,

        ROUND(AVG(post_day_margin), 2)
            AS post_day_margin_per_user,

        ROUND(AVG(day_margin_change), 2)
            AS day_margin_change_per_user,

        ROUND(AVG(post_night_margin), 2)
            AS night_margin_per_user,

        ROUND(
            AVG(post_day_margin + post_night_margin), 2
        ) AS combined_margin_per_user

    FROM customer_habit_segments

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- SQL query from notebook cell 28
SELECT

        h.customer_id,
        h.experiment_group,
        h.post_day_margin,

        e.variable_margin AS night_variable_margin,

        h.post_day_margin + e.variable_margin
            AS combined_variable_margin

    FROM customer_habit_segments h

    LEFT JOIN experiment_user_metrics e
        ON h.customer_id = e.customer_id
        AND h.experiment_group = e.experiment_group;