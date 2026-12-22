"""Data-grounded natural-language analytics assistant.

Uses validated analytical data and reports.
Does not execute arbitrary SQL or use an external LLM.
"""

import re
from pathlib import Path

import pandas as pd


CITIES = {
    "bengaluru": "Bengaluru",
    "bangalore": "Bengaluru",
    "blr": "Bengaluru",
    "mumbai": "Mumbai",
    "bombay": "Mumbai",
    "hyderabad": "Hyderabad",
    "hyd": "Hyderabad",
    "gurugram": "Gurugram",
    "gurgaon": "Gurugram",
}

ASSIGNED_USERS = {
    "control": 20902,
    "free_delivery": 21098,
}


def safe_divide(a, b):
    return float(a / b) if b else 0.0


def money(value):
    return f"INR {value:,.2f}"


def response(answer, scope, source):
    return {
        "answer": answer,
        "scope": scope,
        "source": source,
    }


def calculate_metrics(df):
    orders = int(df["order_count"].sum())
    gross = float(df["gross_gmv"].sum())
    net = float(df["net_gmv"].sum())
    margin = float(df["contribution_margin"].sum())

    customers = df.groupby(
        "customer_key"
    )["order_count"].sum()

    repeat_customers = int((customers >= 2).sum())

    return {
        "orders": orders,
        "gross": gross,
        "net": net,
        "margin": margin,
        "aov": safe_divide(gross, orders),
        "margin_order": safe_divide(margin, orders),
        "customers": len(customers),
        "repeat": 100 * safe_divide(
            repeat_customers,
            len(customers),
        ),
        "ontime": 100 * safe_divide(
            df["on_time_orders"].sum(),
            orders,
        ),
        "refund_rate": 100 * safe_divide(
            abs(df["refund_gmv"].sum()),
            gross,
        ),
    }


def forecast_answer(root):

    weekly = pd.read_csv(
        root / "reports/night_demand_weekly_forecast.csv"
    )

    financial = pd.read_csv(
        root / "reports/forecast_financial_scenario.csv"
    )

    values = financial.set_index("metric")["value"]

    total = int(weekly["predicted_orders"].sum())

    return response(
        f"The four-week forecast is {total:,} night orders, "
        f"compared with {int(values['Break-even orders']):,} "
        f"orders required to break even. "
        f"The projected contribution is "
        f"{money(values['Forecast contribution margin'])} "
        f"under unchanged financial assumptions.",
        "All cities; 23 November to 20 December 2026.",
        "Bonus 2: Seasonal Naive demand forecast.",
    )


def experiment_answer(df):

    night = df[
        (df["launch_period"] == "Post-launch")
        & (df["time_band"] == "Night")
    ]

    grouped = night.groupby(
        "experiment_group"
    )["order_count"].sum()

    control = safe_divide(
        grouped.get("control", 0),
        ASSIGNED_USERS["control"],
    )

    treatment = safe_divide(
        grouped.get("free_delivery", 0),
        ASSIGNED_USERS["free_delivery"],
    )

    lift = 100 * (safe_divide(treatment, control) - 1)

    variable = night.assign(
        variable_margin=(
            night["net_revenue"]
            - night["rider_cost"]
            - night["packaging_cost"]
        )
    ).groupby("experiment_group")["variable_margin"].sum()

    control_margin = safe_divide(
        variable.get("control", 0),
        ASSIGNED_USERS["control"],
    )

    treatment_margin = safe_divide(
        variable.get("free_delivery", 0),
        ASSIGNED_USERS["free_delivery"],
    )

    effect = treatment_margin - control_margin

    return response(
        f"Free delivery increased night orders per assigned "
        f"user by {lift:.2f}%. Control users placed "
        f"{control:.4f} orders per user versus "
        f"{treatment:.4f} for free-delivery users. "
        f"However, variable contribution per assigned user "
        f"changed by {money(effect)}. Higher frequency "
        f"did not compensate for the promotional cost.",
        "Full randomized population of 42,000 assigned users.",
        "M4: Randomized free-delivery experiment.",
    )


