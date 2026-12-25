# ============================================================
# KEY VAULT KEY MODULE — INPUT VARIABLES
# ============================================================

variable "key_vault_keys" {
  description = "Map of key key -> { name, key_vault_id, key_type, key_size, key_opts, expiration_date, not_before_date }."
  type = map(object({
    name            = string
    key_vault_id    = string
    key_type        = optional(string, "RSA")
    key_size        = optional(number, 2048)
    key_opts        = optional(list(string), ["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey"])
    expiration_date = optional(string, null)
    not_before_date = optional(string, null)
  }))
  default = {}
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
