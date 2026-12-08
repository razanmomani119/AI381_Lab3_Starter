# Lab 4 starter module: your Lab 3 deployment, described as code.
# The resource group is done for you as a worked example. Fill in every TODO,
# then run: terraform fmt, terraform validate, terraform plan.
# Provider docs: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs

locals {
  # Every resource gets these tags (course rule: owner, course and lab on everything).
  tags = {
    owner  = var.owner
    course = "AI381"
    lab    = "lab4"
  }
}

# Worked example: one resource, named from variables, tagged.
resource "azurerm_resource_group" "lab" {
  name     = "rg-${var.prefix}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "logs" {
  name                = "law-${var.prefix}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_container_app_environment" "env" {
  name                       = "cae-${var.prefix}"
  location                   = azurerm_resource_group.lab.location
  resource_group_name        = azurerm_resource_group.lab.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.logs.id
  tags                       = local.tags
}

resource "azurerm_container_app" "api" {
  name                         = "ca-${var.prefix}"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.lab.name
  revision_mode                = "Single"

  template {
    min_replicas = var.min_replicas
    max_replicas = 2

    container {
      name   = "churn-api"
      image  = "${var.image}:${var.image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      liveness_probe {
        transport = "HTTP"
        port      = 8000

        path = "/health"
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8000

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  tags = local.tags
}

# OPTIONAL (bonus): a budget on the resource group with an alert email.
#   resource "azurerm_consumption_budget_resource_group" "budget" { ... }
