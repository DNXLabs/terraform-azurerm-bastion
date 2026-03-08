variable "name" {
  description = "Resource name prefix used for all resources in this module."
  type        = string
}

variable "resource_group" {
  description = "Create or use an existing resource group."
  type = object({
    create   = bool
    name     = string
    location = optional(string)
  })
}

variable "tags" {
  description = "Extra tags merged with default tags."
  type        = map(string)
  default     = {}
}

variable "diagnostics" {
  description = "Optional Azure Monitor diagnostic settings."
  type = object({
    enabled                        = optional(bool, false)
    log_analytics_workspace_id     = optional(string)
    storage_account_id             = optional(string)
    eventhub_authorization_rule_id = optional(string)
  })
  default = {}
}

variable "network" {
  description = "Networking inputs for Bastion. For Basic/Standard/Premium, subnet_id is required. For Developer SKU, virtual_network_id is required."
  type = object({
    subnet_id          = optional(string)
    virtual_network_id = optional(string)
  })
}

variable "public_ip" {
  description = "Public IP settings (required for non-Developer Bastion)."
  type = object({
    create = optional(bool, true)
    id     = optional(string)

    name                = optional(string)
    allocation_method   = optional(string, "Static")
    sku                 = optional(string, "Standard")
    zones               = optional(list(string))
    domain_name_label   = optional(string)
  })
  default = {
    create = true
  }
}

variable "bastion" {
  description = "Bastion Host configuration."
  type = object({
    name        = optional(string)
    name_suffix = optional(string, "001")

    # Basic | Standard | Premium | Developer
    sku = optional(string, "Standard")

    # Feature flags (availability depends on SKU/region/provider)
    copy_paste_enabled        = optional(bool, true)
    file_copy_enabled         = optional(bool, false)
    ip_connect_enabled        = optional(bool, false)
    kerberos_enabled          = optional(bool, false)
    shareable_link_enabled    = optional(bool, false)
    tunneling_enabled         = optional(bool, false)
    session_recording_enabled = optional(bool, false)

    # Standard/Premium may use scale_units
    scale_units = optional(number)

    # Optional AZs
    zones = optional(list(string))
  })
}