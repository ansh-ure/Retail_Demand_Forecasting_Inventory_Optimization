DROP TABLE IF EXISTS validation_forecasts;
DROP TABLE IF EXISTS demand_inventory_prepared;

CREATE TABLE demand_inventory_prepared (
    Store INT,
    Dept INT,
    Date DATE,
    Weekly_Sales NUMERIC(12, 2),
    IsHoliday BOOLEAN,
    Temperature NUMERIC(8, 2),
    Fuel_Price NUMERIC(8, 4),
    MarkDown1 NUMERIC(12, 2),
    MarkDown2 NUMERIC(12, 2),
    MarkDown3 NUMERIC(12, 2),
    MarkDown4 NUMERIC(12, 2),
    MarkDown5 NUMERIC(12, 2),
    CPI NUMERIC(12, 6),
    Unemployment NUMERIC(8, 3),
    Type VARCHAR(5),
    Size INT,
    total_markdown NUMERIC(12, 2),
    raw_weekly_sales NUMERIC(12, 2),
    is_negative_sale INT,
    is_zero_sale INT,
    clean_weekly_sales NUMERIC(12, 2),
    is_sales_spike INT,
    year INT,
    month INT,
    week_of_year INT,
    quarter INT,
    lag_1_sales NUMERIC(12, 2),
    lag_2_sales NUMERIC(12, 2),
    lag_4_sales NUMERIC(12, 2),
    rolling_mean_4w NUMERIC(12, 2),
    rolling_mean_12w NUMERIC(12, 2),
    rolling_std_4w NUMERIC(12, 2),
    avg_weekly_sales NUMERIC(12, 2),
    std_weekly_sales NUMERIC(12, 2),
    sim_avg_unit_price NUMERIC(10, 2),
    sim_unit_cost NUMERIC(10, 2),
    sim_lead_time_weeks INT,
    sim_annual_holding_rate NUMERIC(6, 3),
    sim_weekly_holding_cost_per_unit NUMERIC(10, 4),
    sim_stockout_cost_per_unit NUMERIC(10, 2),
    sim_avg_weekly_units NUMERIC(10, 1),
    sim_std_weekly_units NUMERIC(10, 1),
    sim_opening_stock_units INT,
    sim_current_rop_units INT,
    sim_current_order_qty_units INT,
    is_simulated_param INT,
    sim_weekly_demand_units NUMERIC(10, 2)
);

CREATE TABLE validation_forecasts (
    Store INT,
    Dept INT,
    Date DATE,
    IsHoliday INT,
    actual_sales NUMERIC(12, 2),
    fcst_moving_avg NUMERIC(12, 2),
    fcst_seasonal_naive NUMERIC(12, 2),
    fcst_exp_smoothing NUMERIC(12, 2),
    best_model VARCHAR(30),
    best_forecast_sales NUMERIC(12, 2),
    abs_error NUMERIC(12, 2)
);


ALTER TABLE public.demand_inventory_prepared
ALTER COLUMN isholiday TYPE BOOLEAN
USING isholiday::text::boolean;