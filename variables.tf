variable "container_registries" {
  description = <<-DESC
    Azure container registries keyed by name. Fast to get going: an entry with just a name gets a
    Standard registry with the admin account OFF, anonymous pull OFF, and public network access
    on, all overridable. Flexible when it matters: the full provider surface is here.

    SECURE DEFAULTS overriding a bare registry: admin_enabled false (the admin account is a
    shared-credential surface; use AcrPull/AcrPush role assignments or a token instead) and
    anonymous_pull_enabled false. sku defaults to Standard.

    GEOREPLICATION and ZONE REDUNDANCY are Premium-only; a check enforces that georeplications
    are only set on a Premium registry. Each georeplication's global_endpoint_routing_enabled
    (azurerm 5's name for the 4.x regional_endpoint_enabled) defaults to false, as the 4.x key did.
    IDENTITY: unset means SystemAssigned; { type = "None" } leaves the registry with no identity;
    UserAssigned and "SystemAssigned, UserAssigned" take identity_ids (a user-assigned identity is
    what customer-managed keys and pulling base images from another registry need).

    REMOVED IN 5.0.0: trust_policy_enabled (azurerm 5 dropped it; the service no longer supports
    content trust) and georeplications[*].regional_endpoint_enabled (renamed). Both are still
    declared, only so that a 4.x value fails the plan rather than being dropped without a word.
  DESC
  type = map(object({
    sku                           = optional(string, "Standard")
    admin_enabled                 = optional(bool, false)
    anonymous_pull_enabled        = optional(bool, false)
    public_network_access_enabled = optional(bool, true)
    data_endpoint_enabled         = optional(bool)
    export_policy_enabled         = optional(bool)
    quarantine_policy_enabled     = optional(bool)
    retention_policy_in_days      = optional(number)
    network_rule_bypass_option    = optional(string)
    zone_redundancy_enabled       = optional(bool)
    # Removed in 5.0.0. Kept only so that a 4.x value fails loudly: Terraform drops undeclared keys
    # without a word.
    trust_policy_enabled = optional(bool)

    # Identity. Unset means SystemAssigned; type "None" means no identity.
    identity = optional(object({
      type         = string
      identity_ids = optional(list(string))
    }))

    georeplications = optional(list(object({
      location                        = string
      global_endpoint_routing_enabled = optional(bool, false)
      zone_redundancy_enabled         = optional(bool)
      tags                            = optional(map(string))
      # Renamed in 5.0.0. Kept only so that a 4.x value fails loudly: Terraform drops undeclared
      # keys without a word, which would plan the replication's routing back to the default.
      regional_endpoint_enabled = optional(bool)
    })), [])

    tags = optional(map(string))
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.container_registries) : contains(["Basic", "Standard", "Premium"], r.sku)])
    error_message = "sku must be one of Basic, Standard, or Premium."
  }

  validation {
    condition     = alltrue([for r in values(var.container_registries) : length(r.georeplications) == 0 || r.sku == "Premium"])
    error_message = "georeplications require a Premium sku."
  }

  validation {
    condition     = alltrue([for r in values(var.container_registries) : !coalesce(r.zone_redundancy_enabled, false) || r.sku == "Premium"])
    error_message = "zone_redundancy_enabled requires a Premium sku."
  }

  validation {
    condition     = alltrue([for r in values(var.container_registries) : r.network_rule_bypass_option == null ? true : contains(["AzureServices", "None"], r.network_rule_bypass_option)])
    error_message = "network_rule_bypass_option must be AzureServices or None."
  }

  validation {
    condition     = alltrue([for r in values(var.container_registries) : r.trust_policy_enabled == null])
    error_message = "trust_policy_enabled was removed in 5.0.0 (azurerm 5): the service no longer supports content trust, and nothing replaces it in the provider. Remove the key."
  }

  validation {
    condition     = alltrue(flatten([for r in values(var.container_registries) : [for g in r.georeplications : g.regional_endpoint_enabled == null]]))
    error_message = "georeplications[*].regional_endpoint_enabled was renamed in 5.0.0 (azurerm 5): use global_endpoint_routing_enabled, which sets the same replication property."
  }

  validation {
    condition = alltrue([
      for r in values(var.container_registries) :
      r.identity == null || contains(["None", "SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], try(r.identity.type, ""))
    ])
    error_message = "identity.type must be None, SystemAssigned, UserAssigned or \"SystemAssigned, UserAssigned\" (leave identity unset for SystemAssigned)."
  }

  validation {
    condition = alltrue([
      for r in values(var.container_registries) : r.identity == null ? true : (
        strcontains(try(r.identity.type, ""), "UserAssigned") ? length(coalesce(try(r.identity.identity_ids, null), [])) > 0 : length(coalesce(try(r.identity.identity_ids, null), [])) == 0
      )
    ])
    error_message = "identity_ids is required for a UserAssigned identity type and not allowed for None or SystemAssigned."
  }
}

variable "location" {
  description = "Azure region for all registries in this module."
  type        = string
}

variable "resource_group_id" {
  description = "Id of the resource group the registries live in; the module parses the name from it."
  type        = string
}

variable "tags" {
  description = "Tags applied to all registries; per-registry tags override these."
  type        = map(string)
  default     = {}
}
