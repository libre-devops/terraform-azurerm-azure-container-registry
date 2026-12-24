# How people and services sign in to a container registry. In an HCP Terraform or Terraform Enterprise policy set
# these policies check every azurerm_container_registry in a plan, whichever module or resource block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_container_registry" "admin_account_off" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.admin_enabled == false
    error_message = "Set admin_enabled to false, so that nobody shares one user name and password that can push and pull everything. Use Azure roles or a scoped token instead."
  }
}

resource_policy "azurerm_container_registry" "anonymous_pull_off" {
  enforcement_level = "advisory"

  enforce {
    # Left out is fine: the provider then sends false.
    condition     = attrs.anonymous_pull_enabled == null || attrs.anonymous_pull_enabled == false
    error_message = "Set anonymous_pull_enabled to false, or leave it out, so that nobody can pull images without signing in. Ignore this for a registry that is meant to be public."
  }
}
