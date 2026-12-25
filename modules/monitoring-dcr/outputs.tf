# ============================================================
# MONITORING DATA COLLECTION RULE MODULE — OUTPUTS
# ============================================================

output "data_collection_rules" {
  description = "Map of DCR key -> { id, immutable_id, name }."
  value = {
    for key, rule in azurerm_monitor_data_collection_rule.this :
    key => {
      id           = rule.id
      immutable_id = rule.immutable_id
      name         = rule.name
    }
  }
}

output "data_collection_rule_associations" {
  description = "Map of association key -> { id, name }."
  value = {
    for key, association in azurerm_monitor_data_collection_rule_association.this :
    key => {
      id   = association.id
      name = association.name
    }
  }
}
