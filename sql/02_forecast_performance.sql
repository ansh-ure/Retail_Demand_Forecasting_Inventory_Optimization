SELECT
    Store,
    Dept,
    MAX(best_model) AS winning_model,
    COUNT(*) AS val_weeks,
    ROUND(SUM(actual_sales), 2) AS total_actual_sales,
    ROUND(SUM(best_forecast_sales), 2) AS total_forecast_sales,
    ROUND(AVG(abs_error), 2) AS mae_dollars,
    ROUND(
        (SUM(abs_error) / NULLIF(SUM(actual_sales), 0)) * 100,
        2
    ) AS wape_pct
FROM validation_forecasts
GROUP BY Store, Dept
ORDER BY wape_pct DESC;