def habit_answer(root):

    habit = pd.read_csv(
        root / "reports/habit_customer_summary.csv"
    ).set_index("customer_segment")

    experiment = pd.read_csv(
        root / "reports/habit_experiment_results.csv"
    )

    combined = experiment.loc[
        experiment["metric"] == "combined_variable_margin"
    ].iloc[0]

    return response(
        f"Night users experienced "
        f"{habit.loc['Night User', 'order_growth_pct']:.2f}% "
        f"daytime order growth, compared with "
        f"{habit.loc['Non-night User', 'order_growth_pct']:.2f}% "
        f"among non-night users. "
        f"The randomized promotion changed combined day and "
        f"night variable margin by "
        f"{money(combined['absolute_effect'])} per assigned user. "
        f"The evidence does not establish that night usage "
        f"creates sufficient additional daytime value.",
        "All assigned customers; eight weeks before and after launch.",
        "Bonus 1: Customer habit and spillover analysis.",
    )


def answer_question(question, df, root):

    root = Path(root)

    if not isinstance(question, str):
        return response(
            "Please enter a question.",
            "No selection",
            "Input validation",
        )

    q = question.strip().lower()[:500]

    q = re.sub(r"\bzippto night owl\b", "", q)

    if not q:
        return response(
            "Please ask a question about orders, revenue or profitability.",
            "No selection",
            "Input validation",
        )

    # Identify geographical scope.

    matched_cities = sorted({
        city
        for alias, city in CITIES.items()
        if re.search(rf"\b{re.escape(alias)}\b", q)
    })

    # These advanced analyses have a fixed, validated scope.

    is_forecast = any(
        word in q for word in (
            "forecast", "predict", "next four weeks",
            "next 4 weeks",
        )
    )

    is_habit = any(
        phrase in q for phrase in (
            "habit", "spillover", "order more during",
            "daytime behaviour", "daytime behavior",
        )
    )

    is_experiment = any(
        phrase in q for phrase in (
            "experiment", "frequency lift",
            "free delivery", "free-delivery",
        )
    ) and not any(
        phrase in q for phrase in (
            "free delivery group",
            "free-delivery group",
        )
    )

    if is_forecast or is_habit or is_experiment:

        if matched_cities:
            return response(
                "This advanced analysis is available for "
                "the full four-city population only.",
                "All cities",
                "Supported analysis scope",
            )

        if is_forecast:
            return forecast_answer(root)

        if is_habit:
            return habit_answer(root)

        return experiment_answer(df)

    # Determine the requested observation period.

    period = "Post-launch"

    if any(
        phrase in q for phrase in (
            "all 16 weeks", "all time", "overall dataset",
            "all periods",
        )
    ):
        period = "All Periods"

    elif any(
        phrase in q for phrase in (
            "before launch", "pre-launch", "pre launch",
        )
    ):
        period = "Pre-launch"

    selected = df

    if period != "All Periods":
        selected = selected[
            selected["launch_period"] == period
        ]

    if matched_cities:
        selected = selected[
            selected["city"].isin(matched_cities)
        ]

    # Determine the hour band.

    band = "All hour bands"

    night_requested = bool(
        re.search(r"\b(night|midnight)\b", q)
    )

    day_requested = bool(
        re.search(r"\b(day|daytime)\b", q)
    )

    if night_requested and not day_requested:
        band = "Night"
        selected = selected[selected["time_band"] == "Night"]

    elif day_requested and not night_requested:
        band = "Day"
        selected = selected[selected["time_band"] == "Day"]

    # Determine experiment group, if explicitly requested.

    group = "Both experiment groups"

    if (
        "free delivery group" in q
        or "free-delivery group" in q
    ):
        group = "free_delivery"

    elif "control" in q and "free delivery" not in q:
        group = "control"

    if group != "Both experiment groups":
        selected = selected[
            selected["experiment_group"] == group
        ]

    cities = ", ".join(matched_cities) or "All cities"

    scope = (
        f"{period} | {cities} | {band} | {group}"
    )

    if selected.empty:
        return response(
            "No delivered orders match this selection.",
            scope,
            "Dashboard analytical data",
        )

    k = calculate_metrics(selected)

    # Break-even calculation using current economics.

    if any(
        phrase in q for phrase in (
            "break-even", "break even", "breakeven",
        )
    ):

        if (
            period != "Post-launch"
            or group != "Both experiment groups"
            or band == "Day"
        ):
            return response(
                "Break-even is supported for post-launch "
                "night operations with both experiment groups.",
                scope,
                "Break-even calculation requirements",
            )

        night = selected[
            selected["time_band"] == "Night"
        ]

        if night.empty:
            return response(
                "No night orders available.",
                scope,
                "Unit economics",
            )

        orders = night["order_count"].sum()

        variable = (
            night["net_revenue"].sum()
            - night["rider_cost"].sum()
            - night["packaging_cost"].sum()
        )

        unit_margin = safe_divide(variable, orders)

        fixed_cost = night["store_cost"].sum()

        if unit_margin <= 0:
            return response(
                "A volume-based break-even point cannot be "
                "calculated with non-positive variable margin.",
                scope,
                "M2: Unit economics",
            )

        import math

        target = math.ceil(fixed_cost / unit_margin)

        return response(
            f"At unchanged margins and operating costs, "
            f"the selected night service requires "
            f"{target:,} orders to break even, compared "
            f"with {int(orders):,} actual night orders.",
            f"Post-launch | {cities} | Night | Both groups",
            "M2: Unit economics and break-even calculation",
        )

    # Rank cities by contribution margin per order.

    if (
        not matched_cities
        and "city" in q
        and any(word in q for word in (
            "worst", "most negative", "lowest",
            "best", "highest", "profitable",
        ))
    ) and any(word in q for word in (
        "margin", "profit", "loss",
    )):

        ranking = selected.groupby("city").agg(
            margin=("contribution_margin", "sum"),
            orders=("order_count", "sum"),
        )

        ranking["margin_per_order"] = (
            ranking["margin"] / ranking["orders"]
        )

        lowest = any(word in q for word in (
            "worst", "most negative", "lowest", "loss",
        ))

        ranking = ranking.sort_values(
            "margin_per_order",
            ascending=lowest,
        )

        city = ranking.index[0]
        row = ranking.iloc[0]

        return response(
            f"{city} has a contribution margin of "
            f"{money(row['margin_per_order'])} per order "
            f"across {int(row['orders']):,} delivered orders.",
            scope,
            "City-level unit economics",
        )

    # Metric-specific questions.

    if "repeat" in q:
        answer = f"The customer repeat rate is {k['repeat']:.2f}%."

    elif any(word in q for word in (
        "on-time", "on time", "ontime",
    )):
        answer = f"The on-time delivery rate is {k['ontime']:.2f}%."

    elif "refund rate" in q:
        answer = f"The refunded GMV rate is {k['refund_rate']:.2f}%."

    elif "aov" in q or "average order value" in q:
        answer = f"Average order value is {money(k['aov'])}."

    elif "net gmv" in q:
        answer = f"Refund-adjusted GMV is {money(k['net'])}."

    elif "gmv" in q:
        answer = f"Gross GMV is {money(k['gross'])}."

    elif any(word in q for word in (
        "margin", "profit", "loss",
    )):
        answer = (
            f"Contribution margin is {money(k['margin_order'])} "
            f"per order. Total contribution is {money(k['margin'])}."
        )

    elif "customers" in q:
        answer = (
            f"There are {k['customers']:,} unique "
            f"ordering customers."
        )

    elif "orders" in q or "order count" in q:
        answer = f"There are {k['orders']:,} delivered orders."

    else:
        return response(
            "I support questions about delivered orders, GMV, "
            "AOV, repeat rate, on-time delivery, margins, "
            "refund rates, experiments, customer habits, "
            "break-even demand and forecasts. "
            "Please rephrase your question using one of these metrics.",
            "Supported questions only",
            "Intent-based analytics assistant",
        )

    return response(
        answer,
        scope,
        "Validated dashboard_metrics.parquet",
    )
