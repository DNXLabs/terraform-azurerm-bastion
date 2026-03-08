output "bastion" {
  description = "Bastion Host resource."
  value       = azurerm_bastion_host.this
}

output "id" {
  value = azurerm_bastion_host.this.id
}

output "name" {
  value = azurerm_bastion_host.this.name
}

output "resource_group_name" {
  value = azurerm_bastion_host.this.resource_group_name
}

output "public_ip_id" {
  value = local.public_ip_id
}