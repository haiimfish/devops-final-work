provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# Network Setup
resource "azurerm_virtual_network" "vnet" {
  name                = "app-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "app-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "pip" {
  name                = "app-pip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Security Group (แทน aws_security_group)
resource "azurerm_network_security_group" "nsg" {
  name                = "app-nsg"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "SSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AppPort"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = var.app_port
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "nic" {
  name                = "app-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

resource "azurerm_network_interface_security_group_association" "example" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# SSH Key Generation
resource "tls_private_key" "example" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Virtual Machine (แทน aws_instance)
resource "azurerm_linux_virtual_machine" "nodejs_server" {
  name                = "NodeJS-App-Server"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = var.vm_size
  admin_username      = var.key_name
  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  admin_ssh_key {
    username   = var.key_name
    public_key = tls_private_key.example.public_key_openssh
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  # User Data ปรับการดึง Public IP สำหรับ Azure
  user_data = base64encode(<<-EOF
              #!/bin/bash
              exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1
              
              export DEBIAN_FRONTEND=noninteractive
              apt-get update -y
              apt-get install -y curl git

              # Install Node.js 20 & PM2
              curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
              apt-get install -y nodejs
              npm install -g pm2

              # Azure Metadata for Public IP
              PUBLIC_IP=$(curl -s -H Metadata:true --noproxy "*" "http://169.254.169.254/metadata/instance/network/interface/0/ipv4/ipAddress/0/publicIpAddress?api-version=2021-02-01&format=text")

              cd /home/${var.key_name}
              git clone https://github.com/kzVerif/ksrv-version1.git
              cd ksrv-version1

              cat <<EOT > .env
              SECRET_KEY_SLIP2GO=NtV+IUStnWRj7b9ngwDAIKUm_PZ8As0l_W5SpnikJFI=
              NEXTAUTH_SECRET=ksrv-betaVersion
              DATABASE_URL="mysql://2QFBcvJ2XJD681X.root:timchFOjFarN4Nyn@gateway01.ap-southeast-1.prod.aws.tidbcloud.com:4000/devOps?sslaccept=strict&connection_limit=5"
              NEXT_PUBLIC_TURNSTILE_SITE_KEY=0x4AAAAAACBFFBiBs1Aq5a2W
              NEXTAUTH_URL=http://$PUBLIC_IP:3000
              EOT

              chown -R ${var.key_name}:${var.key_name} /home/${var.key_name}/ksrv-version1
              sudo -u ${var.key_name} npm install
              sudo -u ${var.key_name} npx prisma generate
              sudo -u ${var.key_name} npm run build

              sudo -u ${var.key_name} pm2 start npm --name "next-app" -- start
              sudo -u ${var.key_name} pm2 save
              
              echo "Deployment Finished"
              EOF
  )
}