-- Zippto Night Owl | M4: Experiment analysis
-- Run after M1 and M2 on the existing DuckDB database.
-- SQL handles preparation, checks and descriptive metrics. Statistical tests
-- are implemented in notebooks/04_experiment_analysis_final.ipynb.

-- 01. Verify that the required analytical tables are available.
-- Notebook section: 1. Environment Setup and Database Connection
SHOW TABLES;

-- 02. Validate the delivered order count against M1 and M2.
-- Notebook section: 1. Environment Setup and Database Connection
SELECT
        COUNT(*) AS delivered_orders,
        COUNT(DISTINCT order_id) AS unique_orders
    FROM order_economics;

-- 03. Check assignment completeness and uniqueness.
-- Notebook section: 2. Experiment Assignment Validation
SELECT
        COUNT(*) AS total_assignment_records,

        COUNT(DISTINCT customer_id)
            AS unique_assigned_customers,

        COUNT(*) FILTER (
            WHERE customer_id IS NULL
        ) AS missing_customer_ids,

        COUNT(*) FILTER (
            WHERE experiment_group IS NULL
        ) AS missing_experiment_groups,

        COUNT(*) FILTER (
            WHERE experiment_group NOT IN (
                'control', 'free_delivery'
            )
        ) AS invalid_experiment_groups,

        COUNT(customer_id) -
        COUNT(DISTINCT customer_id)
            AS duplicate_customer_assignments

    FROM raw_experiment_assignment;

-- 04. Identify customers assigned to multiple experiment groups.
-- Notebook section: 2. Experiment Assignment Validation
SELECT
        customer_id,
        COUNT(DISTINCT experiment_group) AS assigned_groups

    FROM raw_experiment_assignment

    GROUP BY customer_id

    HAVING COUNT(DISTINCT experiment_group) > 1;

-- 05. Examine the distribution of assigned customers.
-- Notebook section: 2. Experiment Assignment Validation
SELECT
        experiment_group,

        COUNT(*) AS assigned_users,

        ROUND(
            100.0 * COUNT(*) /
            SUM(COUNT(*)) OVER (),
            2
        ) AS assignment_pct

    FROM raw_experiment_assignment

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- 06. Retrieve observed experiment group counts.
-- Notebook section: 3. Randomisation Validation — Sample Ratio Mismatch Test
SELECT
        experiment_group,
        COUNT(*) AS assigned_users

    FROM raw_experiment_assignment

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- 07. Inspect available customer characteristics.
-- Notebook section: 4. Pre-Experiment Customer Baseline Balance
DESCRIBE raw_customers;

-- 08. Verify customer table uniqueness.
-- Notebook section: 4. Pre-Experiment Customer Baseline Balance
SELECT
        COUNT(*) AS total_customer_records,
        COUNT(DISTINCT customer_id) AS unique_customers,
        COUNT(*) FILTER (
            WHERE customer_id IS NULL
        ) AS missing_customer_ids
    FROM raw_customers;

-- 09. Create one baseline record per assigned customer.
-- Notebook section: 4.1 Customer-Level Baseline Dataset
CREATE OR REPLACE TABLE experiment_baseline AS

    SELECT

        a.customer_id,

        a.experiment_group,

        COUNT(o.order_id) AS pre_launch_orders,

        COALESCE(
            SUM(o.original_gmv), 0
        ) AS pre_launch_gmv,

        CASE
            WHEN COUNT(o.order_id) > 0 THEN 1
            ELSE 0
        END AS pre_launch_active

    FROM raw_experiment_assignment a

    LEFT JOIN order_economics o

        ON a.customer_id = o.customer_id

        AND o.order_date >= DATE '2026-08-03'

        AND o.order_date < DATE '2026-09-28'

    GROUP BY
        a.customer_id,
        a.experiment_group;

-- 10. Verify baseline dataset completeness and uniqueness.
-- Notebook section: 4.1 Customer-Level Baseline Dataset
SELECT

        COUNT(*) AS total_records,

        COUNT(DISTINCT customer_id)
            AS unique_customers,

        COUNT(*) FILTER (
            WHERE pre_launch_orders = 0
        ) AS customers_without_orders,

        SUM(pre_launch_orders) AS total_pre_launch_orders

    FROM experiment_baseline;

