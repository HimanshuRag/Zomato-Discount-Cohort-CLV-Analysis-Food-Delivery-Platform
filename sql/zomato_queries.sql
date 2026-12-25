-- ============================================================
-- ZOMATO DISCOUNT COHORT ANALYSIS — SQL QUERIES
-- Project by: Gunika Sharma
-- Database: SQLite / PostgreSQL / MySQL compatible
-- ============================================================
-- Run these queries after loading cleaned_orders.csv
-- into a table named: orders
-- and customers.csv into a table named: customers
--
-- orders.pre_acquisition_order marks rows whose order_date is before the
-- customer's acquisition_date. Those rows are a generation anomaly and are
-- excluded from the analysis population through the view below.
-- ============================================================

DROP VIEW IF EXISTS orders_analysis;
CREATE VIEW orders_analysis AS
SELECT *
FROM orders
WHERE COALESCE(pre_acquisition_order, 0) IN (0, 'False', 'false')
  AND date(order_date) >= date(acquisition_date);


-- ============================================================
-- QUERY 1 — Basic data health check
-- Always run this first to understand your data
-- ============================================================

SELECT
    COUNT(*)                                        AS total_orders,
    COUNT(DISTINCT customer_id)                     AS unique_customers,
    MIN(order_date)                                 AS earliest_order,
    MAX(order_date)                                 AS latest_order,
    ROUND(AVG(gross_order_value), 2)                AS avg_order_value,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct,
    SUM(CASE WHEN discount_pct > 0 THEN 1 ELSE 0 END) AS orders_with_discount,
    ROUND(
        100.0 * SUM(CASE WHEN discount_pct > 0 THEN 1 ELSE 0 END) / COUNT(*), 1
    )                                               AS pct_orders_discounted
FROM orders_analysis;


-- ============================================================
-- QUERY 2 — Acquisition type breakdown
-- How many customers came through discount vs organic?
-- ============================================================

SELECT
    acquisition_type,
    COUNT(DISTINCT customer_id)                     AS total_customers,
    COUNT(*)                                        AS total_orders,
    ROUND(AVG(gross_order_value), 2)                AS avg_order_value,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct,
    ROUND(AVG(paid_amount), 2)                      AS avg_paid_amount,
    ROUND(AVG(net_revenue), 2)                      AS avg_net_revenue_per_order
FROM orders_analysis
GROUP BY acquisition_type
ORDER BY total_customers DESC;


-- ============================================================
-- QUERY 3 — Cohort retention table
-- Core cohort analysis: what % of each month's new customers
-- are still ordering in months 1, 2, 3, 4, 5, 6?
-- ============================================================

WITH first_orders AS (
    -- Step 1: Find each customer's first order month (cohort)
    SELECT
        customer_id,
        MIN(DATE(order_date, 'start of month'))     AS cohort_month
    FROM orders_analysis
    GROUP BY customer_id
),

monthly_orders AS (
    -- Step 2: For each customer, find every month they ordered
    SELECT
        o.customer_id,
        f.cohort_month,
        DATE(o.order_date, 'start of month')        AS order_month
    FROM orders_analysis o
    JOIN first_orders f ON o.customer_id = f.customer_id
),

cohort_size AS (
    -- Step 3: Count how many customers acquired in each cohort month
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_id)                 AS cohort_customers
    FROM first_orders
    GROUP BY cohort_month
),

monthly_active AS (
    -- Step 4: Count active customers by cohort and order month
    SELECT
        m.cohort_month,
        m.order_month,
        COUNT(DISTINCT m.customer_id)               AS active_customers,
        -- Month number since acquisition (0 = first month)
        CAST(
            (strftime('%Y', m.order_month) - strftime('%Y', m.cohort_month)) * 12
            + (strftime('%m', m.order_month) - strftime('%m', m.cohort_month))
        AS INTEGER)                                 AS month_number
    FROM monthly_orders m
    GROUP BY m.cohort_month, m.order_month
)

-- Step 5: Calculate retention rate
SELECT
    a.cohort_month,
    c.cohort_customers,
    a.month_number,
    a.active_customers,
    ROUND(100.0 * a.active_customers / c.cohort_customers, 1) AS retention_pct
FROM monthly_active a
JOIN cohort_size c ON a.cohort_month = c.cohort_month
WHERE a.month_number BETWEEN 0 AND 6
ORDER BY a.cohort_month, a.month_number;


-- ============================================================
-- QUERY 4 — Retention comparison: Discount vs Organic
-- Directly answers: who retains better?
-- ============================================================

WITH first_orders AS (
    SELECT customer_id, MIN(order_date) AS first_order_date
    FROM orders_analysis
    GROUP BY customer_id
),

