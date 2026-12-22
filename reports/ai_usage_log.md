# AI Usage and Judgment Log

## AI Assistance

ChatGPT was used to assist with SQL query development, data quality investigation, DuckDB syntax, validation strategies and analytical reasoning.

All SQL queries were executed locally, and their outputs were reviewed against the actual dataset.

## Case 1: Incorrect Initial Hypothesis About Repeated Order IDs

### Initial AI Hypothesis

The AI suggested that repeated order IDs might represent legitimate refund transactions.

### Verification

Repeated order IDs were investigated using SQL queries comparing transaction status, financial values, timestamps, source systems and city names.

### Actual Finding

After removing 1,133 exact duplicates, 2,569 excess repeated order IDs remained.

Further investigation showed that these were logical duplicates involving inconsistent city names, source systems and timestamp representations.

Refund transactions instead used separate order IDs ending in -R.

### Correction

City names and timestamps were standardized before logical deduplication.

All 2,569 excess logical duplicate records were removed, while legitimate refund transactions were preserved.

### Business Impact

The correction prevented inflated transaction counts, GMV and profitability calculations.

## Case 2: Timezone Verification

The AI assisted in developing a timestamp normalization strategy.

Matching transactions from the app and legacy POS systems were compared to validate the five-hour-thirty-minute timezone difference.

The resulting SQL validation demonstrated that 17,677 records changed night/day classification following timezone correction.

## Human Judgment

AI-generated suggestions were treated as hypotheses requiring verification rather than accepted as facts.

Final cleaning decisions were based on actual SQL query results and documented business reasoning.


## AI Assistance Across Project Modules

| Module | AI Assistance | Human Verification |
|---|---|---|
| M1 - Data Quality | SQL development, duplicate investigation and timestamp normalization. | Validated raw and cleaned counts, investigated duplicate records and checked timestamp conversions. |
| M2 - Unit Economics | Financial formulas, SQL joins, fixed-cost allocation and break-even analysis. | Compared financial assumptions with the official cost sheet and reconciled operating costs and margins. |
| M3 - Business Questions | SQL query generation and answer table documentation. | Executed all 12 queries locally and cross-checked results against cleaned data and unit economics. |
| M4 - Experiment Analysis | Statistical method selection, Python implementation, confidence intervals and novelty effect testing. | Checked assignment uniqueness, group allocation, baseline balance and inclusion of customers with zero night orders. |
| M5 - Dashboard | AI-generated Python, HTML, CSS and JavaScript, including interactive filters, charts, animations and drill-down. | Executed the application locally, tested filters, deployed it to Streamlit Cloud and compared dashboard KPIs with SQL results. |
| M6 - CFO Memo | Drafting, business interpretation and recommendation structuring. | Reviewed recommendations against profitability, customer behaviour and experiment findings. |

## Case 3: Statistical Interpretation and Business Judgment

The free-delivery experiment produced a statistically significant 14.85% increase in night orders per assigned user.

However, variable contribution margin decreased by INR 12.73 per assigned user.

The analysis therefore distinguished statistical significance from business significance.

An increase in demand alone was not considered sufficient evidence to recommend continuing blanket free delivery.

## Case 4: Dashboard Validation

AI generated much of the dashboard implementation, including the Python application and custom frontend.

The dashboard was validated against previously executed SQL analyses.

| Metric | SQL Result | Live Dashboard |
|---|---:|---:|
| Post-launch night orders | 29,343 | 29,343 |
| Night AOV | INR 475.08 | INR 475.08 |
| Night margin per order | -INR 24.36 | -INR 24.36 |
| Night repeat rate | 85.72% | 85.72% |
| Night on-time delivery | 80.31% | 80.31% |
| Experiment frequency lift | 14.85% | 14.85% |

The live dashboard was also checked for public accessibility, interactive filtering and navigation.

## Human Contribution and Accountability

My contributions included:

- Understanding the business problem and official requirements.
- Setting up the project environment and database.
- Executing SQL queries and Python notebooks.
- Inspecting intermediate and final analytical outputs.
- Reviewing data cleaning decisions against actual records.
- Identifying errors during execution and validating corrections.
- Managing project files, documentation and GitHub commits.
- Providing dashboard design preferences and testing the deployed application.
- Reviewing business conclusions and recommendations.

AI assistance accelerated development, particularly Python programming, statistical analysis and frontend implementation.

AI-generated code and explanations were not treated as independent evidence. The supplied dataset, official cost assumptions and executed analytical queries were the basis of the reported findings.

## Responsible AI Usage and Limitations

- AI-generated hypotheses required validation against the dataset.
- Statistical significance was distinguished from commercial value.
- Observed relationships were not automatically interpreted as causal effects.
- Assumptions and limitations were documented alongside findings.
- Reported metrics were checked for consistency across SQL, notebooks and the dashboard.
- I retain responsibility for the submitted analysis and must be able to explain its methodology and limitations.

## Final Reflection

AI was used as a development and analytical assistant rather than a replacement for human judgment.

The most valuable lesson was that plausible AI-generated explanations can be incorrect. Investigating repeated order IDs demonstrated why evidence-based validation is essential before making cleaning decisions that affect downstream financial analysis.
