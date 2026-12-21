resource "azurerm_resource_group" "learningHubMoodleResourceGroup" {
    name        = var.ResourceGroupName
    location    = var.ResourceGroupLocation
}

resource "azurerm_virtual_network" "moodle_vnet" {
  name                = "${var.ClusterName}-vnet"
  location            = azurerm_resource_group.learningHubMoodleResourceGroup.location
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  address_space       = ["10.10.0.0/16"]
}

resource "azurerm_subnet" "aks_subnet" {
  name                 = "aks-subnet"
  resource_group_name  = azurerm_resource_group.learningHubMoodleResourceGroup.name
  virtual_network_name = azurerm_virtual_network.moodle_vnet.name
  address_prefixes     = ["10.10.1.0/24"]
  # Required so your AKS pods can connect to the NFS FileStorage account
  service_endpoints    = ["Microsoft.Storage"]
}

resource "azurerm_subnet" "mysql_subnet" {
  name                 = "mysql-subnet"
  resource_group_name  = azurerm_resource_group.learningHubMoodleResourceGroup.name
  virtual_network_name = azurerm_virtual_network.moodle_vnet.name
  address_prefixes     = ["10.10.2.0/24"]

  delegation {
    name = "fs"
    service_delegation {
      name = "Microsoft.DBforMySQL/flexibleServers"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action",
      ]
    }
  }
}

resource "azurerm_private_dns_zone" "mysql_dns" {
  name                = "privatelink.mysql.database.azure.com"
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "mysql_dns_link" {
  name                  = "mysql-dns-link"
  private_dns_zone_name = azurerm_private_dns_zone.mysql_dns.name
  virtual_network_id    = azurerm_virtual_network.moodle_vnet.id
  resource_group_name   = azurerm_resource_group.learningHubMoodleResourceGroup.name
  depends_on            = [azurerm_subnet.mysql_subnet]
}


resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.ClusterName
  location            = azurerm_resource_group.learningHubMoodleResourceGroup.location
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  dns_prefix          = var.ClusterName
  kubernetes_version  = var.KubernetesVersion
  oidc_issuer_enabled = true
  default_node_pool {
    name                         = "default"
    vm_size                      = var.ClusterNodeSize
    temporary_name_for_rotation  = "tmpnodepool1"
    auto_scaling_enabled         = true
    min_count                    = 2
    max_count                    = 3
    only_critical_addons_enabled = true
    orchestrator_version         = var.KubernetesVersion
    upgrade_settings {
      drain_timeout_in_minutes      = 30
      max_surge                     = "10%"
      node_soak_duration_in_minutes = 0
    }
    vnet_subnet_id = azurerm_subnet.aks_subnet.id
  }
  identity {
    type = "SystemAssigned"
  }
  network_profile {
    network_plugin = "azure"
  }
  tags = {
    environment = var.Environment
  }
  lifecycle {
    # This prevents accidental deletion of production clusters
    prevent_destroy = true

    # Add this line to prevent drift flags from forcing a full cluster rebuild
    ignore_changes = [
      azure_policy_enabled,
      cost_analysis_enabled,
      http_application_routing_enabled,
      local_account_disabled
    ]
  }
}

provider "kubernetes" {
  host                   = azurerm_kubernetes_cluster.aks.kube_config.0.host
  client_certificate     = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.client_certificate)
  client_key             = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.client_key)
  cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.aks.kube_config.0.cluster_ca_certificate)
}

resource "kubernetes_namespace" "custom_namespace" {
  metadata {
    name = "learninghubmoodle"
  }
}

resource "azurerm_kubernetes_cluster_node_pool" "user_node_pool" {
  name                  = "userpool"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.aks.id
  vm_size               = var.ClusterNodeSize
  auto_scaling_enabled  = true
  min_count             = 5
  max_count             = 20
  node_count            = var.ClusterNodeCount
  mode                  = "User"
  vnet_subnet_id = azurerm_subnet.aks_subnet.id
  tags = {
    Environment = var.Environment
  }
}

resource "azurerm_container_registry" "containerRegistry" {
  name                = var.ContainerRegistryName
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  location            = azurerm_resource_group.learningHubMoodleResourceGroup.location
  sku                 = "Basic"
  admin_enabled       = true
}

resource "azurerm_redis_cache" "moodle_cache" {
  name                          = var.RedisName
  resource_group_name           = azurerm_resource_group.learningHubMoodleResourceGroup.name
  location                      = azurerm_resource_group.learningHubMoodleResourceGroup.location
  capacity                      = 2
  family                        = "C"
  sku_name                      = "Standard"
  non_ssl_port_enabled          = true
  minimum_tls_version           = "1.2"
  public_network_access_enabled = false
}

