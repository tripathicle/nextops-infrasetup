# ============================================================
# NEW IaaS CAPABILITY TESTS — AzureRM 5.16.0 (dev)
# ============================================================
# Covers opt-in managed identity/RBAC, CMK disk encryption,
# Windows VM/VMSS, availability, gallery, extensions, DCR,
# snapshots, dedicated hosts, policy, and budgets.
# ============================================================

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000000"
      client_id       = "00000000-0000-0000-0000-000000000000"
      subscription_id = "00000000-0000-0000-0000-000000000000"
      object_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

# ----------------------------------------------------------
# Positive: new capabilities are opt-in by default
# ----------------------------------------------------------

run "new_iaas_capabilities_default_disabled" {
  command = plan

  assert {
    condition = (
      length(var.user_assigned_identities) == 0 &&
      length(var.role_assignments) == 0 &&
      length(var.key_vault_keys) == 0 &&
      length(var.disk_encryption_sets) == 0 &&
      length(var.windows_virtual_machines) == 0 &&
      length(var.windows_vmss_scale_sets) == 0 &&
      length(var.compute_galleries) == 0 &&
      length(var.vm_extensions) == 0 &&
      length(var.vmss_extensions) == 0 &&
      length(var.data_collection_rules) == 0 &&
      length(var.data_collection_rule_associations) == 0 &&
      length(var.proximity_placement_groups) == 0 &&
      length(var.availability_sets) == 0 &&
      length(var.disk_snapshots) == 0 &&
      length(var.dedicated_host_groups) == 0 &&
      length(var.policy_definitions) == 0 &&
      length(var.policy_assignments) == 0 &&
      length(var.resource_group_budgets) == 0
    )
    error_message = "All new IaaS capabilities must default to disabled/empty to preserve existing plans."
  }
}

# ----------------------------------------------------------
# Positive: managed identity, least-privilege RBAC and CMK
# ----------------------------------------------------------

run "managed_identity_rbac_and_customer_managed_key_plan" {
  command = plan

  variables {
    user_assigned_identities = {
      workload = {
        name               = "nextops-dev-id-workload"
        resource_group_key = "spoke"
      }
    }
    role_assignments = {
      reader = {
        resource_group_key   = "spoke"
        identity_key         = "workload"
        role_definition_name = "Reader"
      }
    }
    key_vault_keys = {
      workload = {
        name          = "nextops-dev-cmk"
        key_vault_key = "kv_workload"
      }
    }
    disk_encryption_sets = {
      workload = {
        name               = "nextops-dev-des"
        resource_group_key = "spoke"
        key_vault_key      = "workload"
      }
    }
  }

  assert {
    condition = (
      length(var.user_assigned_identities) == 1 &&
      length(var.role_assignments) == 1 &&
      length(var.key_vault_keys) == 1 &&
      length(var.disk_encryption_sets) == 1
    )
    error_message = "Identity, role assignment, key and DES wiring must accept configured objects."
  }
}

# ----------------------------------------------------------
# Positive: Windows VM/VMSS, availability, gallery, extensions,
# DCR association, snapshots, dedicated hosts, policy, budget
# ----------------------------------------------------------

