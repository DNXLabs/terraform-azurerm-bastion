resource "azurerm_resource_group" "this" {
  count    = var.resource_group.create ? 1 : 0
  name     = var.resource_group.name
  location = var.resource_group.location
  tags     = local.tags
}

resource "azurerm_public_ip" "this" {
  count               = local.public_ip_should_create ? 1 : 0
  name                = local.pip_name
  resource_group_name = local.rg_name
  location            = local.rg_loc

  allocation_method = try(var.public_ip.allocation_method, "Static")
  sku               = try(var.public_ip.sku, "Standard")
  zones             = try(var.public_ip.zones, null)

  domain_name_label = try(var.public_ip.domain_name_label, null)

  tags = local.tags
}

resource "azurerm_bastion_host" "this" {
  name                = local.bastion_name
  location            = local.rg_loc
  resource_group_name = local.rg_name

  sku   = local.sku
  tags  = local.tags
  zones = try(var.bastion.zones, null)

  copy_paste_enabled        = try(var.bastion.copy_paste_enabled, true)
  file_copy_enabled         = try(var.bastion.file_copy_enabled, false)
  ip_connect_enabled        = try(var.bastion.ip_connect_enabled, false)
  kerberos_enabled          = try(var.bastion.kerberos_enabled, false)
  shareable_link_enabled    = try(var.bastion.shareable_link_enabled, false)
  tunneling_enabled         = try(var.bastion.tunneling_enabled, false)
  session_recording_enabled = try(var.bastion.session_recording_enabled, false)

  scale_units = try(var.bastion.scale_units, null)

  dynamic "ip_configuration" {
    for_each = local.is_developer_sku ? [] : [1]
    content {
      name                 = local.ipconf_name
      subnet_id            = try(var.network.subnet_id, null)
      public_ip_address_id = local.public_ip_id
    }
  }

  virtual_network_id = local.is_developer_sku ? try(var.network.virtual_network_id, null) : null

  lifecycle {
    ignore_changes = [zones] # Azure auto-populates zones = [] on bastions without explicit zones set

    precondition {
      condition     = local.is_developer_sku ? (try(var.network.virtual_network_id, null) != null) : (try(var.network.subnet_id, null) != null && local.public_ip_id != null)
      error_message = "Bastion requirements: For SKU=Developer set network.virtual_network_id. For non-Developer set network.subnet_id (AzureBastionSubnet) and provide a Public IP (create=true or public_ip.id)."
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = local.diag_enabled ? 1 : 0

  name                           = "diag-${local.bastion_name}"
  target_resource_id             = azurerm_bastion_host.this.id
  log_analytics_workspace_id     = try(var.diagnostics.log_analytics_workspace_id, null)
  storage_account_id             = try(var.diagnostics.storage_account_id, null)
  eventhub_authorization_rule_id = try(var.diagnostics.eventhub_authorization_rule_id, null)

  enabled_log { category = "BastionAuditLogs" }

  enabled_metric {
    category = "AllMetrics"
  }
}