orders_with_days AS (
    SELECT
        o.customer_id,
        o.acquisition_type,
        o.order_date,
        f.first_order_date,
        JULIANDAY(o.order_date) - JULIANDAY(f.first_order_date) AS days_since_first
    FROM orders_analysis o
    JOIN first_orders f ON o.customer_id = f.customer_id
)

SELECT
    acquisition_type,
    COUNT(DISTINCT customer_id)                     AS total_customers,

    -- 30-day retention: % of acquired customers who ordered again within 30 days
    ROUND(100.0 * COUNT(DISTINCT CASE
        WHEN days_since_first BETWEEN 1 AND 30 THEN customer_id END)
        / COUNT(DISTINCT customer_id), 1)           AS retention_30d_pct,

    -- 60-day retention
    ROUND(100.0 * COUNT(DISTINCT CASE
        WHEN days_since_first BETWEEN 1 AND 60 THEN customer_id END)
        / COUNT(DISTINCT customer_id), 1)           AS retention_60d_pct,

    -- 90-day retention
    ROUND(100.0 * COUNT(DISTINCT CASE
        WHEN days_since_first BETWEEN 1 AND 90 THEN customer_id END)
        / COUNT(DISTINCT customer_id), 1)           AS retention_90d_pct,

    ROUND(AVG(CASE WHEN days_since_first > 0 THEN days_since_first END), 1) AS avg_days_between_orders
FROM orders_with_days
GROUP BY acquisition_type;


-- ============================================================
-- QUERY 5 — Customer Lifetime Value (CLV) by acquisition type
-- ============================================================

WITH customer_metrics AS (
    SELECT
        customer_id,
        acquisition_type,
        COUNT(*)                                    AS total_orders,
        SUM(paid_amount)                            AS total_revenue,
        AVG(paid_amount)                            AS avg_order_value,
        AVG(discount_pct)                           AS avg_discount_pct,
        SUM(net_revenue)                            AS total_net_revenue,
        MIN(order_date)                             AS first_order_date,
        MAX(order_date)                             AS last_order_date,
        JULIANDAY(MAX(order_date)) - JULIANDAY(MIN(order_date)) AS lifespan_days
    FROM orders_analysis
    GROUP BY customer_id, acquisition_type
),

clv_calc AS (
    SELECT
        *,
        -- Orders per month, using a 30-day minimum active span.
        -- This matches notebook 2. A 1-day floor would treat a single-order
        -- customer as 30 orders per month and inflate 12-month CLV.
        total_orders / (MAX(lifespan_days, 30) / 30.0) AS orders_per_month,

        -- Estimated 12-month CLV = average order value x orders per month x 12
        avg_order_value * total_orders / (MAX(lifespan_days, 30) / 30.0) * 12 AS clv_12m_est
    FROM customer_metrics
)

SELECT
    acquisition_type,
    COUNT(*)                                        AS customer_count,
    ROUND(AVG(total_orders), 1)                     AS avg_orders_per_customer,
    ROUND(AVG(avg_order_value), 2)                  AS avg_order_value_inr,
    ROUND(AVG(avg_discount_pct), 1)                 AS avg_discount_pct,
    ROUND(AVG(clv_12m_est), 0)                      AS avg_clv_12m_inr,
    ROUND(AVG(total_net_revenue), 2)                AS avg_net_revenue_per_customer,
    ROUND(AVG(lifespan_days), 0)                    AS avg_customer_lifespan_days
FROM clv_calc
GROUP BY acquisition_type
ORDER BY avg_clv_12m_inr DESC;


-- ============================================================
-- QUERY 6 — Margin erosion by restaurant category
-- Which categories are the biggest discount burden?
-- ============================================================

SELECT
    restaurant_category,
    COUNT(*)                                        AS total_orders,
    ROUND(SUM(gross_order_value), 0)                AS total_gross_value_inr,
    ROUND(SUM(paid_amount), 0)                      AS total_paid_inr,
    ROUND(SUM(gross_order_value - paid_amount), 0)  AS total_discount_cost_inr,
    ROUND(SUM(gross_margin), 0)                     AS total_gross_margin_inr,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct,
    ROUND(
        100.0 * SUM(gross_order_value - paid_amount) / SUM(gross_order_value), 1
    )                                               AS discount_pct_of_revenue,
    ROUND(
        100.0 * (SUM(gross_margin) - SUM(gross_order_value - paid_amount) * 0.5)
        / SUM(gross_order_value), 1
    )                                               AS net_margin_pct_after_discount
FROM orders_analysis
GROUP BY restaurant_category
ORDER BY net_margin_pct_after_discount ASC;


-- ============================================================
-- QUERY 7 — Discount dependency detection
-- Which customers only order when there's a discount?
-- ============================================================

