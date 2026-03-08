locals {
  prefix = var.name

  default_tags = {
    name      = var.name
    managedBy = "terraform"
  }

  tags = merge(local.default_tags, var.tags)

  rg_name = var.resource_group.create ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name
  rg_loc  = var.resource_group.create ? azurerm_resource_group.this[0].location : (try(var.resource_group.location, null) != null ? var.resource_group.location : data.azurerm_resource_group.existing[0].location)

  # Bastion name rules are lenient, but keep consistent with other modules
  base_bastion_name_raw = "bas-${local.prefix}-${try(var.bastion.name_suffix, "001")}"
  base_bastion_name     = substr(replace(lower(local.base_bastion_name_raw), "/[^0-9a-z-]/", "-"), 0, 63)
  bastion_name          = coalesce(try(var.bastion.name, null), local.base_bastion_name)

  sku              = try(var.bastion.sku, "Standard")
  is_developer_sku = lower(local.sku) == "developer"

  # Public IP is not used for Developer SKU
  public_ip_should_create = (!local.is_developer_sku) && try(var.public_ip.create, true)
  public_ip_id = local.is_developer_sku ? null : (
    local.public_ip_should_create ? azurerm_public_ip.this[0].id : try(var.public_ip.id, null)
  )

  pip_name_raw = coalesce(try(var.public_ip.name, null), "pip-${local.bastion_name}")
  pip_name     = substr(replace(lower(local.pip_name_raw), "/[^0-9a-z-]/", "-"), 0, 80)

  ipconf_name = "ipconf-${local.bastion_name}"

  diag_enabled = try(var.diagnostics.enabled, false) && (try(var.diagnostics.log_analytics_workspace_id, null) != null || try(var.diagnostics.storage_account_id, null) != null || try(var.diagnostics.eventhub_authorization_rule_id, null) != null)
}