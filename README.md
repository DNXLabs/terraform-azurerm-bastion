# terraform-azure-bastion

Terraform module for creating and managing Azure Bastion Hosts with support for all SKU tiers (Developer, Basic, Standard, Premium), automatic public IP management, and optional diagnostic settings.

This module provides secure remote access to Azure VMs without exposing them to the public internet, with configurable feature flags based on the selected SKU.

## Features

- **Multiple SKU Support**: Developer, Basic, Standard, and Premium tiers
- **Public IP Management**: Automatic creation or bring your own public IP
- **Developer SKU**: VNet-level connectivity without public IP or dedicated subnet
- **Feature Flags**: Copy/paste, file copy, IP connect, Kerberos, shareable links, tunneling, session recording
- **Scale Units**: Configurable scale units for Standard/Premium SKUs
- **Availability Zones**: Optional zone configuration
- **Diagnostic Settings**: Optional Azure Monitor integration (Log Analytics, Storage, Event Hub)
- **Resource Group Flexibility**: Create new or use existing resource groups
- **Tagging Strategy**: Built-in default tagging with custom tag support
- **Built-in Validation**: Preconditions ensure correct configuration per SKU

## Usage

### Example 1 — Non-Prod (Developer SKU)

A cost-effective Developer Bastion with no public IP and no dedicated subnet, ideal for development environments.

```hcl
module "bastion" {
  source = "./modules/bastion"

  name = "mycompany-dev-aue-app"

  resource_group = {
    create   = false
    name     = "rg-mycompany-dev-aue-app-001"
    location = "australiaeast"
  }

  tags = {
    project     = "my-app"
    environment = "development"
  }

  bastion = {
    sku = "Developer"
  }

  network = {
    virtual_network_id = "/subscriptions/xxxx/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-dev"
  }
}
```

### Example 2 — Production (Standard SKU)

A production-grade Bastion with Standard SKU, file copy, IP connect, and tunneling enabled.

```hcl
module "bastion" {
  source = "./modules/bastion"

  name = "contoso-prod-aue-mgmt"

  resource_group = {
    create   = false
    name     = "rg-contoso-prod-aue-mgmt-001"
    location = "australiaeast"
  }

  tags = {
    project     = "management"
    environment = "production"
    compliance  = "soc2"
  }

  bastion = {
    sku = "Standard"

    copy_paste_enabled     = true
    file_copy_enabled      = true
    ip_connect_enabled     = true
    tunneling_enabled      = true
    shareable_link_enabled = true

    scale_units = 4
  }

  network = {
    subnet_id = "/subscriptions/xxxx/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-prod/subnets/AzureBastionSubnet"
  }

  public_ip = {
    create = true
  }

  diagnostics = {
    enabled                    = true
    log_analytics_workspace_id = "/subscriptions/xxxx/resourceGroups/rg-monitor/providers/Microsoft.OperationalInsights/workspaces/law-prod"
  }
}
```

### Using YAML Variables

Create a `vars/platform.yaml` file:

```yaml
azure:
  subscription_id: "afb35bd4-145f-4a15-889e-5da052d030ce"
  location: australiaeast

network_lookup:
  resource_group_name: "rg-managed-services-lab-aue-stg-001"
  vnet_name: "vnet-managed-services-lab-aue-stg-001"
  bastion_subnet_name: "AzureBastionSubnet"

platform:
  bastion:
    naming:
      org: managed-services
      env: lab
      region: aue
      workload: stg

    resource_group:
      create: false
      name: rg-managed-services-lab-aue-stg-001
      location: australiaeast

    bastion:
      sku: Standard
      copy_paste_enabled: true
      file_copy_enabled: true
      ip_connect_enabled: true
      tunneling_enabled: true
      scale_units: 2

    public_ip:
      create: true
```

Then use in your Terraform:

```hcl
locals {
  workspace = yamldecode(file("vars/${terraform.workspace}.yaml"))
}

data "azurerm_subnet" "bastion" {
  name                 = local.workspace.network_lookup.bastion_subnet_name
  virtual_network_name = local.workspace.network_lookup.vnet_name
  resource_group_name  = local.workspace.network_lookup.resource_group_name
}

module "bastion" {
  source = "./modules/bastion"

  name           = "${local.workspace.platform.bastion.naming.org}-${local.workspace.platform.bastion.naming.env}-${local.workspace.platform.bastion.naming.region}-${local.workspace.platform.bastion.naming.workload}"
  resource_group = local.workspace.platform.bastion.resource_group
  tags           = try(local.workspace.platform.bastion.tags, {})

  bastion = local.workspace.platform.bastion.bastion

  network = {
    subnet_id = data.azurerm_subnet.bastion.id
  }

  public_ip   = try(local.workspace.platform.bastion.public_ip, { create = true })
  diagnostics = try(local.workspace.platform.bastion.diagnostics, {})
}
```

## Naming Convention

Resources are named using the prefix pattern: `{name}`

Example:
- Bastion Host: `bas-{name}-001`
- Public IP: `pip-bas-{name}-001`

## Outputs

| Name | Description |
|------|-------------|
| `bastion` | Full Bastion Host resource object |
| `id` | Bastion Host resource ID |
| `name` | Bastion Host name |
| `resource_group_name` | Resource Group where Bastion is deployed |
| `public_ip_id` | Public IP ID (if created) |

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.6.0 |
| azurerm | >= 4.0.0 |

## Providers

| Name | Version |
|------|---------|
| azurerm | >= 4.0.0 |

## Inputs

| Name | Description | Type | Required |
|------|-------------|------|----------|
| `name` | Resource name prefix for all resources | string | yes |
| `resource_group` | Resource group configuration (create or use existing) | object | yes |
| `bastion` | Bastion Host configuration (SKU, feature flags) | object | yes |
| `network` | Networking inputs (subnet_id or virtual_network_id) | object | yes |
| `tags` | Extra tags merged with default tags | map(string) | no |
| `public_ip` | Public IP settings (create, existing ID, allocation) | object | no |
| `diagnostics` | Azure Monitor diagnostic settings | object | no |

### Detailed Input Specifications

#### bastion

```hcl
object({
  name        = optional(string)
  name_suffix = optional(string, "001")

  sku = optional(string, "Standard")  # Developer | Basic | Standard | Premium

  copy_paste_enabled        = optional(bool, true)
  file_copy_enabled         = optional(bool, false)
  ip_connect_enabled        = optional(bool, false)
  kerberos_enabled          = optional(bool, false)
  shareable_link_enabled    = optional(bool, false)
  tunneling_enabled         = optional(bool, false)
  session_recording_enabled = optional(bool, false)

  scale_units = optional(number)
  zones       = optional(list(string))
})
```

#### network

```hcl
object({
  subnet_id          = optional(string)  # Required for Basic/Standard/Premium
  virtual_network_id = optional(string)  # Required for Developer SKU
})
```

#### public_ip

```hcl
object({
  create              = optional(bool, true)
  id                  = optional(string)
  name                = optional(string)
  allocation_method   = optional(string, "Static")
  sku                 = optional(string, "Standard")
  zones               = optional(list(string))
  domain_name_label   = optional(string)
})
```

## Best Practices

1. **Use Standard SKU**: Standard provides the best balance of features for most environments
2. **Developer for Dev/Test**: Use Developer SKU in non-production to save costs (no public IP required)
3. **Subnet Sizing**: AzureBastionSubnet requires a `/26` or larger subnet
4. **Enable Tunneling**: Enable for SSH/RDP native client support in Standard/Premium
5. **Diagnostics**: Enable audit logging for compliance requirements
6. **Scale Units**: Increase scale units for environments with many concurrent sessions

## License

Apache 2.0 Licensed. See LICENSE for full details.

## Authors

Module managed by DNX Solutions.

## Contributing

Please read CONTRIBUTING.md for details on our code of conduct and the process for submitting pull requests.