WITH customer_disc_behaviour AS (
    SELECT
        customer_id,
        acquisition_type,
        COUNT(*)                                                AS total_orders,
        SUM(CASE WHEN discount_pct > 0 THEN 1 ELSE 0 END)      AS discounted_orders,
        SUM(CASE WHEN discount_pct = 0 THEN 1 ELSE 0 END)      AS full_price_orders,
        ROUND(AVG(discount_pct), 1)                             AS avg_discount_pct,
        ROUND(AVG(paid_amount), 2)                              AS avg_order_value
    FROM orders_analysis
    GROUP BY customer_id, acquisition_type
)

SELECT
    acquisition_type,
    CASE
        WHEN 100.0 * discounted_orders / total_orders > 70 THEN 'Coupon Dependent (>70%)'
        WHEN 100.0 * discounted_orders / total_orders > 40 THEN 'Discount Inclined (40–70%)'
        ELSE 'Organic Buyer (<40%)'
    END                                                         AS customer_segment,
    COUNT(*)                                                    AS customer_count,
    ROUND(AVG(avg_discount_pct), 1)                             AS avg_disc_pct,
    ROUND(AVG(avg_order_value), 2)                              AS avg_order_value_inr,
    ROUND(AVG(total_orders), 1)                                 AS avg_orders
FROM customer_disc_behaviour
GROUP BY acquisition_type, customer_segment
ORDER BY acquisition_type, customer_count DESC;


-- ============================================================
-- QUERY 8 — Top 20% of customers driving revenue
-- Pareto principle: do 20% of customers = 80% of revenue?
-- ============================================================

WITH customer_revenue AS (
    SELECT
        customer_id,
        acquisition_type,
        SUM(paid_amount)                            AS total_revenue,
        NTILE(5) OVER (ORDER BY SUM(paid_amount) DESC) AS revenue_quintile
    FROM orders_analysis
    GROUP BY customer_id, acquisition_type
)

SELECT
    revenue_quintile,
    COUNT(*)                                        AS customer_count,
    ROUND(SUM(total_revenue), 0)                    AS total_revenue_inr,
    ROUND(
        100.0 * SUM(total_revenue) /
        SUM(SUM(total_revenue)) OVER (), 1
    )                                               AS pct_of_total_revenue,
    COUNT(CASE WHEN acquisition_type = 'discount_acquired' THEN 1 END) AS discount_customers,
    COUNT(CASE WHEN acquisition_type = 'organic_acquired'  THEN 1 END) AS organic_customers
FROM customer_revenue
GROUP BY revenue_quintile
ORDER BY revenue_quintile;


-- ============================================================
-- QUERY 9 — Monthly revenue trend: discount vs organic
-- Are discount campaigns growing net revenue or just GMV?
-- ============================================================

SELECT
    strftime('%Y-%m', order_date)                   AS order_month,
    acquisition_type,
    COUNT(DISTINCT customer_id)                     AS active_customers,
    COUNT(*)                                        AS total_orders,
    ROUND(SUM(gross_order_value), 0)                AS gross_order_value_inr,
    ROUND(SUM(paid_amount), 0)                      AS net_paid_inr,
    ROUND(SUM(gross_order_value - paid_amount), 0)  AS total_discount_given_inr,
    ROUND(SUM(net_revenue), 0)                      AS platform_net_revenue_inr,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct
FROM orders_analysis
GROUP BY order_month, acquisition_type
ORDER BY order_month, acquisition_type;


-- ============================================================
-- QUERY 10 — Final executive summary (for Power BI card visuals)
-- ============================================================

SELECT
    'Overall'                                       AS segment,
    COUNT(DISTINCT customer_id)                     AS total_customers,
    COUNT(*)                                        AS total_orders,
    ROUND(SUM(gross_order_value), 0)                AS total_gmv_inr,
    ROUND(SUM(gross_order_value - paid_amount), 0)  AS total_discount_cost_inr,
    ROUND(SUM(net_revenue), 0)                      AS total_net_revenue_inr,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct,
    ROUND(
        100.0 * SUM(gross_order_value - paid_amount) / SUM(gross_order_value), 1
    )                                               AS discount_as_pct_of_gmv

FROM orders_analysis

UNION ALL

SELECT
    acquisition_type                                AS segment,
    COUNT(DISTINCT customer_id),
    COUNT(*),
    ROUND(SUM(gross_order_value), 0),
    ROUND(SUM(gross_order_value - paid_amount), 0),
    ROUND(SUM(net_revenue), 0),
    ROUND(AVG(discount_pct), 1),
    ROUND(
        100.0 * SUM(gross_order_value - paid_amount) / SUM(gross_order_value), 1
    )
FROM orders_analysis
GROUP BY acquisition_type;
