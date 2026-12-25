# NEXTOPS Shared Platform Operations

## Monitoring

`platform-modules/monitoring` creates:

- Log Analytics workspace (`monitoring.log_analytics_workspace`)
- Workspace-based Application Insights (`monitoring.application_insights`)
- Optional action groups (`action_groups`)
- Optional metric alerts (`metric_alerts`)
- Optional diagnostic settings (`diagnostic_settings`)

PaaS and Micro roots route action groups, metric alerts and diagnostic settings through the shared module. PaaS roots pass monitoring values directly. Micro roots resolve logical scope keys (`acr:<key>`, `key_vault:<key>`, `resource_group:<key>`) to resource IDs in root locals. AKS itself depends on the Log Analytics workspace, so AKS observability is enabled through Container Insights (`oms_agent`) rather than a metric alert scoped to AKS; ACR and Key Vault alerts/diagnostics are demonstrated in UAT/Prod.

## Backup

`platform-modules/backup` creates:

- Recovery Services Vault and VM backup policy (existing baseline preserved)
- Optional Data Protection Backup Vaults (`data_protection_vaults`) for PaaS/Micro workloads
- Optional AKS backup policies and backup instances (`kubernetes_backups`)

Micro UAT/Prod configure a Data Protection Vault and nightly AKS backup. Prod uses `GeoRedundant` redundancy and `cross_region_restore_enabled = true` with 30-day retention.

## Disaster Recovery

`platform-modules/disaster-recovery` supports:

- Azure Site Recovery fabrics, replication policies, protection containers and container mappings (IaaS/VM and SQL-oriented)
- SQL failover groups (`mssql_failover_groups`), wired in PaaS Prod from `mssql_failover_group_requests`

`strategy_summary` documents the per-category DR model explicitly. AKS is not an ASR VM workload; microservices DR uses AKS Backup + ACR cross-region replication and should be paired with GitOps/infrastructure recreation procedures. PaaS Prod wires SQL failover groups, Premium Service Bus DR alias, Cosmos DB continuous backup with geo-redundancy and PostgreSQL/MySQL geo-redundant backups.

## Governance

`platform-modules/governance` supports optional custom policy definitions, policy assignments, policy set definitions and resource group consumption budgets. PaaS UAT/Prod and Micro UAT/Prod configure budgets with threshold notifications. In new roots, policy initiatives and assignments are owned by the compliance module to avoid duplicate policy resource types.

## Compliance

`platform-modules/compliance` creates audit-oriented custom policy definitions, initiatives and resource-group assignments. Assignments default to `enforce = false` so deployments start in audit mode and do not block workloads. Deploying audit policies does not by itself certify regulatory compliance; evidence collection and control mapping remain operational responsibilities.

## Operations

- Run `terraform fmt -recursive` before commits.
- Run `terraform init -backend=false` and `terraform validate` in each root.
- Run mocked `terraform test` at environment roots only (for example `terraform test` in `paas-env/dev` and `micro-env/dev`). Tests never call Azure.
- Never run `apply`, `destroy`, `import`, `state` operations or backend migration without an approved change and credentials.
- Rotate/override placeholder passwords via secure pipeline variables before any real deployment.
- Pin and review AKS Istio revision (`asm-1-27` in tfvars) against the Azure-supported revision list before deployment.

## Cost optimization

- Dev: Basic/Burstable SKUs, LRS, single-zone single-node AKS, Basic ACR, minimal ingress, no AKS backup vault.
- Stage: minimal paid footprint, no ingress gateway, Basic ACR, Burstable PostgreSQL, LRS.
- UAT: capacity-controlled Standard AKS with 2-zone pools and bounded autoscaling, WAF_v2 with min 1 capacity, Premium ACR for private/zone redundancy.
- Prod: zonal HA and autoscaling bounded by max counts, GZRS/GeoRedundant only where required; budgets and alerts on resource groups. Lifecycle policies archive/delete old blobs where configured.

## Limitations and unsupported choices

- `azurerm_application_gateway_for_containers` is absent in AzureRM 5.16; ingress uses Application Gateway v2 (`Standard_v2`/`WAF_v2`) with optional WAF and AGIC attachment support in `micro-modules/aks`.
- `azurerm_redis_enterprise_cluster` is absent in AzureRM 5.16; the Redis module uses `azurerm_managed_redis` with access keys disabled.
- ACR virtual-network network rules are not exposed by the AzureRM 5.16 `network_rule_set` schema; ACR uses private endpoints and public network access controls (`public_network_access_enabled`).
- Application Gateway certificate issuance/rotation is not automated. SSL certificates require pre-provisioned Key Vault certificate secrets; current env tfvars use HTTP listeners on private frontends. Add a Key Vault certificate and HTTPS listener before exposing production ingress publicly.
- Production micro ingress is private-only (no public IP) to avoid unencrypted public HTTP. Public exposure requires a TLS certificate and explicit NSG 443 allow rule.
- AKS egress uses load balancer outbound; UDR/firewall egress restriction is not wired in micro roots (existing IaaS hub firewall can be integrated separately).
- ACR cross-region replication requires a private endpoint/DNS path in the secondary region for private-only consumers; the prod config creates the primary private endpoint only and documents the secondary-region step.
- AKS Istio revision strings and SKUs must be verified against current Azure supported versions before deployment.
- No real Azure deployment was performed; plans/tests use mocked providers only.

