# outputs.tf
output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.rg.name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.aks.name
}

output "aks_cluster_fqdn" {
  description = "FQDN of the AKS cluster"
  value       = azurerm_kubernetes_cluster.aks.fqdn
}

output "acr_login_server" {
  description = "Login server of the ACR"
  value       = azurerm_container_registry.acr.login_server
}

output "jenkins_public_ip" {
  description = "Public IP of the Jenkins VM"
  value       = azurerm_public_ip.jenkins_pip.ip_address
}

output "jenkins_ssh_command" {
  description = "SSH command to connect to Jenkins VM"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.jenkins_pip.ip_address}"
}

output "acr_admin_username" {
  description = "ACR admin username"
  value       = azurerm_container_registry.acr.admin_username
  sensitive   = false
}

output "acr_admin_password" {
  description = "ACR admin password"
  value       = azurerm_container_registry.acr.admin_password
  sensitive   = true
}