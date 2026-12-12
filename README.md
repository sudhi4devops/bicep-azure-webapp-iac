# Azure Web App Platform — Bicep IaC

![bicep](https://github.com/sudhi4devops/bicep-azure-webapp-iac/actions/workflows/bicep.yml/badge.svg)
![Bicep](https://img.shields.io/badge/Bicep-0.31-0078D4?logo=microsoftazure)

A secure, modular **Bicep** deployment of a typical line-of-business web platform on Azure:
**App Service (Linux) + Azure SQL + Key Vault + Application Insights / Log Analytics**, wired together with
**managed identity** so the application holds **no passwords or connection secrets**.

## Architecture

```mermaid
flowchart LR
  U[Users] -->|HTTPS only, TLS 1.2| APP[App Service<br/>system-assigned identity]
  APP -. prod only .- SLOT[staging slot<br/>blue/green]
  APP -->|Managed Identity<br/>Key Vault Secrets User| KV[Key Vault<br/>RBAC · purge protection]
  APP -->|Entra ID auth, no SQL passwords| SQL[(Azure SQL<br/>Entra-only auth · auditing)]
  APP --> AI[Application Insights]
  AI --> LAW[(Log Analytics)]
  KV -->|audit logs| LAW
```

## Security & reliability choices

| Control | How |
|---|---|
| No secrets in config | App → SQL and App → Key Vault use the web app's **system-assigned managed identity** |
| SQL hardening | **Entra ID-only authentication**, TLS 1.2 minimum, auditing to Azure Monitor |
| Key Vault hardening | RBAC model, soft delete + **purge protection**, default-deny network ACL, audit logs to Log Analytics |
| Least privilege | Web app gets only **Key Vault Secrets User**, scoped to its own vault |
| Web hardening | HTTPS only, FTPS disabled, TLS 1.2, HTTP/2, health-check path |
| Zero-downtime releases | `staging` deployment slot created automatically in **prod** |
| Elastic capacity | **prod** App Service plan autoscales on CPU: +1 instance above 70% (10 min avg), -1 below 30%, between `autoscaleMinInstances` and `autoscaleMaxInstances` |
| Observability | Workspace-based Application Insights + Log Analytics |

## Layout

```
main.bicep                 # orchestration, naming, tags
modules/
  monitoring.bicep         # Log Analytics + App Insights
  keyvault.bicep           # Key Vault + diagnostic settings
  sql.bicep                # SQL server (Entra-only) + database + auditing
  webapp.bicep             # Plan + Linux web app + optional staging slot + optional CPU autoscale
  roleAssignment.bicep     # RBAC: web app identity -> Key Vault
params/{dev,prod}.bicepparam
scripts/deploy.sh          # what-if + deploy
bicepconfig.json           # linter rules (errors fail CI)
```

## Deploy

```bash
az login
./scripts/deploy.sh dev            # shows what-if, then deploys rg-orders-dev
```

## CI/CD (GitHub Actions)

- **Every push / PR:** compile to ARM, run the Bicep linter (any warning fails), compile every `.bicepparam`.
- **Pull requests:** `what-if` against dev and prod, so reviewers see exactly what will change.
- **Manual dispatch:** deploy to the chosen environment through a GitHub **environment** with approvals.
- Auth uses **OIDC** (`azure/login` with federated credentials); set `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
  `AZURE_SUBSCRIPTION_ID` as repository variables to enable the Azure jobs.

## License

MIT
