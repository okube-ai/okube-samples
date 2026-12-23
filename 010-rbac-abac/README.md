# 010 - Databricks RBAC (role assumption) and ABAC

A demo environment, deployed as code with [Laktory](https://github.com/okube-ai/laktory),
to compare three ways of controlling data access in Unity Catalog:

1. **Pre-RBAC**: access through group membership. You are a member of `team-sales`,
   `team-hr-benefits` and `team-finance`, so every query you run sees the union of all
   their data.
2. **RBAC role assumption**: `role-*` groups have no members. Teams get the `Assume`
   permission on their roles, and you switch to a role to work with only that role's
   access (least privilege, per session).
3. **ABAC**: a governed tag `pii` on customer and claims columns, and one column-mask
   policy on the catalog that masks every `pii` column, in every schema, for everyone
   except `role-sales-engineer`.

Laktory version: `laktory==0.13.1`.

## Which features Laktory supports

| Feature | Laktory 0.13.1 | Terraform resource |
|---|---|---|
| `Assume` permission on a group (RBAC role assumption) | `AccessControlRuleSet` with role `roles/group.assumer` | `databricks_access_control_rule_set` (role documented since provider v1.127.0) |
| Governed tags | `TagPolicy` | `databricks_tag_policy` |
| ABAC policies (`CREATE POLICY`) | `PolicyInfo`, or `policies` nested on a catalog / schema / table | `databricks_policy_info` |

The tables are not Terraform resources: a Laktory pipeline (`pl-rbac-abac`, deployed as
a Lakeflow Job) copies them from the `samples` catalog. The `pii` tags on the
`customers.customers` columns are stack resources (`EntityTagAssignment`), deployed
with the ABAC policy once the table exists. The masking UDF
`rbac_abac_demo.governance.mask_pii` has no Terraform resource either: the one-task
`job-rbac-abac-udf` job creates it by running `sql/governance.sql` on the demo warehouse.

## What gets deployed

| Resource | Details |
|---|---|
| Catalog | `rbac_abac_demo`, created and owned by the deploying service principal, dropped on destroy |
| Schemas in `rbac_abac_demo` | `sales`, `customers`, `hr_benefits`, `finance`, `governance` |
| Tables (pipeline `pl-rbac-abac`) | `sales.transactions`, `sales.franchises`, `customers.customers`, `customers.reviews`, `hr_benefits.claims`, `finance.orders`, `finance.lineitem`, `finance.customer` |
| Team groups (account) | `team-sales`, `team-hr-benefits`, `team-finance`, with the deploying user as a member |
| Role groups (account, empty) | `role-sales-analyst`, `role-sales-engineer`, `role-hr-benefits-analyst`, `role-finance-analyst` |
| `Assume` | `team-sales` → both sales roles, `team-hr-benefits` → `role-hr-benefits-analyst`, `team-finance` → `role-finance-analyst` |
| Entitlements | analyst roles: Databricks SQL only; `role-sales-engineer`: workspace + SQL + cluster create |
| Grants | `USE CATALOG` on `rbac_abac_demo` for all role and team groups; `USE SCHEMA` + `SELECT` per analyst role and matching team; `ALL PRIVILEGES` on `sales` and `customers` for `role-sales-engineer` |
| Governed tag | `pii` with values `email`, `phone`, `address`, `identifier`, `birth_year`, assigned to `customers.customers` `email_address`, `phone_number`, `address` and `hr_benefits.claims` `hvid`, `patient_year_of_birth` |
| ABAC policy | `mask_pii` on catalog `rbac_abac_demo`: one policy masks the `pii` columns of every schema |
| SQL warehouse | `rbac-abac-demo`: serverless, 2X-Small, auto-stop 10 min, `CAN_USE` for all role and team groups |

## Prerequisites

- A Unity Catalog metastore with root storage, and a workspace with identity federation.
- RBAC role assumption enabled for the account and the workspace (Previews pages).
- Two Databricks CLI profiles in `~/.databrickscfg` (names set in `stack.yaml`),
  each with a service principal:

  ```ini
  # Account: account admin service principal
  [account-cli]
  host                = https://accounts.azuredatabricks.net
  account_id          = <databricks-account-id>
  azure_tenant_id     = <tenant-id>
  azure_client_id     = <service-principal-application-id>
  azure_client_secret = <service-principal-client-secret>
  auth_type           = azure-client-secret

  # Workspace: service principal with CREATE CATALOG on the metastore
  [demo-dev-sp]
  host                = https://<workspace-host>
  azure_tenant_id     = <tenant-id>
  azure_client_id     = <service-principal-application-id>
  azure_client_secret = <service-principal-client-secret>
  auth_type           = azure-client-secret
  ```
- `CREATE CATALOG` on the metastore for the workspace service principal (once, by a
  metastore admin): ``GRANT CREATE CATALOG ON METASTORE TO `<application-id>` ``.
- The governed tag key `pii` must not already exist in the account. If it does,
  change `pii_tag` in `stack.yaml`.

Fill in `secrets/dev.env` (git-ignored). These are ids, not credentials:

```sh
DATABRICKS_WORKSPACE_ID=   # workspace the groups are assigned to
DATABRICKS_ACCOUNT_ID=     # used in the role groups' rule set names
DATABRICKS_USER_NAME=      # your user, added to the team groups
```

`DATABRICKS_HOST` / `DATABRICKS_TOKEN` must not be set in your shell: they would
override the profiles (`unset DATABRICKS_HOST DATABRICKS_TOKEN`).

## Run it

```sh
uv venv && uv pip install -r requirements.txt
set -a && source secrets/dev.env && set +a

# 1. Everything except the ABAC column tags and policy (tables and UDF don't exist yet)
uv run laktory deploy --env dev --var abac_enabled=false

# 2. Tables
uv run laktory run --env dev --databricks-job job-pl-rbac-abac

# 3. Masking UDF
uv run laktory run --env dev --databricks-job job-rbac-abac-udf

# 4. Column tags and ABAC policy (later deploys don't need the --var)
uv run laktory deploy --env dev
```

## Demo

- **Pre-RBAC**: in the SQL editor, query `rbac_abac_demo.finance.orders` and `rbac_abac_demo.hr_benefits.claims`.
  Both work, because you are a member of every team. Customer emails in
  `rbac_abac_demo.customers.customers` and patient ids (`hvid`) in `hr_benefits.claims`
  are masked.
- **Role assumption**: switch role from the workspace switcher (top right), or
  `databricks auth login --host <workspace-url> --profile sales-engineer` and pick the role.
  As `role-sales-analyst`, `finance` and `hr_benefits` are no longer visible. As
  `role-sales-engineer`, customer PII is no longer masked.

## Tear down

```sh
uv run laktory destroy --env dev
```

The catalog and schemas use `force_destroy`: the whole catalog is dropped, tables and masking UDF included.