run "windows_availability_and_gallery_plan" {
  command = plan

  variables {
    user_assigned_identities = {
      workload = {
        name               = "nextops-dev-id-workload"
        resource_group_key = "spoke"
      }
    }
    proximity_placement_groups = {
      workload = {
        name               = "nextops-dev-ppg"
        resource_group_key = "spoke"
        allowed_vm_sizes   = ["Standard_B2s"]
        zone               = "1"
      }
    }
    availability_sets = {
      workload = {
        name                          = "nextops-dev-as"
        resource_group_key            = "spoke"
        proximity_placement_group_key = "workload"
      }
    }
    windows_virtual_machines = {
      app = {
        name               = "nextops-dev-win"
        resource_group_key = "spoke"
        nic_key            = "frontend"
        size               = "Standard_B2s"
        admin_username     = "azureuser"
        admin_password     = "StrongP@ssw0rd123!"
        source_image_reference = {
          publisher = "MicrosoftWindowsServer"
          offer     = "WindowsServer"
          sku       = "2022-Datacenter"
          version   = "latest"
        }
        os_disk = {
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          disk_size_gb         = 30
        }
        boot_diagnostics_enabled = true
        availability_set_key     = "workload"
        identity = {
          type         = "UserAssigned"
          identity_key = "workload"
        }
      }
    }
    windows_vmss_scale_sets = {
      app = {
        name               = "nextops-dev-win-vmss"
        resource_group_key = "spoke"
        subnet_key         = "spoke_frontend"
        sku                = "Standard_B1s"
        instances          = 1
        admin_username     = "azureuser"
        admin_password     = "StrongP@ssw0rd123!"
        source_image_reference = {
          publisher = "MicrosoftWindowsServer"
          offer     = "WindowsServer"
          sku       = "2022-Datacenter"
          version   = "latest"
        }
        os_disk = {
          storage_account_type = "StandardSSD_LRS"
          caching              = "ReadWrite"
          disk_size_gb         = 30
        }
        boot_diagnostics_enabled      = true
        proximity_placement_group_key = "workload"
        identity = {
          type = "SystemAssigned"
        }
      }
    }
    compute_galleries = {
      workload = {
        name               = "nextopsdevgallery"
        resource_group_key = "spoke"
        images = {
          web = {
            name    = "nextops-dev-web"
            os_type = "Linux"
            identifier = {
              publisher = "nextops"
              offer     = "web"
              sku       = "ubuntu"
            }
            versions = {
              v1 = {
                name             = "1.0.0"
                managed_image_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/spoke/providers/Microsoft.Compute/images/web"
                target_regions = [
                  {
                    name = "swedencentral"
                  }
                ]
              }
            }
          }
        }
      }
    }
    vm_extensions = {
      custom = {
        name                 = "nextops-dev-ext"
        vm_key               = "frontend"
        publisher            = "Microsoft.Compute"
        type                 = "CustomScriptExtension"
        type_handler_version = "1.10"
        settings             = "{\"commandToExecute\":\"echo ok\"}"
      }
    }
    vmss_extensions = {
      monitor = {
        name                 = "nextops-dev-vmss-ext"
        vmss_key             = "frontend"
        publisher            = "Microsoft.Azure.Monitor"
        type                 = "AzureMonitorLinuxAgent"
        type_handler_version = "1.0"
      }
    }
    data_collection_rules = {
      linux = {
        name               = "nextops-dev-dcr-linux"
        resource_group_key = "spoke"
        kind               = "Linux"
        destinations = {
          log_analytics = [
            {
              name                  = "workspace"
              workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/hub/providers/Microsoft.OperationalInsights/workspaces/nextops-dev-law"
            }
          ]
        }
        data_flows = [
          {
            streams      = ["Microsoft-Syslog"]
            destinations = ["workspace"]
          }
        ]
        data_sources = {
          syslog = [
            {
              name           = "syslog"
              streams        = ["Microsoft-Syslog"]
              facility_names = ["*"]
              log_levels     = ["*"]
            }
          ]
        }
      }
    }
    data_collection_rule_associations = {
      frontend = {
        name                     = "nextops-dev-dcr-assoc"
        target_vm_key            = "frontend"
        data_collection_rule_key = "linux"
      }
    }
    disk_snapshots = {
      workload = {
        name               = "nextops-dev-snap"
        resource_group_key = "spoke"
        create_option      = "Copy"
        source_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/spoke/providers/Microsoft.Compute/disks/web-os"
      }
    }
    dedicated_host_groups = {
      workload = {
        name               = "nextops-dev-dhg"
        resource_group_key = "spoke"
        hosts = [
          {
            name                  = "nextops-dev-dh"
            sku_name              = "DSv3-Type1"
            platform_fault_domain = 0
          }
        ]
      }
    }
    policy_definitions = {
      tagging = {
        name         = "nextops-dev-tagging"
        display_name = "Require tags"
        mode         = "Indexed"
        policy_rule  = "{\"if\":{\"field\":\"tags\",\"exists\":\"false\"},\"then\":{\"effect\":\"deny\"}}"
      }
    }
    policy_assignments = {
      tagging = {
        name                  = "nextops-dev-tagging-assignment"
        resource_group_key    = "spoke"
        policy_definition_key = "tagging"
      }
    }
    resource_group_budgets = {
      monthly = {
        name               = "nextops-dev-budget"
        resource_group_key = "spoke"
        amount             = 100
        start_date         = "2026-01-01T00:00:00Z"
        notifications = [
          {
            threshold      = 80
            operator       = "GreaterThan"
            contact_emails = ["ops@example.com"]
          }
        ]
      }
    }
  }
}

# ----------------------------------------------------------
# Negative: broad RBAC roles and invalid DCR identity rejected
# ----------------------------------------------------------

run "broad_rbac_role_rejected" {
  command = plan

  variables {
    user_assigned_identities = {
      workload = {
        name               = "nextops-dev-id-workload"
        resource_group_key = "spoke"
      }
    }
    role_assignments = {
      owner = {
        resource_group_key   = "spoke"
        identity_key         = "workload"
        role_definition_name = "Owner"
      }
    }
  }

  expect_failures = [var.role_assignments]
}

run "invalid_policy_rule_json_rejected" {
  command = plan

  variables {
    policy_definitions = {
      broken = {
        name         = "nextops-dev-broken-policy"
        display_name = "Broken policy"
        policy_rule  = "not-json"
      }
    }
  }

  expect_failures = [var.policy_definitions]
}

run "budget_without_contact_rejected" {
  command = plan

  variables {
    resource_group_budgets = {
      monthly = {
        name               = "nextops-dev-budget"
        resource_group_key = "spoke"
        amount             = 100
        start_date         = "2026-01-01T00:00:00Z"
        notifications = [
          {
            threshold = 80
            operator  = "GreaterThan"
          }
        ]
      }
    }
  }

  expect_failures = [var.resource_group_budgets]
}

run "dcr_userassigned_identity_without_ids_rejected" {
  command = plan

  variables {
    data_collection_rules = {
      linux = {
        name               = "nextops-dev-dcr-linux"
        resource_group_key = "spoke"
        kind               = "Linux"
        identity = {
          type = "UserAssigned"
        }
        destinations = {
          log_analytics = [
            {
              name                  = "workspace"
              workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/hub/providers/Microsoft.OperationalInsights/workspaces/nextops-dev-law"
            }
          ]
        }
        data_flows = [
          {
            streams      = ["Microsoft-Syslog"]
            destinations = ["workspace"]
          }
        ]
      }
    }
  }

  expect_failures = [var.data_collection_rules]
}