-- 11. Compare purchasing behaviour before the experiment.
-- Notebook section: 4.2 Baseline Behaviour Comparison
SELECT

        experiment_group,

        COUNT(*) AS assigned_users,

        SUM(pre_launch_active) AS active_customers,

        ROUND(
            AVG(pre_launch_active) * 100,
            2
        ) AS purchase_rate_pct,

        SUM(pre_launch_orders) AS total_orders,

        ROUND(
            AVG(pre_launch_orders), 4
        ) AS orders_per_user,

        ROUND(
            AVG(pre_launch_gmv), 2
        ) AS gmv_per_user

    FROM experiment_baseline

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- 12. Compare the percentage of assigned users from each city.
-- Notebook section: 4.3 Geographic Balance
SELECT

        a.experiment_group,

        COALESCE(c.city, 'Unknown') AS city,

        COUNT(*) AS assigned_users,

        ROUND(
            100.0 * COUNT(*) /
            SUM(COUNT(*)) OVER (
                PARTITION BY a.experiment_group
            ),
            2
        ) AS city_share_pct

    FROM raw_experiment_assignment a

    LEFT JOIN raw_customers c
        ON a.customer_id = c.customer_id

    GROUP BY
        a.experiment_group,
        COALESCE(c.city, 'Unknown')

    ORDER BY city, a.experiment_group;

-- 13. Compare customer tenure at experiment launch.
-- Notebook section: 4.4 Customer Tenure Balance
SELECT

        a.experiment_group,

        COUNT(*) AS assigned_users,

        COUNT(*) FILTER (
            WHERE TRY_CAST(c.signup_date AS DATE) IS NULL
        ) AS invalid_or_missing_signup_dates,

        COUNT(*) FILTER (
            WHERE TRY_CAST(c.signup_date AS DATE)
                > DATE '2026-09-28'
        ) AS post_launch_signups,

        ROUND(
            AVG(
                DATE_DIFF(
                    'day',
                    TRY_CAST(c.signup_date AS DATE),
                    DATE '2026-09-28'
                )
            ) FILTER (
                WHERE TRY_CAST(c.signup_date AS DATE)
                    <= DATE '2026-09-28'
            ),
            2
        ) AS average_customer_tenure_days

    FROM raw_experiment_assignment a

    LEFT JOIN raw_customers c
        ON a.customer_id = c.customer_id

    GROUP BY a.experiment_group

    ORDER BY a.experiment_group;

-- 14. Load the customer-level baseline dataset into pandas.
-- Notebook section: 4.5 Standardized Mean Difference
SELECT *
    FROM experiment_baseline;

-- 15. Create the post-launch customer-level experiment dataset.
-- Notebook section: 5. Post-Launch Customer-Level Experiment Dataset
CREATE OR REPLACE TABLE experiment_user_metrics AS

    SELECT

        a.customer_id,

        a.experiment_group,

        COUNT(o.order_id) AS night_orders,

        CASE
            WHEN COUNT(o.order_id) > 0 THEN 1
            ELSE 0
        END AS night_conversion,

        COALESCE(SUM(o.original_gmv), 0)
            AS gross_gmv,

        COALESCE(SUM(o.net_revenue), 0)
            AS net_revenue,

        COALESCE(SUM(o.margin_before_store_cost), 0)
            AS variable_margin,

        COALESCE(SUM(o.allocated_store_cost), 0)
            AS allocated_store_cost,

        COALESCE(SUM(o.contribution_margin), 0)
            AS total_margin

    FROM raw_experiment_assignment a

    LEFT JOIN order_economics o

        ON a.customer_id = o.customer_id

        AND o.launch_period = 'Post-launch'

        AND o.time_band = 'Night'

    GROUP BY
        a.customer_id,
        a.experiment_group;

-- 16. Validate the customer-level experiment dataset.
-- Notebook section: 5. Post-Launch Customer-Level Experiment Dataset
SELECT

        COUNT(*) AS total_records,

        COUNT(DISTINCT customer_id)
            AS unique_customers,

        SUM(night_orders)
            AS total_night_orders,

        SUM(night_conversion)
            AS converted_customers,

        COUNT(*) FILTER (
            WHERE night_orders = 0
        ) AS non_converted_customers

    FROM experiment_user_metrics;

