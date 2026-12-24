policytest {
  targets = ["azure_container_registry.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_container_registry" "module_defaults" {
  attrs = {
    admin_enabled          = false
    anonymous_pull_enabled = false
  }
}

# The provider turns anonymous pull off when the argument is left out.
resource "azurerm_container_registry" "anonymous_pull_left_out" {
  attrs = {
    admin_enabled          = false
    anonymous_pull_enabled = null
  }
}

resource "azurerm_container_registry" "admin_account_on" {
  expect_failure = true
  attrs = {
    admin_enabled          = true
    anonymous_pull_enabled = false
  }
}

resource "azurerm_container_registry" "anonymous_pull_on" {
  expect_failure = true
  attrs = {
    admin_enabled          = false
    anonymous_pull_enabled = true
  }
}
