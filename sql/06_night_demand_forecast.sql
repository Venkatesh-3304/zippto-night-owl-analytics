-- SQL from notebook cell 6
WITH calendar AS (

        SELECT
            generated_date::DATE AS order_date

        FROM GENERATE_SERIES(
            DATE '2026-09-28',
            DATE '2026-11-22',
            INTERVAL '1 day'
        ) AS dates(generated_date)

    ),

    demand AS (

        SELECT

            order_date,

            COUNT(*) AS night_orders,

            SUM(original_gmv) AS gross_gmv,

            SUM(contribution_margin)
                AS contribution_margin

        FROM order_economics

        WHERE time_band = 'Night'
          AND launch_period = 'Post-launch'

        GROUP BY order_date

    )

    SELECT

        c.order_date,

        COALESCE(d.night_orders, 0) AS night_orders,

        COALESCE(d.gross_gmv, 0) AS gross_gmv,

        COALESCE(d.contribution_margin, 0)
            AS contribution_margin

    FROM calendar c

    LEFT JOIN demand d
        ON c.order_date = d.order_date

    ORDER BY c.order_date;

-- SQL from notebook cell 34
SELECT

        COUNT(*) AS historical_orders,

        SUM(margin_before_store_cost)
            AS historical_variable_margin,

        AVG(margin_before_store_cost)
            AS variable_margin_per_order,

        SUM(allocated_store_cost)
            AS historical_fixed_cost

    FROM order_economics

    WHERE time_band = 'Night'
      AND launch_period = 'Post-launch';

-- SQL from notebook cell 34
SELECT COUNT(*) AS night_enabled_stores

    FROM raw_stores

    WHERE CAST(night_enabled AS BOOLEAN) = TRUE;