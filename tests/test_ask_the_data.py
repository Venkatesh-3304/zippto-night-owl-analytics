from pathlib import Path

import pandas as pd
import pytest

from src.ask_the_data import answer_question


ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture(scope="module")
def dashboard_data():

    return pd.read_parquet(
        ROOT / "data/dashboard/dashboard_metrics.parquet"
    )


@pytest.mark.parametrize(
    "question, expected",
    [
        (
            "How many night orders were delivered?",
            "29,343"
        ),
        (
            "How many delivered orders across all 16 weeks?",
            "316,981"
        ),
        (
            "What is the night repeat rate?",
            "85.72%"
        ),
        (
            "What is the night on-time delivery rate?",
            "80.31%"
        ),
        (
            "What is Bengaluru's night margin per order?",
            "-4.69"
        ),
        (
            "Which city has the worst night profitability?",
            "Hyderabad"
        ),
        (
            "What is the night break-even demand?",
            "44,929"
        ),
        (
            "Did free delivery improve profitability?",
            "14.85%"
        ),
        (
            "Do night users order more during the day?",
            "-7.75"
        ),
        (
            "Forecast night demand for the next four weeks",
            "14,152"
        ),
    ]
)
def test_supported_questions(
    dashboard_data,
    question,
    expected
):

    result = answer_question(
        question,
        dashboard_data,
        ROOT
    )

    assert expected in result["answer"]


def test_unsupported_question(dashboard_data):

    result = answer_question(
        "What is tomorrow's stock price?",
        dashboard_data,
        ROOT
    )

    assert result["scope"] == "Supported questions only"


def test_empty_question(dashboard_data):

    result = answer_question(
        "",
        dashboard_data,
        ROOT
    )

    assert "Please ask" in result["answer"]


def test_response_structure(dashboard_data):

    result = answer_question(
        "How many night orders were delivered?",
        dashboard_data,
        ROOT
    )

    assert set(result.keys()) == {
        "answer",
        "scope",
        "source"
    }


def test_city_alias(dashboard_data):

    result = answer_question(
        "What is Bangalore's night margin per order?",
        dashboard_data,
        ROOT
    )

    assert "Bengaluru" in result["scope"]
    assert "-4.69" in result["answer"]
