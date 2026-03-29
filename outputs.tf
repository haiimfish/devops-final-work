output "app_public_url" {
  description = "Copy URL นี้ไปเปิดใน Browser"
  value       = "http://${azurerm_linux_virtual_machine.nodejs_server.public_ip_address}:3000"
}

output "instance_public_ip" {
  description = "Public IP ของ Server"
  value       = azurerm_linux_virtual_machine.nodejs_server.public_ip_address
}

output "ssh_private_key" {
  description = "Private Key สำหรับ SSH (ห้ามแชร์)"
  value       = tls_private_key.example.private_key_pem
  sensitive   = true
}