variable "managed_identities" {
  description = "Map of user-assigned managed identity key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    tags               = optional(map(string), {})
  }))
  default = {}
}

variable "federated_identity_credentials" {
  description = "Map of federated identity credential key -> configuration (AKS workload identity / OIDC trust)."
  type = map(object({
    name         = string
    identity_key = string
    issuer_url   = string
    subject      = string
    audience     = optional(list(string), ["api://AzureADTokenExchange"])
  }))
  default = {}
}

variable "role_assignments" {
  description = "Map of role assignment key -> { scope, role_definition_name, principal_id } for least-privilege RBAC (e.g. AcrPull, Key Vault Secrets User)."
  type = map(object({
    scope                            = string
    role_definition_name             = string
    principal_id                     = string
    skip_service_principal_aad_check = optional(bool, false)
  }))
  default = {}
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags."
  type        = map(string)
  default     = {}
}
