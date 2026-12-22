# Four-Week Night Demand Forecast

**Analyst:** Venkatesh Ravva

## Methodology

56 post-launch daily observations were used.
Three interpretable models were evaluated using a
chronological 28-day training and 28-day validation split.

The selected model was subsequently refitted using
all available historical observations.

## Model Selection

- Selected model: Seasonal Naive
- MAE: 20.86
- RMSE: 25.86
- WAPE: 4.09%

## Four-Week Forecast

- Forecast period: 23 November to 20 December 2026.
- Predicted orders: 14,152
- Illustrative demand range: 14,064
  to 14,361 orders.

## Financial Scenario

- Variable margin per order: INR 45.87
- Fixed store costs: INR 1,030,400.00
- Expected contribution: INR -381,274.99
- Break-even orders: 22,465
- Additional orders required: 8,313
- Required growth above forecast: 58.74%

## Business Recommendation

The forecast should be compared against the break-even
requirement before expanding night operations.

Where forecast demand is insufficient, management should
evaluate store footprint, delivery fee policies and
opportunities to improve variable contribution.

## Limitations

Only eight weeks of operating history and one full
four-week validation period are available.

The selected model's validation performance may be
optimistic because the same period was used for selection.

The uncertainty ranges use four resampled weekly
error blocks and are illustrative rather than independently
calibrated prediction intervals.

Financial projections assume unchanged costs, operating
footprint and variable contribution per order.

The forecast period follows the dataset end date and
does not represent a forecast from the current calendar date.
