# Retail Demand Forecasting & Inventory Optimisation

An end-to-end retail supply chain and operations analytics project built with **Python (`pandas`, `numpy`, `matplotlib`)**, **PostgreSQL (`retail_ops_analytics`)**, and **Power BI Desktop**. It cleans historical store-department weekly sales and promotional/macro data, benchmarks explainable time-series forecasting baselines on a strict time-based split, computes safety stock, reorder points (`ROP`), and holding/stockout costs, and presents actionable replenishment recommendations across a 4-page Power BI report.

---

## Table of Contents
1. [Business Problem & Operational Context](#1-business-problem--operational-context)
2. [Solution Architecture & End-to-End Pipeline](#2-solution-architecture--end-to-end-pipeline)
3. [Step-by-Step Implementation & How Everything Was Built](#3-step-by-step-implementation--how-everything-was-built)
4. [Key Findings From SQL & Dashboard Analysis](#4-key-findings-from-sql--dashboard-analysis)
5. [Business Solutions & Actionable Recommendations](#5-business-solutions--actionable-recommendations)
6. [Power BI Dashboard Visuals & Walkthrough](#6-power-bi-dashboard-visuals--walkthrough)
7. [Repository Structure & How to Reproduce](#7-repository-structure--how-to-reproduce)

---

## 1. Business Problem & Operational Context

In retail operations, merchandising and inventory planners balance two competing costs every week:

* **Stockout Risk:** Under-ordering ahead of holiday or seasonal surges leads to empty shelves, lost sales, and lower customer satisfaction.
* **Excess Holding Cost:** Over-ordering slow-moving or high-variance items ties up working capital and increases weekly storage/holding costs.
* **Unclear Forecast Reliability:** Without tracking out-of-time forecast error (`WAPE` and `MAE`) per store and department, teams can over-trust noisy forecasts or under-trust steady ones.

This project builds a transparent, auditable workflow to answer:
1. Where does demand spike during holidays, and which store-department combinations show the highest demand volatility (`CV`)?
2. Which simple forecasting baseline wins on a 12-week out-of-time validation split, and where is error highest?
3. Given lead times, demand variability, opening stock, and reorder points, which series are at **stockout risk** vs. **overstocked**, how many units should be ordered, and what is the weekly holding cost impact?

---

## 2. Solution Architecture & End-to-End Pipeline

Rather than using black-box machine learning models that are difficult to explain to operations stakeholders, the pipeline uses transparent math, SQL CTEs, custom DAX measures, and a 4-page Power BI report:

1. **Raw Data (`data/raw/`):** `train.csv` (weekly sales), `stores.csv` (store format and size), and `features.csv` (holidays, markdowns, temperature, fuel price, CPI, unemployment).
2. **Python Prep & Simulation (`01_prep_and_simulate.ipynb`):** Merges datasets, flags anomalies (`is_negative_sale`, `is_zero_sale`, `is_sales_spike`), creates `clean_weekly_sales`, engineers lag (`1`, `2`, `4` weeks) and rolling (`4w`, `12w` mean; `4w` std) features, simulates store-department operational parameters (`is_simulated_param`), and exports `data/processed/demand_inventory_prepared.csv`.
3. **EDA & Forecasting Validation (`02_eda_and_forecasting.ipynb`):** Holds out the final **12 weeks** per store-department series chronologically, benchmarks **Moving Average**, **Seasonal Naive**, and **Exponential Smoothing**, scores error with **WAPE** and **MAE**, and exports `data/outputs/validation_forecasts.csv`.
4. **PostgreSQL Analytics (`retail_ops_analytics`):** Loads both tables into `pgAdmin` and runs three analysis scripts (`01_demand_analysis.sql`, `02_forecast_performance.sql`, `03_replenishment_and_finance.sql`) covering demand volatility, holiday lift, model accuracy, safety stock, ROP, suggested order quantity, holding/excess costs, and inventory status flags.
5. **Power BI Dashboard (`powerbi/`):** Connects to PostgreSQL, defines custom DAX formulas inside a dedicated `Key Measures` table, and presents insights across four pages.

---

## 3. Step-by-Step Implementation & How Everything Was Built

### Step 1 & Step 2: Data Cleaning, Lag/Rolling Features & Ops Simulation
* Cleaned weekly sales while preserving anomaly flags (`is_negative_sale`, `is_zero_sale`, `is_sales_spike`) so unusual observations stay traceable.
* Built store-department time-series lags (`lag_1_sales`, `lag_2_sales`, `lag_4_sales`) and rolling metrics (`rolling_mean_4w`, `rolling_mean_12w`, `rolling_std_4w`).
* Simulated store-department unit economics, lead times (`1–3 weeks`), holding rates, opening stock levels, and legacy reorder points (`sim_current_rop_units`) to model realistic inventory replenishment trade-offs.

### Step 3: 12-Week Time-Based Validation & Baseline Forecasting
* Evaluated **Moving Average**, **Seasonal Naive**, and **Exponential Smoothing** strictly on a 12-week out-of-time holdout without random shuffling.
* Used **WAPE** ($\frac{\sum \vert{}\text{Actual} - \text{Forecast}\vert{}}{\sum \text{Actual}}$) alongside **MAE** to select the winning model per store-department pair and export `validation_forecasts.csv`.

### Step 4: PostgreSQL Ingestion Fixes & Analytical SQL Queries
* Converted `isholiday` from `INTEGER` to `BOOLEAN` (`USING isholiday::text::boolean`) during CSV import and updated boolean checks to `IS TRUE` and `IS FALSE`.
* Cast `ROUND(...)` inputs to `::numeric` in `03_replenishment_and_finance.sql` to avoid `round(double precision, integer)` type errors.
* Computed:
  * **Demand & Seasonality (`01_demand_analysis.sql`):** Average weekly sales, standard deviation, `demand_cv`, holiday vs. non-holiday sales, `holiday_lift_pct`, zero-sale weeks, and spike weeks.
  * **Forecast Performance (`02_forecast_performance.sql`):** Validation weeks, actual vs. forecast totals, `mae_dollars`, `wape_pct`, and `winning_model`.
  * **Replenishment & Finance (`03_replenishment_and_finance.sql`):** Safety stock ($1.65 \times \sigma_{\text{weekly units}} \times \sqrt{\text{Lead Time}}$), recommended ROP, `suggested_order_qty_units`, `est_days_of_supply`, `est_weekly_holding_cost`, `excess_stock_units`, `est_weekly_excess_holding_cost`, and `inventory_status` (`HIGH_STOCKOUT_RISK`, `OVERSTOCKED`, `HEALTHY`).

### Step 5: `Key Measures` Table in DAX & 4-Page Power BI Report
* Created a `Key Measures` table in Power BI referencing `'public demand_inventory_prepared'` and `'public validation_forecasts'` for `Total Clean Sales`, `Avg Weekly Sales`, `Holiday Lift %`, `Validation Actual Sales`, `Validation Forecast Sales`, `Validation MAE`, `Validation WAPE %`, `Total Opening Stock Units`, `Recommended ROP Units`, `Est Weekly Holding Cost`, `Suggested Order Qty`, and `Inventory Action`.
* Built four pages—`Executive Overview`, `Demand Forecasting`, `Inventory Intelligence`, and `Store & Product Performance`—with KPI cards, trend lines, bar comparisons, slicers, and operational tables.

---

## 4. Key Findings From SQL & Dashboard Analysis

* **Department 5 Surges on Holidays:** Department `5` shows strong holiday lift (`+61.8%` in Store `1` and `+57.0%` in Store `2`), whereas Department `2` remains steady (`-3.0%` and `-2.7%`) and Department `3` has high demand volatility (`demand_cv` of `0.662` and `0.730`) with lower holiday averages (`-13.3%` and `-18.6%`).
* **Larger Store Format Scales Volume & Holding Cost:** Store `2` (size `202,307`) generates higher weekly sales and higher weekly holding costs across departments than Store `1` (size `151,315`).
* **Seasonal Naive Leads Most Series:** On the 12-week validation window, **Seasonal Naive** won most store-department series (with **Moving Average** and **Exponential Smoothing** winning specific pairs), giving `9.36%` overall validation `WAPE`—ranging from low error on steady items (e.g., Store `1` Dept `2` at `2.88%` WAPE) to higher error on volatile Department `3` (`27.77%` in Store `1` and `23.64%` in Store `2`).
* **Stockout Risk vs. Overstock Imbalances:** Replenishment results flag `HIGH_STOCKOUT_RISK` series where opening stock falls below recommended ROP (such as Store `2` Dept `2` with `1,117` opening stock vs. `2,939` recommended ROP, or `1,822` suggested order units), while Store `1` Dept `1` shows `OVERSTOCKED` (`588` excess units and `$77.32/week` in estimated excess holding cost).

---

## 5. Business Solutions & Actionable Recommendations

1. **Adopt Forecast- & Volatility-Based Reorder Points:** Replace static/legacy reorder thresholds (`sim_current_rop_units`) with `Recommended ROP` driven by expected weekly units, lead time, and demand variability.
2. **Prioritize Immediate Reorders & Trim Overstock:** Issue replenishment orders for `HIGH_STOCKOUT_RISK` store-departments with low days of supply and large deficits (e.g., Store `2` Dept `2`), while curbing new orders on `OVERSTOCKED` series (e.g., Store `1` Dept `1`) to reduce excess holding cost.
3. **Differentiate Holiday & Volatility Playbooks:** Pre-build inventory ahead of holiday windows for high-lift categories (Dept `5`) factoring in lead times, and apply tighter weekly order reviews on volatile categories (Dept `3`) to prevent overstock buildup.

---

## 6. Power BI Dashboard Visuals & Walkthrough

All four dashboard screenshots are stored in the `powerbi/` folder:

### Page 1 — Executive Overview (`powerbi/Screenshot 2026-12-07 021139.png`)
Displays headline KPIs (`Total Clean Sales`, `Holiday Lift %`, `Validation WAPE %`, `Est Weekly Holding Cost`), sales by department and store, weekly sales trend, and a store-department stock/holding-cost summary table.
![Page 1: Executive Overview](powerbi/screenshots/01_executive_overview.png)

### Page 2 — Demand Forecasting (`powerbi/Screenshot 2026-12-07 021151.png`)
Tracks 12-week validation performance with `Validation Actual Sales`, `Validation Forecast Sales`, `Validation MAE`, and `Validation WAPE %`, alongside a store-department accuracy/model table and actual-vs.-forecast comparison chart.
![Page 2: Demand Forecasting](powerbi/screenshots/02_demand_forecasting.png)

### Page 3 — Inventory Intelligence (`powerbi/Screenshot 2026-12-07 021202.png`)
Compares opening stock against recommended reorder points across departments and lists lead time, opening stock, current ROP, recommended ROP, and weekly holding cost by store and department.
![Page 3: Inventory Intelligence](powerbi/screenshots/03_inventory_intelligence.png)

### Page 4 — Store & Product Performance (`powerbi/Screenshot 2026-12-07 021212.png`)
Provides interactive `store` and `dept` slicers over a unified store-department table combining average weekly sales, holiday lift %, opening stock, recommended ROP, and weekly holding cost.
![Page 4: Store & Product Performance](powerbi/screenshots/04_store_product_performance.png)

---

## 7. Repository Structure & How to Reproduce

```text
retail-demand-forecasting-inventory-optimisation/
├── data/
│   ├── raw/
│   │   ├── train.csv
│   │   ├── stores.csv
│   │   └── features.csv
│   ├── processed/
│   │   └── demand_inventory_prepared.csv
│   └── outputs/
│       └── validation_forecasts.csv
├── notebooks/
│   ├── 01_prep_and_simulate.ipynb
│   └── 02_eda_and_forecasting.ipynb
├── sql/
│   ├── 00_create_tables.sql
│   ├── 01_demand_analysis.sql
│   ├── 02_forecast_performance.sql
│   └── 03_replenishment_and_finance.sql
├── powerbi/
│   ├── Screenshot 2026-12-07 021139.png
│   ├── Screenshot 2026-12-07 021151.png
│   ├── Screenshot 2026-12-07 021202.png
│   ├── Screenshot 2026-12-07 021212.png
│   └── retail_demand_inventory_dashboard.pbix
└── README.md
