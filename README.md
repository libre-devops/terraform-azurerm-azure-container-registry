<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Azure Container Registry

Terraform module for Azure Container Registry, in the Libre DevOps style: fast to get going,
secure by default, flexible when it matters.

[![CI](https://github.com/libre-devops/terraform-azurerm-azure-container-registry/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-azure-container-registry/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-azure-container-registry?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-azure-container-registry/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-azure-container-registry)](./LICENSE)

---

## Overview

```hcl
module "container_registry" {
  source  = "libre-devops/azure-container-registry/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids["rg-ldo-uks-dev-001"]
  location          = "uksouth"
  tags              = module.tags.tags

  container_registries = {
    "acrldouksdev001" = {}
  }
}
```

That single entry gets a Standard registry with secure defaults a bare registry does not give
you: the admin account is OFF (it is a shared-credential surface; use AcrPull/AcrPush role
assignments or a scoped token instead) and anonymous pull is OFF. Every default has an explicit
override.

- **Registries as a map.** Provision many registries in one call, each toggled and tuned on its
  own via `for_each`.
- **Premium features, guarded.** Georeplication and zone redundancy are Premium-only, and a
  validation rejects setting them on a Basic or Standard registry rather than letting the apply
  fail. `georeplications` is a list of regions, each with its own global endpoint routing and
  zone redundancy.
- **A system identity by default.** Every registry gets a system-assigned managed identity unless
  `identity` is set: `{ type = "None" }` for none, or `UserAssigned` and
  `"SystemAssigned, UserAssigned"` with `identity_ids` for customer-managed key encryption or
  pulling base images from another registry. `identity_principal_ids` maps each registry to its
  system-assigned principal id.
- **The full provider surface.** admin, anonymous pull, public network access, the export and
  quarantine policies, the retention policy, `network_rule_bypass_option`, and zone redundancy
  are all exposed. (The `network_rule_set` block was removed from the provider in azurerm 4.x;
  restrict access with `public_network_access_enabled` plus a private endpoint.)

## Upgrading from 5.0.x to 5.1.0

**System-assigned identity.** Every registry now gets a system-assigned managed identity unless
`identity` is set. An existing registry that had no identity gets an in-place update that adds one
on the next apply; the registry is not replaced. To keep a registry without one, set
`identity = { type = "None" }` on it:

```hcl
container_registries = {
  "acrldouksprd001" = {
    identity = { type = "None" }
  }
}
```

A registry that already sets `identity` plans as it did on 5.0.x. 5.1.0 also checks at plan time
what the provider or Azure refused at apply: `identity.type` must be `None`, `SystemAssigned`,
`UserAssigned` or `"SystemAssigned, UserAssigned"`, and `identity_ids` is required for a
`UserAssigned` type and not allowed for the others.

## Upgrading from 4.x

This release needs azurerm `>= 5.0.0, < 6.0.0`. azurerm 5 registers no resource providers by
default, so the calling stack's provider block should list what it needs, for example
`resource_providers_to_register = ["Microsoft.ContainerRegistry"]`.

| 4.x | 5.x |
|-----|-----|
| `georeplications[*].regional_endpoint_enabled` | `georeplications[*].global_endpoint_routing_enabled`, azurerm 5's name for the same replication setting. It still defaults to `false`, as the old key did. |
| `trust_policy_enabled` | Removed: azurerm 5 dropped it because the service no longer supports content trust. |

Terraform would normally drop an object key the type does not declare without an error, so a
registry still setting either old key would quietly lose it. The module therefore still declares
both, only to fail the plan with a message when one is set.

azurerm 5 also stopped treating the registry's `encryption` block as computed. The module has never
set it, so the registries it manages have no customer-managed key and plan the same.

## Examples

- [`examples/minimal`](./examples/minimal) - one Standard registry with the secure defaults,
  applied and verified in CI.
- [`examples/complete`](./examples/complete) - a Premium registry with a system-assigned
  identity, zone redundancy, a georeplication, a retention policy, and the export and quarantine
  policies set.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `admin_account_off` | `azurerm_container_registry` | Set `admin_enabled` to false, so that nobody shares one user name and password that can push and pull everything. Use Azure roles or a scoped token instead. |
| `anonymous_pull_off` | `azurerm_container_registry` | Set `anonymous_pull_enabled` to false, or leave it out, so that nobody can pull images without signing in. Ignore this for a registry that is meant to be public. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | 5.16.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_container_registry.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/container_registry) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_container_registries"></a> [container\_registries](#input\_container\_registries) | Azure container registries keyed by name. Fast to get going: an entry with just a name gets a<br/>Standard registry with the admin account OFF, anonymous pull OFF, and public network access<br/>on, all overridable. Flexible when it matters: the full provider surface is here.<br/><br/>SECURE DEFAULTS overriding a bare registry: admin\_enabled false (the admin account is a<br/>shared-credential surface; use AcrPull/AcrPush role assignments or a token instead) and<br/>anonymous\_pull\_enabled false. sku defaults to Standard.<br/><br/>GEOREPLICATION and ZONE REDUNDANCY are Premium-only; a check enforces that georeplications<br/>are only set on a Premium registry. Each georeplication's global\_endpoint\_routing\_enabled<br/>(azurerm 5's name for the 4.x regional\_endpoint\_enabled) defaults to false, as the 4.x key did.<br/>IDENTITY: unset means SystemAssigned; { type = "None" } leaves the registry with no identity;<br/>UserAssigned and "SystemAssigned, UserAssigned" take identity\_ids (a user-assigned identity is<br/>what customer-managed keys and pulling base images from another registry need).<br/><br/>REMOVED IN 5.0.0: trust\_policy\_enabled (azurerm 5 dropped it; the service no longer supports<br/>content trust) and georeplications[*].regional\_endpoint\_enabled (renamed). Both are still<br/>declared, only so that a 4.x value fails the plan rather than being dropped without a word. | <pre>map(object({<br/>    sku                           = optional(string, "Standard")<br/>    admin_enabled                 = optional(bool, false)<br/>    anonymous_pull_enabled        = optional(bool, false)<br/>    public_network_access_enabled = optional(bool, true)<br/>    data_endpoint_enabled         = optional(bool)<br/>    export_policy_enabled         = optional(bool)<br/>    quarantine_policy_enabled     = optional(bool)<br/>    retention_policy_in_days      = optional(number)<br/>    network_rule_bypass_option    = optional(string)<br/>    zone_redundancy_enabled       = optional(bool)<br/>    # Removed in 5.0.0. Kept only so that a 4.x value fails loudly: Terraform drops undeclared keys<br/>    # without a word.<br/>    trust_policy_enabled = optional(bool)<br/><br/>    # Identity. Unset means SystemAssigned; type "None" means no identity.<br/>    identity = optional(object({<br/>      type         = string<br/>      identity_ids = optional(list(string))<br/>    }))<br/><br/>    georeplications = optional(list(object({<br/>      location                        = string<br/>      global_endpoint_routing_enabled = optional(bool, false)<br/>      zone_redundancy_enabled         = optional(bool)<br/>      tags                            = optional(map(string))<br/>      # Renamed in 5.0.0. Kept only so that a 4.x value fails loudly: Terraform drops undeclared<br/>      # keys without a word, which would plan the replication's routing back to the default.<br/>      regional_endpoint_enabled = optional(bool)<br/>    })), [])<br/><br/>    tags = optional(map(string))<br/>  }))</pre> | `{}` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region for all registries in this module. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | Id of the resource group the registries live in; the module parses the name from it. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to all registries; per-registry tags override these. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_container_registries"></a> [container\_registries](#output\_container\_registries) | Map of registry name to the full container registry object. |
| <a name="output_container_registry_ids"></a> [container\_registry\_ids](#output\_container\_registry\_ids) | Map of registry name to id. |
| <a name="output_container_registry_ids_zipmap"></a> [container\_registry\_ids\_zipmap](#output\_container\_registry\_ids\_zipmap) | Map of registry name to { name, id } for easy composition. |
| <a name="output_identity_principal_ids"></a> [identity\_principal\_ids](#output\_identity\_principal\_ids) | Map of registry name to { system\_assigned } principal id (null where absent). |
| <a name="output_login_servers"></a> [login\_servers](#output\_login\_servers) | Map of registry name to its login server (the pull/push host). |
<!-- END_TF_DOCS -->
