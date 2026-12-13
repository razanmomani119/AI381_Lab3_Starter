from locust import HttpUser, between, task


class ChurnAPIUser(HttpUser):
    wait_time = between(0.1, 0.3)

    @task
    def predict_churn(self):
        self.client.post(
            "/predict",
            json={
                "tenure_months": 5,
                "monthly_charges": 89.9,
                "contract": "month-to-month",
                "internet_service": "fiber",
                "support_calls": 3
            }
        )
