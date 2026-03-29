# 1. กำหนดภูมิภาค Azure
variable "location" {
  description = "Azure Region ที่ต้องการ Deploy"
  type        = string
  default     = "Southeast Asia"
}

variable "resource_group_name" {
  description = "ชื่อของ Resource Group"
  type        = string
  default     = "rg-nodejs-app-v2"
}

# 2. ชื่อกุญแจ SSH
variable "key_name" {
  description = "ชื่อ Admin Username สำหรับ SSH"
  type        = string
  default     = "azureuser"
}

# 3. ขนาดของ Server (VM Size)
variable "vm_size" {
  description = "ขนาดของ Azure VM"
  type        = string
  default     = "Standard_D2s_v3" # ใกล้เคียงกับ m7i-flex.large
}

# 4. พอร์ตที่แอปพลิเคชันจะรัน
variable "app_port" {
  description = "พอร์ตที่แอปพลิเคชันจะรัน"
  type        = string
  default     = "3000"
}