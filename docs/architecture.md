# NEXTOPS Azure Framework — Architecture, Environments and Security

## Scope

This repository now separates four workload layers while keeping the existing IaaS implementation intact:

| Layer | Root folders | Modules | Purpose |
| --- | --- | --- | --- |
| IaaS | `env/dev`, `env/stage`, `env/uat`, `env/Production` | `modules/` | Existing virtual machines, VMSS, networking, hub IaaS. Preserved unchanged in place. |
| PaaS | `paas-env/{dev,stage,uat,prod}` | `paas-modules/` | Managed platform services (App Service, Functions, Container Apps, APIM, SQL, PostgreSQL, MySQL, Cosmos DB, Managed Redis, Service Bus, Event Grid, Event Hubs, Storage, App Configuration, Private DNS/Endpoints). |
| Microservices | `micro-env/{dev,stage,uat,prod}` | `micro-modules/` | AKS, ACR, workload identity/OIDC, L7 ingress. |
| Shared platform | consumed by PaaS and Micro roots | `platform-modules/` | Backup (Recovery Services + Data Protection/AKS Backup), Monitoring (Log Analytics, App Insights, action groups, metric alerts, diagnostic settings), Governance (policies, initiatives, budgets), Compliance (audit policy definitions/initiatives/assignments), Disaster Recovery (ASR fabrics/policies/containers/mappings and SQL failover groups). |

PaaS and Microservices are logically and physically separate from IaaS: they use different roots, state keys and modules, and do not present VMs as managed PaaS.

## State boundaries

Existing backend storage account/container remain unchanged:

- Resource group: `shubham-tripathi-nextops`
- Storage account: `shubhamtripathinextops`
- Container: `tfstate`
- Authentication: `use_azuread_auth = true`

Existing IaaS state keys are untouched. New roots own explicit backend keys:

| Root | Backend key |
| --- | --- |
| `paas-env/dev` | `workload/paas/dev.tfstate` |
| `paas-env/stage` | `workload/paas/stage.tfstate` |
| `paas-env/uat` | `workload/paas/uat.tfstate` |
| `paas-env/prod` | `workload/paas/prod.tfstate` |
| `micro-env/dev` | `workload/micro/dev.tfstate` |
| `micro-env/stage` | `workload/micro/stage.tfstate` |
| `micro-env/uat` | `workload/micro/uat.tfstate` |
| `micro-env/prod` | `workload/micro/prod.tfstate` |

Provider configuration uses `var.subscription_id` with default `null`; the subscription is supplied by `ARM_SUBSCRIPTION_ID` / Azure CLI context, never hardcoded.

## Provider and version validation

- Terraform: `>= 1.17.0, < 2.0.0`
- AzureRM: `~> 5.16.0` (existing lock preserved).
- Resource names and arguments were checked against the AzureRM 5.16.0 schema before implementation, including:
  - `azurerm_mssql_elasticpool` (not `_elastic_pool`)
  - `azurerm_data_protection_backup_vault.soft_delete` (not `soft_delete_enabled`)
  - AKS default node pool `auto_scaling_enabled`, `workload_autoscaler_profile`, `service_mesh_profile`, `key_vault_secrets_provider`, `ingress_application_gateway`, and required `node_provisioning_profile`
  - Event Hub namespace has no `zone_redundant` argument in this provider line
  - ACR `network_rule_set` is a list attribute with `default_action` + `ip_rule` in 5.16; virtual network rules are not exposed here
  - Application Gateway v2 uses `autoscale_configuration` and `waf_configuration`
  - Storage containers use `container_access_type = "private"`

## Environments

| Environment | PaaS posture | Microservices posture |
| --- | --- | --- |
| Dev | Lowest practical cost: B1 App Service, Burstable PostgreSQL, LRS storage, keyless storage, private endpoint for Blob/Key Vault, audit-only compliance. | Private AKS Free tier, 1 system + 1 user node, Basic ACR, private Key Vault endpoint, KEDA + Istio, Standard_v2 private ingress, audit-only compliance. |
| Stage | Minimal cost: B1 App Service, Functions, Burstable PostgreSQL, LRS storage, private endpoints, audit-only compliance. | Private AKS Free tier, 1 system + 1 user node, Basic ACR, private Key Vault endpoint, no ingress gateway to keep cost minimal. |
| UAT | Production-like capacity-controlled: P1v3 App Service (2 workers, zone balancing), zone-redundant Service Bus/Cosmos options, HA PostgreSQL/MySQL, Premium data protection vault + AKS backup, WAF_v2 private ingress, budgets, audit compliance initiative. | Private AKS Standard tier, 2-zone pools with autoscaling, Premium zone-redundant ACR with private endpoint, WAF_v2 private ingress, KEDA/VPA/Istio, AKS backup, alerts, budget, audit compliance. |
| Production | HA/zone-redundant services, GZRS storage, geo-redundant backups/DR, Premium Service Bus + DR alias, SQL failover group, private endpoints, long retention logs, strict NSG, budgets, audit compliance. | Private AKS Standard tier across 3 zones with autoscaling system/user pools, Premium zone-redundant ACR with cross-region replication and private endpoint, private WAF_v2 ingress across zones, KEDA/VPA/Istio, GeoRedundant AKS Backup Vault with cross-region restore, alerts, budget, audit compliance. |

## Networking

- Each new root creates its own VNet/subnets/NSG associations from keyed maps (`module.vnet`, `module.subnet`, `module.nsg`, `module.nsg-association`).
- Logical references resolved in root `locals.tf` include: subnet keys, Private DNS zone keys, private endpoint target keys, AKS node pool subnet keys, Application Gateway subnet keys, public IP keys, and monitoring scope keys.
- Private DNS zones are auto-linked to the root's primary VNet in `locals.tf`.
- Private endpoints are created from `private_endpoint_requests` targeting Key Vault, Storage, PaaS services, ACR and other keyed targets. Subresource names are explicit and validated by the service.
- NSGs deny direct Internet inbound by default. Application Gateway subnets receive required Application Gateway v2 control-plane/health-probe allowances.

## Security baseline

- No public SSH/RDP in new PaaS/Micro roots (no VMs).
- Storage accounts disable shared access keys (`shared_access_key_enabled = false`) where configured.
- Key Vault defaults: RBAC authorization enabled, purge protection enabled, public network access disabled, private endpoint.
- AKS defaults: private cluster, Entra ID RBAC, local accounts disabled, OIDC issuer + workload identity enabled, Key Vault secrets provider enabled, Azure network policy.
- ACR admin account disabled; AKS kubelet and workload identities receive least-privilege `AcrPull` only.
- Secrets are not stored in module code. Placeholder tfvars values must be overridden at deploy time via pipeline secret variables / `TF_VAR_...`; production should source from Key Vault.
- Compliance policy assignments default to `enforce = false` (audit-first).

## Shared platform module ownership

- PaaS and Micro roots consume the shared modules under `platform-modules/` once; they are not duplicated in each root.
- Existing IaaS roots keep their existing `modules/backup`, `modules/monitoring`, `modules/governance` resource addresses to avoid state churn. Shared `platform-modules/` extend the same capabilities for the new PaaS/Micro layers.
- In root wiring, governance owns budgets/optional policies and compliance owns audit policy definitions/initiatives/assignments, avoiding duplicate policy resource types.
