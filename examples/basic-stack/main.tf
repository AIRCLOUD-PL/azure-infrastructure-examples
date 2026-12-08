# Basic stack example: resource group + virtual network + storage account
#
# Composes three real AIRCLOUD-PL modules end to end:
#   - azure-resource-group-module  -> resource group
#   - azure-virtual-network-module -> VNet with a dedicated private-endpoint subnet
#   - azure-storage-account-module -> storage account, placed inside that subnet
#     via a private endpoint
#
# The storage module depends on the resource group's name/location outputs and
# on the vnet module's subnet output (private endpoint integration).

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
}

module "resource_group" {
  source = "git::https://github.com/AIRCLOUD-PL/azure-resource-group-module.git?ref=v2.0.0"

  name     = "rg-basic-stack-example"
  location = "westeurope"

  tags = {
    Example     = "basic-stack"
    Environment = "test"
  }
}

module "vnet" {
  source = "git::https://github.com/AIRCLOUD-PL/azure-virtual-network-module.git?ref=v2.0.0"

  name                = "vnet-basic-stack-example"
  environment         = "test"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name

  address_space = ["10.0.0.0/16"]

  subnets = {
    "private-endpoints" = {
      address_prefixes                              = ["10.0.1.0/24"]
      private_endpoint_network_policies_enabled     = true
      private_link_service_network_policies_enabled = true
    }
  }

  tags = {
    Example     = "basic-stack"
    Environment = "test"
  }
}

module "storage_account" {
  source = "git::https://github.com/AIRCLOUD-PL/azure-storage-account-module.git?ref=v2.0.0"

  name                = "stbasicstackexample"
  environment         = "test"
  location            = module.resource_group.location
  resource_group_name = module.resource_group.name

  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Private endpoint integration with the vnet module's dedicated subnet.
  enable_private_endpoint       = true
  private_endpoint_subnet_id    = module.vnet.subnet_ids["private-endpoints"]
  private_endpoint_subresources = ["blob"]

  # Lock the account down to the private endpoint only.
  network_rules = {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  containers = {
    "data" = {
      container_access_type = "private"
    }
  }

  tags = {
    Example     = "basic-stack"
    Environment = "test"
  }
}

output "resource_group_id" {
  description = "ID of the resource group"
  value       = module.resource_group.id
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = module.vnet.id
}

output "private_endpoints_subnet_id" {
  description = "ID of the subnet used for the storage account's private endpoint"
  value       = module.vnet.subnet_ids["private-endpoints"]
}

output "storage_account_id" {
  description = "ID of the storage account"
  value       = module.storage_account.id
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary blob endpoint of the storage account"
  value       = module.storage_account.primary_blob_endpoint
}
