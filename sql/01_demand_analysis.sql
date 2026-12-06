WITH store_dept_demand AS (
    SELECT
        store,
        dept,
        type AS store_type,
        size AS store_size,
        COUNT(*) AS total_weeks,
        ROUND(AVG(clean_weekly_sales), 2) AS avg_weekly_sales,
        ROUND(STDDEV_SAMP(clean_weekly_sales), 2) AS std_weekly_sales,
        ROUND(
            STDDEV_SAMP(clean_weekly_sales) / NULLIF(AVG(clean_weekly_sales), 0),
            3
        ) AS demand_cv,
        SUM(is_zero_sale) AS zero_sale_weeks,
        SUM(is_sales_spike) AS spike_weeks
    FROM demand_inventory_prepared
    GROUP BY store, dept, type, size
),
holiday_seasonality AS (
    SELECT
        store,
        dept,
        ROUND(AVG(CASE WHEN isholiday IS TRUE THEN clean_weekly_sales END), 2) AS avg_holiday_sales,
        ROUND(AVG(CASE WHEN isholiday IS FALSE THEN clean_weekly_sales END), 2) AS avg_non_holiday_sales
    FROM demand_inventory_prepared
    GROUP BY store, dept
)
SELECT
    d.store,
    d.dept,
    d.store_type,
    d.store_size,
    d.avg_weekly_sales,
    d.std_weekly_sales,
    d.demand_cv,
    h.avg_holiday_sales,
    h.avg_non_holiday_sales,
    ROUND(
        ((h.avg_holiday_sales - h.avg_non_holiday_sales) / NULLIF(h.avg_non_holiday_sales, 0)) * 100,
        1
    ) AS holiday_lift_pct,
    d.zero_sale_weeks,
    d.spike_weeks
FROM store_dept_demand d
JOIN holiday_seasonality h
    ON d.store = h.store AND d.dept = h.dept
ORDER BY d.store, d.dept;