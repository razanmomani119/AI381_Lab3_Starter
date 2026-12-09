
import pandas as pd
from evidently import Report
from evidently.presets import DataDriftPreset

# Original reference data
reference = pd.read_csv("data/churn_v1.csv")

# Intentionally shifted data
current = pd.read_csv("data/churn_shifted.csv")

# Standardize column names
current = current.rename(columns={"monthly_fee": "monthly_charges"})

features = [
    "tenure_months",
    "monthly_charges",
    "contract",
    "internet_service",
    "support_calls",
]

reference = reference[features]
current = current[features]

report = Report([
    DataDriftPreset()
])

result = report.run(
    reference_data=reference,
    current_data=current
)

result.save_html("drift_report.html")

print("Shifted data drift report generated successfully!")
