# Bonus 3 - Ask-the-Data Analytics Assistant

**Project:** Zippto Night Owl Analytics

**Analyst:** Venkatesh Ravva

## Objective

Enable users to explore validated business metrics using
natural-language questions through the interactive dashboard.

## Implementation

The assistant uses an intent-based question parser implemented
in Python and a custom HTML, CSS and JavaScript chat interface
integrated into Streamlit.

The system recognizes supported question patterns, identifies
requested metrics and geographical or operational filters,
and calculates responses from validated analytical data.

No external LLM service, API key or paid subscription is required.

## Data Sources

- Aggregated dashboard Parquet dataset.
- Validated randomized experiment results.
- Customer habit and daytime spillover reports.
- Four-week demand forecast and financial scenario exports.

## Supported Questions

- Delivered order counts.
- Gross and net GMV.
- Average order value.
- Contribution margin and profitability.
- Customer repeat rate.
- On-time delivery.
- Refund rates.
- City profitability rankings.
- Break-even demand.
- Free-delivery experiment performance.
- Customer habit and daytime spillover.
- Four-week demand forecasts.

## User Interface

The Ask the Data tab includes suggested questions,
conversation history, animated message bubbles,
a calculation indicator and answer source information.

The assistant uses the existing dashboard's visual theme.

## Data Safety and Reliability

- User questions are limited to 500 characters.
- Questions are not executed as arbitrary Python or SQL.
- Calculations use validated analytical data.
- Browser responses contain aggregate metrics.
- User-provided text is rendered using textContent.
- Conversation history is session-specific and bounded.
- Unsupported questions can receive guidance instead of
  fabricated analytical results.

## Validation

Assistant responses are compared against SQL outputs and
previously validated business questions.

Automated tests cover key metrics, city aliases,
response structure, empty input and unsupported questions.

Run the test suite using:

    python -m pytest tests/test_ask_the_data.py -v

## Limitations

- The assistant is rule-based, not LLM-powered.
- Natural-language understanding is limited to supported patterns.
- Arbitrary dates, weeks and complex multi-condition queries
  are not comprehensively supported.
- Users should verify the displayed answer scope because
  unsupported constraints may not be recognized.
- Advanced experiment and forecast analyses use their
  documented analytical scope.
- Chat questions do not automatically inherit sidebar filters.
- Conversation history is displayed but is not used for
  open-ended contextual reasoning.
- Forecast results are conditional estimates rather than
  guaranteed future demand.

## Business Value

The feature makes analytical findings accessible to
non-technical stakeholders without requiring SQL knowledge.
