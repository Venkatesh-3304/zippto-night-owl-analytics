# zippto-night-owl-analytics
zippto-night-owl-analytics

# 🌙 Zippto Night Owl Analytics

### Night Delivery Profitability, Customer Behaviour & Experiment Intelligence

![SQL](https://img.shields.io/badge/SQL-DuckDB-FFF000)
![Python](https://img.shields.io/badge/Python-Analytics-3776AB)
![Streamlit](https://img.shields.io/badge/Streamlit-Live_Dashboard-FF4B4B)
![Plotly](https://img.shields.io/badge/Plotly-Visualization-7C3AED)
![Tests](https://img.shields.io/badge/Tests-14_Passed-success)

**India AI Open — Round 2 | Data Analyst (Gen AI)**

**Analyst:** Venkatesh Ravva

## Live Project

- [Interactive Analytics Dashboard](https://zippto-night-owl-insights.streamlit.app/)
- [Official Business Questions and Answers](reports/business_questions_report.md)
- [CFO Decision Memo](reports/cfo_memo.md)
- [AI Usage and Judgment](reports/ai_usage_log.md)

## Project Overview

Zippto, a 10-minute grocery delivery platform, introduced
midnight-to-4 AM delivery across four Indian cities.

The CFO believes night operations destroy profitability,
while the Growth team argues that night delivery encourages
customer habits and long-term demand.

This project evaluates both perspectives using data quality
investigation, SQL analytics, contribution margin modelling,
randomized experiment analysis, demand forecasting and an
interactive analytics dashboard.

## Executive Findings

| Metric | Result |
|---|---:|
| Raw transaction records | 340,249 |
| Cleaned delivered orders | 316,981 |
| Cities | 4 |
| Observation period | 16 weeks |
| Post-launch night orders | 29,343 |
| Night order share | 16.89% |
| Night AOV | INR 475.08 |
| Night repeat rate | 85.72% |
| Night on-time delivery | 80.31% |
| Day contribution margin/order | INR 94.88 |
| Night contribution margin/order | -INR 24.36 |
| Total night contribution loss | INR 714,893.05 |
| Free-delivery frequency lift | +14.85% |
| Four-week night demand forecast | 14,152 |

## Business Recommendation

Continue night delivery selectively rather than expanding
the current operating model.

- Discontinue blanket free night delivery.
- Prioritize Bengaluru and selectively evaluate Mumbai.
- Review operating costs and store coverage in Hyderabad
  and Gurugram.
- Test targeted, capped or minimum-basket promotions.
- Use contribution margin per assigned customer as a
  primary experimental success metric.

Night demand exists, but current order density is
insufficient to cover fixed night operating costs.

## Interactive Dashboard

The deployed application includes five analytical views:

| View | Functionality |
|---|---|
| Overview | Business KPIs and demand trends |
| Unit Economics | Profitability, cost waterfall and city comparisons |
| Store Performance | City-to-store drill-down and CSV export |
| Experiment | Treatment effects, statistical evidence and novelty trends |
| Ask the Data | Natural-language access to supported analytical metrics |

### Dashboard Features

- City, hour-band, week and experiment-group filters.
- Interactive Plotly visualizations.
- Animated KPI counters and page transitions.
- Light and dark themes.
- Store-level drill-down.
- Data-grounded analytics assistant.
- Public deployment without login or external API keys.

## Technology Stack

| Technology | Purpose |
|---|---|
| DuckDB | Analytical SQL and data transformation |
| Python | Statistical analysis and forecasting |
| Pandas and NumPy | Data manipulation and numerical calculations |
| SciPy | Statistical significance and confidence intervals |
| Jupyter Notebook | Reproducible and documented analysis |
| Apache Parquet | Compact analytical data storage |
| Streamlit | Dashboard hosting and Python integration |
| Plotly | Interactive visualizations |
| HTML, CSS and JavaScript | Custom dashboard interface |
| Pytest | Automated chatbot validation |
| Git and GitHub | Version control and documentation |

## Analytical Architecture

```mermaid
flowchart TD
    A[Raw CSV and JSON Dataset] --> B[DuckDB Data Cleaning]
    B --> C[Validated Orders]
    C --> D[Unit Economics]
    D --> E[Business Questions]
    D --> F[Experiment Analysis]
    D --> G[Customer Habit Analysis]
    D --> H[Demand Forecast]
    D --> I[Analytical Parquet Dataset]
    I --> J[Streamlit Backend]
    F --> J
    G --> J
    H --> J
    J --> K[Interactive Dashboard and Analytics Chat]
```

## Mandatory Requirements

### M1 — Data Quality

- Removed 1,133 exact duplicate rows.
- Removed 2,569 logical duplicate rows.
- Standardized inconsistent city spellings.
- Converted UTC timestamps to IST.
- Preserved legitimate negative refund transactions.
- Excluded test transactions.
- Documented before-and-after validation counts.

[Data Quality Report](reports/data_quality_report.md) |
[Notebook](notebooks/01_data_quality_documented.ipynb) |
[SQL](sql/01_data_cleaning.sql)

### M2 — Unit Economics

Calculated refund-adjusted revenue and contribution margin
after discounts, rider costs, packaging costs and allocated
night store costs.

Night operations generated positive variable contribution
but negative fully allocated contribution.

[Unit Economics Report](reports/unit_economics_report.md) |
[Notebook](notebooks/02_unit_economics_documented.ipynb) |
[SQL](sql/02_unit_economics.sql)

### M3 — Twelve Business Questions

Answered all twelve official business questions using
reproducible SQL queries and documented results.

[Answer Table](reports/answer_table.csv) |
[Business Questions Report](reports/business_questions_report.md) |
[SQL](sql/03_business_questions.sql)

### M4 — Randomized Experiment

Evaluated the free-delivery experiment across 42,000
assigned customers using intention-to-treat analysis.

- No significant sample ratio mismatch detected.
- Baseline balance assessed using standardized mean differences.
- Night order frequency increased by 14.85%.
- Night variable margin decreased by INR 12.73 per assigned user.
- Conversion improvement was not statistically significant.
- Weekly treatment effectiveness declined substantially.

[Experiment Report](reports/experiment_analysis_report.md) |
[Notebook](notebooks/04_experiment_analysis_final.ipynb) |
[SQL](sql/04_experiment_analysis.sql)

### M5 — Interactive Dashboard

Developed and deployed a custom animated Streamlit
dashboard with analytical filters and store drill-down.

[Live Dashboard](https://zippto-night-owl-insights.streamlit.app/)

### M6 — CFO Memo

Prepared an executive decision memo supported by financial,
customer behaviour and experiment evidence.

[CFO Memo](reports/cfo_memo.md)

### M7 — AI Judgment

Documented AI assistance, human validation, incorrect
AI hypotheses and evidence-based corrections.

[AI Usage and Judgment Log](reports/ai_usage_log.md)

## Bonus Analyses

### Bonus 1 — Customer Habit and Daytime Spillover

Compared night and non-night customers across equivalent
eight-week pre-launch and post-launch periods.

- Night-user daytime frequency changed by -0.43%.
- Non-night-user daytime frequency increased by 1.12%.
- The observational difference was not statistically significant.
- Randomized free delivery reduced combined day and night
  variable margin by INR 7.75 per assigned user.

The analysis does not establish a causal habit-building
effect from the introduction of night delivery.

[Customer Habit Report](reports/customer_habit_report.md) |
[Notebook](notebooks/05_customer_habit_analysis.ipynb)

### Bonus 2 — Four-Week Night Demand Forecast

Compared three forecasting models using chronological
training and validation data.

| Model | MAE | RMSE | WAPE |
|---|---:|---:|---:|
| Seasonal Naive | 20.86 | 25.86 | 4.09% |
| Weekday Average | 28.00 | 34.32 | 5.49% |
| Linear Trend + Seasonality | 39.00 | 45.12 | 7.65% |

The Seasonal Naive model was selected.

- Forecast period: 23 November to 20 December 2026.
- Predicted orders: 14,152.
- Illustrative demand range: 14,064 to 14,361.
- Break-even demand: 22,465 orders.
- Projected loss: INR 381,274.99.
- Additional demand required: 58.74%.

Financial estimates assume unchanged operating costs,
store footprint and variable margins.

[Forecast Report](reports/night_demand_forecast_report.md) |
[Notebook](notebooks/06_night_demand_forecast.ipynb)

### Bonus 3 — Ask the Data

Developed an intent-based natural-language analytics
assistant directly integrated into the dashboard.

The assistant calculates supported metrics from validated
data and exported analytical results, with answer scope
and source information.

It does not execute arbitrary SQL or require a paid
language-model API.

[Chat Documentation](reports/ask_the_data_documentation.md) |
[Python Implementation](src/ask_the_data.py)

## Repository Structure

```text
zippto-night-owl-analytics/
├── .devcontainer/
│   └── devcontainer.json
├── .streamlit/
│   └── config.toml
├── dashboard_ui/
│   └── index.html
├── data/
│   ├── raw/
│   │   ├── orders.csv
│   │   ├── customers.csv
│   │   ├── stores.csv
│   │   ├── riders.csv
│   │   ├── experiment_assignment.csv
│   │   ├── cost_rider_by_hour.csv
│   │   └── cost_sheet.json
│   ├── dashboard/
│   │   └── dashboard_metrics.parquet
│   └── processed/
│       └── data_quality_audit.csv
├── notebooks/
│   ├── 01_data_quality_documented.ipynb
│   ├── 02_unit_economics_documented.ipynb
│   ├── 03_business_questions_documented.ipynb
│   ├── 04_experiment_analysis_final.ipynb
│   ├── 05_customer_habit_analysis.ipynb
│   └── 06_night_demand_forecast.ipynb
├── reports/
│   ├── zippto_night_owl_final_report.pdf
│   ├── cfo_memo.md
│   ├── answer_table.csv
│   └── ... (supporting reports and results)
├── sql/
│   ├── 01_data_cleaning.sql
│   ├── 02_unit_economics.sql
│   ├── 03_business_questions.sql
│   ├── 04_experiment_analysis.sql
│   ├── 05_customer_habit_analysis.sql
│   └── 06_night_demand_forecast.sql
├── src/
│   ├── 01_load_data.py
│   ├── 05_prepare_dashboard_data.py
│   └── ask_the_data.py
├── tests/
│   └── test_ask_the_data.py
├── .gitignore
├── app_animated.py
├── requirements.txt
├── requirements-analysis.txt
└── README.md
```

## Run Locally

Clone the repository:

```bash
git clone https://github.com/Venkatesh-3304/zippto-night-owl-analytics.git
cd zippto-night-owl-analytics
```

Create a virtual environment:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Install dashboard requirements:

```bash
python -m pip install -r requirements.txt
```

Launch the dashboard:

```bash
python -m streamlit run app_animated.py
```

The dashboard uses the included analytical Parquet dataset,
so downloading the original raw dataset is not required
to run the application.

## Reproduce the Full Analysis

1. Use the official Zippto Night Owl v1.1 dataset included in `data/raw/`.
2. Verify that the CSV and JSON files are present. No separate download is required.
3. Install the analytical dependencies:

   ```bash
   python -m pip install -r requirements-analysis.txt
   ```

4. Load the raw tables:

   ```bash
   python src/01_load_data.py
   ```

5. Open Jupyter Notebook:

   ```bash
   python -m jupyter notebook
   ```

6. Execute the analytical notebooks in numerical order.
7. Close completed database connections between notebooks.
8. Regenerate the dashboard dataset:

   ```bash
   python src/05_prepare_dashboard_data.py
   ```

### Dataset

[Official Zippto Night Owl Dataset](https://d2ufls9ug2ki79.cloudfront.net/uploaded/1797833337810-zippto_night_owl_v1.1.zip)

The official raw dataset is included in `data/raw/` to support long-term reproducibility. Generated DuckDB database files remain excluded from version control and can be recreated using the provided scripts.

## Testing and Validation

The analytics chat has 14 automated tests covering
business metric accuracy, response structure, unsupported
questions, empty input and city aliases.

```bash
python -m pytest tests/test_ask_the_data.py -v
```

**Verified local test result: 14 passed.**

The live dashboard was also checked against validated
SQL business metrics.

## Limitations

- Night operations have only eight weeks of historical data.
- Observational customer segmentation cannot establish causality.
- The experiment measures free-delivery effects, not the
  causal effect of introducing night delivery itself.
- Statistical confidence intervals are nominal individual
  intervals without multiple-comparison adjustment.
- Forecast uncertainty scenarios are illustrative rather than
  independently calibrated prediction intervals.
- Shared store-cost allocation is an accounting assumption.
- The analytics assistant supports defined question patterns
  and is not a general-purpose LLM.

## AI Disclosure

ChatGPT was used for SQL development, Python implementation,
statistical methods, debugging, documentation and extensive
dashboard frontend development.

Queries and notebooks were executed and validated against
the provided dataset. AI-generated hypotheses were investigated
rather than automatically accepted.

The analyst retains responsibility for understanding the
methodology, results and limitations.

## Author

**Venkatesh Ravva**

Data Analytics | SQL | Python | Business Intelligence |
Generative AI-Assisted Development

[GitHub Profile](https://github.com/Venkatesh-3304)

[LinkedIn Profile](https://www.linkedin.com/in/venkatesh-ravva)



## Final Project Report

The comprehensive 13-page report covers all mandatory requirements, three bonus analyses, business recommendations, statistical findings, and the CFO decision memo.

[View Final Analytics Report (PDF)](reports/zippto_night_owl_final_report.pdf)

