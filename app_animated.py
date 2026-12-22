"""Zippto Night Owl: custom animated Streamlit dashboard.
Python calculates every KPI and passes only aggregate results to the browser.
No Node installation or external CDN is required.
"""
from pathlib import Path
import json
import shutil
import tempfile

import pandas as pd
import streamlit as st
from streamlit.components.v1 import declare_component
from plotly.offline import get_plotlyjs
from src.ask_the_data import answer_question

st.set_page_config(page_title="Zippto Night Owl", page_icon="🌙", layout="wide")
ROOT = Path(__file__).resolve().parent
DATA = ROOT / "data/dashboard/dashboard_metrics.parquet"
RESULTS = ROOT / "reports/experiment_results.csv"
FRONTEND = ROOT / "dashboard_ui/index.html"

# Streamlit provides deployment, while the custom component supplies the full UI.
st.markdown("""<style>
.stApp {background:#F4EFF9;}
.block-container,[data-testid="stMainBlockContainer"] {
 max-width:100%!important;padding:0.65rem 0.8rem 0.5rem!important;
}
[data-testid="stHeader"] {background:transparent;height:1rem;}
[data-testid="stToolbar"] {top:0!important;}
</style>""", unsafe_allow_html=True)


@st.cache_data
def load_data():
    df = pd.read_parquet(DATA)
    df["week"] = pd.to_datetime(df["week_start"]).dt.strftime("%Y-%m-%d")
    return df


@st.cache_resource
def frontend_folder(frontend_html):
    # Build a self-contained browser bundle using the installed Plotly package.
    folder = Path(tempfile.mkdtemp(prefix="zippto_ui_"))
    (folder / "index.html").write_text(frontend_html, encoding="utf-8")
    (folder / "plotly.min.js").write_text(get_plotlyjs(), encoding="utf-8")
    return str(folder)


def division(a, b):
    return float(a / b) if b else 0.0


def kpis(df):
    orders = int(df["order_count"].sum())
    gross = float(df["gross_gmv"].sum())
    margin = float(df["contribution_margin"].sum())
    customers = df.groupby("customer_key")["order_count"].sum()
    return dict(orders=orders, gross=gross, net=float(df["net_gmv"].sum()),
                margin=margin, aov=division(gross, orders), margin_order=division(margin, orders),
                repeat=100*division(int((customers >= 2).sum()), len(customers)),
                ontime=100*division(int(df["on_time_orders"].sum()), orders),
                customers=len(customers))


def summary(df, dimensions):
    s = df.groupby(dimensions, as_index=False).agg(
        orders=("order_count", "sum"), gross=("gross_gmv", "sum"),
        net=("net_gmv","sum"), margin=("contribution_margin", "sum"),
        ontime_orders=("on_time_orders", "sum"))
    s["aov"] = s.gross / s.orders
    s["margin_order"] = s.margin / s.orders
    s["ontime"] = 100 * s.ontime_orders / s.orders
    return json.loads(s.to_json(orient="records"))


def choices(df):
    return dict(city=sorted(df.city.unique().tolist()),
                band=["Day", "Night"], group=sorted(df.experiment_group.unique().tolist()),
                week=sorted(df.week.unique().tolist()))


def default_filters(options):
    return dict(period="Post-launch", city=options["city"], band=options["band"],
                group=options["group"], week=options["week"])


def sanitize(value, options):
    """Whitelist browser selections; never evaluate browser-provided code."""
    result = default_filters(options)
    if not isinstance(value, dict):
        return result
    if value.get("period") in ("Post-launch","Pre-launch","All Periods"):
        result["period"] = value["period"]
    for name in ("city","band","group","week"):
        if isinstance(value.get(name), list):
            result[name] = [v for v in options[name] if v in value[name]]
    return result


def aggregate(df, filters):
    mask = (df.city.isin(filters["city"]) & df.time_band.isin(filters["band"])
            & df.experiment_group.isin(filters["group"]) & df.week.isin(filters["week"]))
    if filters["period"] != "All Periods":
        mask &= df.launch_period.eq(filters["period"])
    d = df.loc[mask]
    k = kpis(d)
    return dict(kpi=k,
        weekly=summary(d,["week","time_band"]),
        cities=summary(d,["city","time_band"]),
        city_totals=summary(d,["city"]),
        bands=summary(d,["time_band"]),
        hours=summary(d,["order_hour","time_band"]),
        stores=summary(d,["city","store_id"]),
        costs={name:division(float(d[col].sum()),k["orders"]) for name,col in
               [("revenue","net_revenue"),("rider","rider_cost"),("packaging","packaging_cost"),("store","store_cost")]})


@st.cache_data
def experiment_readout(df):
    # All assigned users, including those who never ordered (M4 validated counts).
    assigned={"control":20902,"free_delivery":21098}
    night=df[(df.launch_period=="Post-launch") & (df.time_band=="Night")]
    freq=night.groupby(["week","experiment_group"]).order_count.sum().unstack(fill_value=0)
    freq=freq.reindex(columns=list(assigned),fill_value=0)
    per_user=freq.div(pd.Series(assigned),axis="columns")
    lift=100*(per_user["free_delivery"]/per_user["control"].replace(0,float("nan"))-1)
    # Independent of dashboard filters: the full M4 randomized experiment.
    overall=per_user.sum()
    results=pd.read_csv(RESULTS,dtype={"p_value_reported":str}) if RESULTS.exists() else pd.DataFrame()
    return dict(assigned=42000, control=float(overall["control"]), treatment=float(overall["free_delivery"]),
                lift=float(100*(overall["free_delivery"]/overall["control"]-1)),
                weekly=json.loads(lift.rename("lift").reset_index().to_json(orient="records")),
                results=json.loads(results.to_json(orient="records")))


if not DATA.exists() or not FRONTEND.exists():
    st.error("Missing file: ensure dashboard_ui/index.html and data/dashboard/dashboard_metrics.parquet exist.")
    st.stop()

df = load_data()
opts = choices(df)
if "zippto_filters" not in st.session_state:
    st.session_state.zippto_filters = default_filters(opts)
f = st.session_state.zippto_filters

if "zippto_chat_history" not in st.session_state:
    st.session_state.zippto_chat_history = []
component = declare_component("zippto_night_owl_ui_v2", path=frontend_folder(FRONTEND.read_text(encoding="utf-8")))
value = component(options=opts, filters=f, metrics=aggregate(df,f),
                  experiment=experiment_readout(df),
                  chat_history=st.session_state.zippto_chat_history,
                  key="zippto_workspace",
                  default=None)

# Frontend controls return a filter selection. Python remains the source of truth.
if isinstance(value, dict) and value.get("action") == "chat":

    request_id = value.get("request_id")
    question = value.get("question")

    history = st.session_state.zippto_chat_history

    valid_request = (
        isinstance(request_id, str)
        and 0 < len(request_id) <= 100
        and isinstance(question, str)
        and 0 < len(question.strip()) <= 500
    )

    already_processed = any(
        item["request_id"] == request_id
        for item in history
    )

    if valid_request and not already_processed:

        question = question.strip()

        try:
            result = answer_question(question, df, ROOT)

        except Exception:
            result = {
                "answer": "Unable to calculate this answer. Please try a supported question.",
                "scope": "No result",
                "source": "Analytics assistant"
            }

        history.append({
            "request_id": request_id,
            "question": question,
            **result
        })

        st.session_state.zippto_chat_history = history[-12:]

        st.rerun()

elif value is not None:
    new_filters = sanitize(value, opts)
    if new_filters != f:
        st.session_state.zippto_filters = new_filters
        st.rerun()
