
import pandas as pd

# Load current dataset without changing the original
df = pd.read_csv("data/churn_v2.csv")

# Introduce deliberate distribution shifts
df["tenure_months"] = (df["tenure_months"] * 0.4).round().astype(int)
df["monthly_fee"] = df["monthly_fee"] * 1.8
df["support_calls"] = df["support_calls"] + 3

# Save as a separate dataset
df.to_csv("data/churn_shifted.csv", index=False)

print("Shifted dataset created successfully!")
print(df[["tenure_months", "monthly_fee", "support_calls"]].describe())
