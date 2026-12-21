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