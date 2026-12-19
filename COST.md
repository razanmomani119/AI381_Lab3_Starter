# AKS Monthly Cost Estimate

## 1. Overview

This document estimates the monthly cost of running the AI381 Churn Prediction API and its Kubernetes monitoring components on Azure Kubernetes Service (AKS).

- Region: Germany West Central
- Pricing model: Pay-as-you-go
- Cluster tier: AKS Free
- Estimated usage: 730 hours/month

## 2. Infrastructure Assumptions

- AKS Free cluster management tier.
- Two Linux worker nodes.
- VM size: Standard_D2as_v5.
- Each node has 2 vCPUs and 8 GiB RAM.
- Application replicas: 1 to 5 using HPA.
- Prometheus and Grafana monitoring.
- Log Analytics for logs.
- Persistent storage and networking required.

## 3. Monthly Cost Breakdown

| Resource | Estimated Monthly Cost (USD) |
|---|---:|
| AKS Free control plane | $0.00 |
| 2 x Standard_D2as_v5 nodes | $151.84 |
| Managed disks | Additional |
| Load Balancer and public IP | Additional |
| Log Analytics | Usage-based |
| Network egress | Usage-based |

## 4. Compute Calculation

Estimated hourly price per node: $0.104

Monthly hours: 730

One node: 0.104 x 730 = $75.92

Two nodes: 75.92 x 2 = $151.84

## 5. Cost Optimization

- Use AKS Free tier for development and testing.
- Stop or delete unused development clusters.
- Use autoscaling to match workload demand.
- Monitor log ingestion and retention.
- Use small VM sizes for educational workloads.
- Configure budget alerts.

## 6. Budget Considerations

The Terraform variables (`infra/variables.tf`) define a default `budget_amount` of $10/month (`azurerm_consumption_budget_resource_group` is currently an optional commented-out block in `infra/main.tf`).

When configured, a budget is a notification threshold, not a spending cap or hard limit.

The illustrative two-node AKS compute estimate ($151.84/month) alone exceeds $10/month.

## 7. Important Notes

These figures are estimates, not a guaranteed Azure quotation.

Actual costs depend on region, VM availability, disk size, network traffic, monitoring ingestion, taxes, and discounts.

The existing Terraform main.tf provisions Azure Container Apps, not AKS. This document estimates an equivalent Kubernetes deployment on AKS.

## 8. References

- Azure AKS Pricing: https://azure.microsoft.com/en-us/pricing/details/kubernetes-service/
- AKS Pricing Tiers: https://learn.microsoft.com/en-us/azure/aks/free-standard-pricing-tiers
- Azure Monitor Pricing: https://azure.microsoft.com/en-us/pricing/details/monitor/
- Azure VM Pricing: https://azure.microsoft.com/en-us/pricing/details/virtual-machines/linux/