-- 17. Calculate experiment demand and financial KPIs.
-- Notebook section: 6. Experiment Performance Analysis
SELECT

        experiment_group,

        COUNT(*) AS assigned_users,

        SUM(night_conversion) AS converted_users,

        ROUND(
            AVG(night_conversion) * 100, 2
        ) AS conversion_rate_pct,

        SUM(night_orders) AS total_night_orders,

        ROUND(
            AVG(night_orders), 6
        ) AS orders_per_user,

        ROUND(
            SUM(gross_gmv), 2
        ) AS total_gmv,

        ROUND(
            SUM(gross_gmv) /
            NULLIF(SUM(night_orders), 0), 2
        ) AS aov,

        ROUND(
            SUM(total_margin), 2
        ) AS total_contribution_margin,

        ROUND(
            SUM(total_margin) /
            NULLIF(SUM(night_orders), 0), 2
        ) AS margin_per_order,

        ROUND(
            AVG(total_margin), 2
        ) AS margin_per_user,

        ROUND(
            AVG(variable_margin), 2
        ) AS variable_margin_per_user

    FROM experiment_user_metrics

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- 18. Load customer-level experiment data into pandas.
-- Notebook section: 7. Statistical Significance and Confidence Intervals
SELECT *
    FROM experiment_user_metrics;

-- 19. Create a complete customer-week experiment dataset.
-- Notebook section: 8. Weekly Novelty Effect Analysis
CREATE OR REPLACE TABLE experiment_weekly_users AS

    WITH weeks AS (

        SELECT

            CAST(
                DATE '2026-09-28'
                + week_number * INTERVAL '7 days'
                AS DATE
            ) AS week_start,

            week_number + 1 AS experiment_week

        FROM range(0, 8) AS t(week_number)

    ),

    weekly_orders AS (

        SELECT

            customer_id,

            DATE_TRUNC('week', order_date)::DATE
                AS week_start,

            COUNT(*) AS night_orders

        FROM order_economics

        WHERE launch_period = 'Post-launch'
          AND time_band = 'Night'

        GROUP BY customer_id, week_start

    )

    SELECT

        a.customer_id,

        a.experiment_group,

        w.experiment_week,

        w.week_start,

        COALESCE(o.night_orders, 0) AS night_orders,

        CASE
            WHEN COALESCE(o.night_orders, 0) > 0 THEN 1
            ELSE 0
        END AS weekly_conversion

    FROM raw_experiment_assignment a

    CROSS JOIN weeks w

    LEFT JOIN weekly_orders o

        ON a.customer_id = o.customer_id

        AND w.week_start = o.week_start;

-- 20. Verify the weekly experiment dataset.
-- Notebook section: 8. Weekly Novelty Effect Analysis
SELECT

        COUNT(*) AS total_customer_week_records,

        COUNT(DISTINCT customer_id) AS unique_customers,

        COUNT(DISTINCT experiment_week) AS experiment_weeks,

        SUM(night_orders) AS total_night_orders

    FROM experiment_weekly_users;

-- 21. Calculate weekly treatment effects on order frequency.
-- Notebook section: 8. Weekly Novelty Effect Analysis
WITH weekly_summary AS (

        SELECT

            experiment_week,

            week_start,

            experiment_group,

            AVG(night_orders) AS orders_per_user

        FROM experiment_weekly_users

        GROUP BY
            experiment_week,
            week_start,
            experiment_group

    ),

    comparison AS (

        SELECT

            experiment_week,

            week_start,

            MAX(orders_per_user) FILTER (
                WHERE experiment_group = 'control'
            ) AS control_frequency,

            MAX(orders_per_user) FILTER (
                WHERE experiment_group = 'free_delivery'
            ) AS treatment_frequency

        FROM weekly_summary

        GROUP BY experiment_week, week_start

    )

    SELECT

        experiment_week,

        week_start,

        ROUND(control_frequency, 6)
            AS control_orders_per_user,

        ROUND(treatment_frequency, 6)
            AS treatment_orders_per_user,

        ROUND(
            treatment_frequency - control_frequency,
            6
        ) AS absolute_effect,

        ROUND(
            100.0 * (
                treatment_frequency /
                NULLIF(control_frequency, 0) - 1
            ),
            2
        ) AS relative_lift_pct

    FROM comparison

    ORDER BY experiment_week;

