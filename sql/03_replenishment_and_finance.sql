WITH latest_ops AS (
    SELECT DISTINCT
        store,
        dept,
        sim_avg_unit_price,
        sim_unit_cost,
        sim_lead_time_weeks,
        sim_weekly_holding_cost_per_unit,
        sim_stockout_cost_per_unit,
        sim_avg_weekly_units,
        sim_std_weekly_units,
        sim_opening_stock_units,
        sim_current_rop_units,
        sim_current_order_qty_units
    FROM demand_inventory_prepared
),
fcst_weekly_units AS (
    SELECT
        f.store,
        f.dept,
        AVG(f.best_forecast_sales / NULLIF(o.sim_avg_unit_price, 0)) AS fcst_weekly_units
    FROM validation_forecasts f
    JOIN latest_ops o
        ON f.store = o.store AND f.dept = o.dept
    GROUP BY f.store, f.dept
),
replenishment_calc AS (
    SELECT
        o.store,
        o.dept,
        o.sim_lead_time_weeks AS lead_time_weeks,
        o.sim_opening_stock_units AS opening_stock_units,
        ROUND(COALESCE(fw.fcst_weekly_units, o.sim_avg_weekly_units)::numeric, 1) AS expected_weekly_units,
        ROUND((1.65 * o.sim_std_weekly_units * SQRT(o.sim_lead_time_weeks))::numeric, 0) AS safety_stock_units,
        ROUND(
            (
                (COALESCE(fw.fcst_weekly_units, o.sim_avg_weekly_units) * o.sim_lead_time_weeks)
                + (1.65 * o.sim_std_weekly_units * SQRT(o.sim_lead_time_weeks))
            )::numeric,
            0
        ) AS recommended_rop_units,
        o.sim_current_rop_units AS current_rop_units,
        o.sim_weekly_holding_cost_per_unit AS weekly_hold_cost_unit,
        o.sim_stockout_cost_per_unit AS stockout_cost_unit
    FROM latest_ops o
    LEFT JOIN fcst_weekly_units fw
        ON o.store = fw.store AND o.dept = fw.dept
)
SELECT
    store,
    dept,
    lead_time_weeks,
    opening_stock_units,
    expected_weekly_units,
    safety_stock_units,
    current_rop_units,
    recommended_rop_units,
    GREATEST(0, (recommended_rop_units - opening_stock_units)::numeric) AS suggested_order_qty_units,
    ROUND(((opening_stock_units / NULLIF(expected_weekly_units, 0)) * 7)::numeric, 1) AS est_days_of_supply,
    ROUND((opening_stock_units * weekly_hold_cost_unit)::numeric, 2) AS est_weekly_holding_cost,
    GREATEST(
        0::numeric,
        ROUND((opening_stock_units - (recommended_rop_units + (2 * expected_weekly_units)))::numeric, 0)
    ) AS excess_stock_units,
    ROUND(
        (
            GREATEST(
                0::numeric,
                ROUND((opening_stock_units - (recommended_rop_units + (2 * expected_weekly_units)))::numeric, 0)
            ) * weekly_hold_cost_unit
        )::numeric,
        2
    ) AS est_weekly_excess_holding_cost,
    CASE
        WHEN opening_stock_units < recommended_rop_units THEN 'HIGH_STOCKOUT_RISK'
        WHEN opening_stock_units > (recommended_rop_units + (2 * expected_weekly_units)) THEN 'OVERSTOCKED'
        ELSE 'HEALTHY'
    END AS inventory_status
FROM replenishment_calc
ORDER BY inventory_status, est_weekly_excess_holding_cost DESC;