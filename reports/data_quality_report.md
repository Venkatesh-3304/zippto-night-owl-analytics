# Zippto Night Owl — Data Quality Report

## 1. Objective

Prepare a reliable analytical dataset for evaluating the profitability, customer adoption and operational performance of Zippto's midnight-to-4 AM delivery service.

## 2. Dataset Overview

- Raw transaction records: 340,249
- Customers: 42,000
- Stores: 28
- Riders: 240
- Cities: 4
- Experiment assignments: 42,000
- Observed date range: August 3 to November 23, 2026

## 3. Data Quality Issues and Resolutions

### Exact Duplicates

Identified and removed 1,133 excess exact duplicate records using SELECT DISTINCT.

### City Standardization

Identified 13 city labels representing four cities. Standardized 102,281 noncanonical city records to Bengaluru, Mumbai, Hyderabad and Gurugram.

### Timezone Normalization

Identified 102,044 UTC-marked timestamps from the legacy POS system and 237,072 unmarked app timestamps after exact deduplication.

Converted UTC timestamps to IST by adding five hours and thirty minutes. Matching cross-system transactions supported the interpretation of app timestamps as IST.

All timestamps were successfully parsed.

Timezone correction changed the night/day classification of 17,677 records at this cleaning stage.

### Logical Duplicates

Identified 2,569 excess logical duplicate records after standardizing city names and timestamps.

Removed duplicate business transactions while retaining the original source data in upstream tables for auditing.

No conflicting order IDs remained after normalization.

### Test Orders

Identified and excluded 900 test records after deduplication.

### Refund Transactions

Identified 10,005 negative-GMV refund transactions with order IDs ending in -R.

Successfully matched every refund to its original delivered order.

Preserved refunds as financial adjustment records rather than counting them as new customer orders.

### Missing Values

Identified 277,075 missing promotional codes and 18,666 missing delivery durations.

Missing delivery durations occurred exclusively in cancelled and refund transactions.

These structural missing values were preserved.

## 4. Data Cleaning Audit

| Stage | Before | Removed | After |
|---|---:|---:|---:|
| Raw ingestion | 340,249 | 0 | 340,249 |
| Exact duplicate removal | 340,249 | 1,133 | 339,116 |
| City standardization | 339,116 | 0 | 339,116 |
| Timezone normalization | 339,116 | 0 | 339,116 |
| Logical duplicate removal | 339,116 | 2,569 | 336,547 |
| Test order removal | 336,547 | 900 | 335,647 |

## 5. Final Validation

- Unique transaction IDs: 335,647
- Remaining test records: 0
- Missing timestamps: 0
- Unmatched customers: 0
- Unmatched stores: 0
- Unmatched riders: 0
- City-store mismatches: 0
- Unmatched refunds: 0
- Invalid numeric conversions: 0
- Duplicate dimension keys: 0

## 6. Final Dataset

The final cleaned dataset contains 335,647 transaction records, consisting of:

- 316,981 delivered orders
- 8,661 cancelled orders
- 10,005 refund transactions

The cleaning pipeline removed 4,602 excess duplicate and test records while retaining approximately 98.65% of the original dataset.

## 7. Analytical Considerations

Refunds will be attributed to their original orders for order-level profitability analysis. Refund transaction timestamps will remain available for financial reconciliation.

The night delivery window is defined as 00:00 to 04:00 IST, excluding 04:00.

The official launch date must be confirmed before conducting pre-launch and post-launch comparisons.

## 8. Conclusion

The cleaned dataset passed the implemented uniqueness, completeness, numeric conversion, refund reconciliation and referential integrity checks. It is suitable for subsequent unit economics and business performance analysis, subject to validation of the launch period and cost model.