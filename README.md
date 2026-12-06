# Retail Demand Forecasting & Inventory Optimisation

An end-to-end retail supply chain and operations analytics system built with **Python (`pandas`, `numpy`, `matplotlib`)**, **PostgreSQL (`retail_ops_analytics`)**, and **Power BI Desktop**. The project transforms raw store-department weekly sales and promotional/macro data into a clean analytical layer, benchmarks explainable time-series forecasting baselines on a strict time-based split, calculates safety stock, reorder points (`ROP`), and holding/stockout economics, and delivers actionable replenishment recommendations across a 4-page Power BI report.

---

## Table of Contents
1. [Business Problem & Operational Context](#1-business-problem--operational-context)
2. [Solution Architecture & End-to-End Pipeline](#2-solution-architecture--end-to-end-pipeline)
3. [Step-by-Step Implementation & How Everything Was Built](#3-step-by-step-implementation--how-everything-was-built)
   - [Step 1: Project Setup & Raw Data Organization](#step-1-project-setup--raw-data-organization)
   - [Step 2: Data Cleaning, Feature Engineering & Ops Simulation](#step-2-data-cleaning-feature-engineering--ops-simulation)
   - [Step 3: Exploratory Analysis & 3-Model Forecasting Validation](#step-3-exploratory-analysis--3-model-forecasting-validation)
   - [Step 4: PostgreSQL Data Modeling & Analytical SQL Queries](#step-4-postgresql-data-modeling--analytical-sql-queries)
   - [Step 5: Power BI Semantic Layer, DAX & 4-Page Dashboard](#step-5-power-bi-semantic-layer-dax--4-page-dashboard)
4. [Key Findings From SQL & Dashboard Analysis](#4-key-findings-from-sql--dashboard-analysis)
5. [Business Solutions & Actionable Recommendations](#5-business-solutions--actionable-recommendations)
6. [Power BI Dashboard Walkthrough & Visuals](#6-power-bi-dashboard-walkthrough--visuals)
7. [Repository Structure & How to Reproduce](#7-repository-structure--how-to-reproduce)

---

## 1. Business Problem & Operational Context

In multi-store retail operations, merchandising and inventory teams face a continuous trade-off between **customer availability** and **working capital efficiency**:

* **Under-Ordering / Stockout Risk:** Waiting too long to reorder or ignoring sharp seasonal/holiday demand surges causes shelves to run dry during peak weeks—resulting in lost revenue, lower customer trust, and missed promotional upside.
* **Over-Ordering / Excess Holding Cost:** Ordering static or overly conservative buffers on lower-volume or high-variance departments ties up cash, crowds backroom/shelf capacity, and inflates recurring weekly holding costs.
* **Opaque Forecast Reliability:** Without measuring out-of-time forecast error (`WAPE` and `MAE`) per store and department, planners can treat unreliable forecasts and steady forecasts with the same confidence.

**Goal of This Project:** Build a transparent, reproducible analytics pipeline that answers:
1. Where does demand surge around holidays, and which store-department pairs have the highest demand volatility?
2. Which simple, interpretable forecasting model performs best on an out-of-time 12-week validation window, and where is forecast error highest?
3. Given lead times, demand variability, opening stock, and current reorder points, which store-department pairs face **stockout risk** vs. **overstock**, how many units should be ordered, and how much weekly holding cost is at stake?

---

## 2. Solution Architecture & End-to-End Pipeline

Rather than relying on black-box machine learning models that are hard to explain to store managers or stakeholders, the pipeline prioritizes **first-principles math, SQL transparency, and operational clarity**:

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ 1. Raw Data (data/raw/)                                                 │
│    train.csv (weekly sales) · stores.csv (type, size) · features.csv    │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 2. Python Prep & Simulation (01_prep_and_simulate.ipynb)                │
│    · Merge store & feature attributes; clean sales & flag anomalies     │
│    · Engineer lag (1, 2, 4w) & rolling (4w, 12w mean; 4w std) features  │
│    · Simulate store-dept unit economics, lead times, stock & legacy ROP │
│    · Export: data/processed/demand_inventory_prepared.csv               │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 3. EDA & Out-of-Time Forecasting (02_eda_and_forecasting.ipynb)         │
│    · Strict 12-week holdout per store-dept series                       │
│    · Benchmark Moving Average, Seasonal Naive & Exponential Smoothing   │
│    · Score via WAPE & MAE; select winning model per store-dept          │
│    · Export: data/outputs/validation_forecasts.csv                      │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 4. PostgreSQL Analytics Layer (retail_ops_analytics)                    │
│    · Load demand_inventory_prepared & validation_forecasts into pgAdmin │
│    · 01_demand_analysis.sql: demand CV, holiday lift %, spikes/zeros    │
│    · 02_forecast_performance.sql: model win rate, MAE, WAPE %           │
│    · 03_replenishment_and_finance.sql: safety stock, ROP, order qty,    │
│      days of supply, holding/excess cost & inventory_status flags       │
└────────────────────────────────────┬────────────────────────────────────┘
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ 5. Power BI Reporting Layer (powerbi/retail_demand_inventory_dashboard) │
│    · Key Measures table with custom DAX KPIs, ROP & action measures     │
│    · 4 pages: Executive Overview, Demand Forecasting, Inventory         │
│      Intelligence, and Store & Product Performance                      │
└─────────────────────────────────────────────────────────────────────────┘