-- 22. Calculate early and late order frequency for each customer.
-- Notebook section: 8.1 Formal Novelty Effect Test
CREATE OR REPLACE TABLE experiment_novelty AS

    WITH customer_periods AS (

        SELECT

            customer_id,

            experiment_group,

            AVG(night_orders) FILTER (
                WHERE experiment_week IN (1, 2)
            ) AS early_weekly_frequency,

            AVG(night_orders) FILTER (
                WHERE experiment_week IN (7, 8)
            ) AS late_weekly_frequency

        FROM experiment_weekly_users

        GROUP BY
            customer_id,
            experiment_group

    )

    SELECT

        *,

        late_weekly_frequency - early_weekly_frequency
            AS frequency_change

    FROM customer_periods;

-- 23. Validate the novelty analysis dataset.
-- Notebook section: 8.1 Formal Novelty Effect Test
SELECT

        COUNT(*) AS total_records,

        COUNT(DISTINCT customer_id)
            AS unique_customers,

        COUNT(*) FILTER (

            WHERE early_weekly_frequency IS NULL

               OR late_weekly_frequency IS NULL

        ) AS missing_period_values

    FROM experiment_novelty;

-- 24. Compare early and late frequency by experiment group.
-- Notebook section: 8.2 Early and Late Treatment Effect Comparison
SELECT

        experiment_group,

        COUNT(*) AS assigned_users,

        ROUND(
            AVG(early_weekly_frequency), 6
        ) AS early_frequency,

        ROUND(
            AVG(late_weekly_frequency), 6
        ) AS late_frequency,

        ROUND(
            AVG(frequency_change), 6
        ) AS average_change

    FROM experiment_novelty

    GROUP BY experiment_group

    ORDER BY experiment_group;

-- 25. Load customer-level novelty metrics.
-- Notebook section: 8.2 Early and Late Treatment Effect Comparison
SELECT *
    FROM experiment_novelty;

-- 26. Examine checkout delivery fees for both experimental groups.
-- Notebook section: 9. Treatment Compliance Validation
SELECT

        a.experiment_group,

        COUNT(*) AS delivered_night_orders,

        COUNT(*) FILTER (
            WHERE c.delivery_fee = 0
        ) AS zero_fee_orders,

        COUNT(*) FILTER (
            WHERE c.delivery_fee > 0
        ) AS paid_fee_orders,

        COUNT(*) FILTER (
            WHERE c.delivery_fee IS NULL
        ) AS missing_fee_orders,

        COUNT(*) FILTER (
            WHERE c.delivery_fee < 0
        ) AS negative_fee_orders,

        ROUND(
            AVG(c.delivery_fee), 2
        ) AS avg_delivery_fee,

        ROUND(
            100.0 * COUNT(*) FILTER (
                WHERE c.delivery_fee = 0
            ) / NULLIF(COUNT(*), 0),
            2
        ) AS zero_fee_pct

    FROM order_economics o

    JOIN clean_orders c
        ON o.order_id = c.order_id
        AND c.status = 'DELIVERED'

    JOIN raw_experiment_assignment a
        ON o.customer_id = a.customer_id

    WHERE o.launch_period = 'Post-launch'

      AND o.time_band = 'Night'

    GROUP BY a.experiment_group

    ORDER BY a.experiment_group;

-- 27. Inspect the distribution of checkout delivery fees.
-- Notebook section: 9. Treatment Compliance Validation
SELECT

        a.experiment_group,

        c.delivery_fee,

        COUNT(*) AS delivered_night_orders

    FROM order_economics o

    JOIN clean_orders c
        ON o.order_id = c.order_id
        AND c.status = 'DELIVERED'

    JOIN raw_experiment_assignment a
        ON o.customer_id = a.customer_id

    WHERE o.launch_period = 'Post-launch'

      AND o.time_band = 'Night'

    GROUP BY
        a.experiment_group,
        c.delivery_fee

    ORDER BY
        a.experiment_group,
        c.delivery_fee;