resource "azurerm_private_dns_zone" "redis_dns" {
  name                = "privatelink.redis.cache.windows.net"
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "redis_dns_link" {
  name                  = "redis-dns-link"
  private_dns_zone_name = azurerm_private_dns_zone.redis_dns.name
  virtual_network_id    = azurerm_virtual_network.moodle_vnet.id
  resource_group_name   = azurerm_resource_group.learningHubMoodleResourceGroup.name
}

resource "azurerm_private_endpoint" "redis_pe" {
  name                = "${var.RedisName}-pe"
  location            = azurerm_resource_group.learningHubMoodleResourceGroup.location
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  subnet_id           = azurerm_subnet.aks_subnet.id

  private_service_connection {
    name                           = "${var.RedisName}-psc"
    private_connection_resource_id = azurerm_redis_cache.moodle_cache.id
    subresource_names              = ["redisCache"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "redis-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.redis_dns.id]
  }
}

resource "azurerm_storage_account" "premium_file_storage" {
  name                     = var.PremiumStorageAccountName 
  resource_group_name      = azurerm_resource_group.learningHubMoodleResourceGroup.name
  location                 = azurerm_resource_group.learningHubMoodleResourceGroup.location
  account_tier             = "Premium"
  account_kind             = "FileStorage"
  account_replication_type = "LRS"
  depends_on               = [azurerm_subnet.aks_subnet]
}

resource "azurerm_storage_share" "storage_share" {
  name                 = "moodledata"
  storage_account_name = azurerm_storage_account.premium_file_storage.name
  quota                = 500
}

resource "azurerm_storage_share" "storage_share_theme" {
  name                 = "moodletheme"
  storage_account_name = azurerm_storage_account.premium_file_storage.name
  quota                = 500
}

resource "azurerm_storage_share" "storage_share_uploads" {
  name                 = "moodlerestuploads"
  storage_account_name = azurerm_storage_account.premium_file_storage.name
  quota                = 500
}

resource "azurerm_private_dns_zone" "file_dns_zone" {
  name                = "privatelink.file.core.windows.net"
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
}

resource "azurerm_private_endpoint" "premium_file_pe" {
  name                = "${var.PremiumStorageAccountName}-pe"
  location            = azurerm_resource_group.learningHubMoodleResourceGroup.location
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  subnet_id           = azurerm_subnet.aks_subnet.id

  private_service_connection {
    name                           = "${var.PremiumStorageAccountName}-psc"
    private_connection_resource_id = azurerm_storage_account.premium_file_storage.id
    is_manual_connection           = false
    subresource_names              = ["file"] # Targets Azure Files specifically
  }

  # Automatically registers the new storage account's private IP in your existing DNS zone
  private_dns_zone_group {
    name                 = "file-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.file_dns_zone.id]
  }
}

resource "azurerm_mysql_flexible_server" "mysql" {
  name                   = var.MysqlServerName # Must be globally unique, lowercase, alphanumeric/hyphens
  resource_group_name    = azurerm_resource_group.learningHubMoodleResourceGroup.name
  location               = azurerm_resource_group.learningHubMoodleResourceGroup.location
  administrator_login    = var.MysqlAdministratorLogin
  administrator_password = var.MysqlAdministratorLoginPassword
  version                = "8.4"
  sku_name               = "GP_Standard_D2ds_v4"

  # Storage is defined as a nested block in MySQL Flexible Server
  storage {
    size_gb           = 1024
    auto_grow_enabled = true
  }

  # Networking (see networking notes below)
  delegated_subnet_id = azurerm_subnet.mysql_subnet.id
  private_dns_zone_id = azurerm_private_dns_zone.mysql_dns.id

  tags = {
    environment = var.Environment
  }

  lifecycle {
    prevent_destroy = true
    # Recommended by Terraform so failovers don't trigger resource recreation
    ignore_changes  = [zone, high_availability[0].standby_availability_zone]
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.mysql_dns_link]
}

resource "azurerm_mysql_flexible_database" "mysqldb" {
  name                = "LearningHubMoodle"
  resource_group_name = azurerm_resource_group.learningHubMoodleResourceGroup.name
  server_name         = azurerm_mysql_flexible_server.mysql.name
  charset             = "utf8mb4"
  collation           = "utf8mb4_unicode_ci"
}