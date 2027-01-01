# CI/CD Pipeline for Snowflake

[![English](https://img.shields.io/badge/English-active-blue)](README.md) [![Français](https://img.shields.io/badge/Fran%C3%A7ais-lire-lightgrey)](README.fr.md)

**Terraform · Liquibase · Azure DevOps · Snowflake**

Every change proposed in Git is checked, reviewed, then deployed to DEV, PPD (pre-production) and PRD, **without anyone writing to production by hand**.

| 3 environments | 5 schemas per database | 20 credits per month at most | 0 human write access to PRD |
|:---:|:---:|:---:|:---:|
| DEV, PPD, PRD | RAW, CURATED, REFINED, REF, ADM | 10 + 5 + 5, with automatic shutdown | only service accounts deploy |

![Full pipeline run, from DEV to PRD](docs/images/01-pipeline.png)

> This repository is a showcase copy of a personal project. The live project runs and deploys from Azure DevOps. Account identifiers have been replaced with placeholder values. Code comments and some screenshots are in French.

## Why this project

When everyone changes a database by hand, four problems appear:

- **Environments drift apart.** A script works in DEV and fails in production.
- **Nobody knows who changed what,** when, or why.
- **One command run in the wrong window** is enough to damage production.
- **Costs have no limit.** A forgotten query can keep consuming credits.

The goal is to replace reliance on people's memory with rules enforced by the system.

## How it works

```mermaid
flowchart LR
    dev["Developer<br/>VS Code"] --> pr["Pull Request<br/>Azure Repos"]
    pr --> ctrl["Checks<br/>format, rules, DEV plan"]
    ctrl -->|merge| d["Deploy DEV"]
    d --> p["Deploy PPD"]
    p --> a1{"Approval 1<br/>unlocks access<br/>to secrets"}
    a1 --> plan["PRD plan"]
    plan --> a2{"Approval 2<br/>after reading<br/>the plan"}
    a2 --> prd["Deploy PRD"]
```

Each tool has its own scope. The rule: **one object, one owner.**

| Tool | What it manages | Folder |
|---|---|---|
| **Terraform** | Databases, schemas, roles, grants, warehouses, budgets | `infra-bootstrap/`, `infra-account/`, `infra/` |
| **Liquibase** | Tables, views, functions, procedures, reference data | `liquibase/` |
| **Azure DevOps** | Checks, deployment order, secrets, approvals | `azure-pipelines*.yml`, `pipelines/` |

## The two pipelines

| File | Name in Azure DevOps | Purpose |
|---|---|---|
| [`azure-pipelines-bootstrap.yml`](azure-pipelines-bootstrap.yml) | **snowflake-cicd** | Creates databases and schemas. Run manually, rarely. |
| [`azure-pipelines.yml`](azure-pipelines.yml) | **snowflake-deploy** | Delivers grants and SQL objects. Automatic, on every change. |

![Both pipelines passing in Azure DevOps](docs/images/06-pipelines.png)

**`snowflake-cicd` lays the foundations.** It creates the three databases and their five schemas, identically in DEV, PPD and PRD. By hand, I could forget a schema or a setting. The pipeline applies the same definition every time.

**`snowflake-deploy` keeps the platform moving.** It runs regularly: on every Pull Request to check the change, then on every merge to deploy it to DEV, PPD, and PRD after two approvals.

## Demo: adding a country reference table

The real path of a change, from the SQL file to the database.

**1. The change is written in a versioned file**

```sql
-- changeset finance:20261231-create-ref-pays
CREATE TABLE IF NOT EXISTS REF.PAYS (
    CODE_ISO2      VARCHAR(2)   NOT NULL PRIMARY KEY,
    CODE_ISO3      VARCHAR(3)   NOT NULL,
    CODE_NUMERIQUE VARCHAR(3)   NOT NULL,
    NOM            VARCHAR(100) NOT NULL
);
```

**2. The Pull Request shows the change and triggers the checks.** Nothing is modified in Snowflake at this stage.

![Pull Request: a single file changed, 38 lines added](docs/images/02-pull-request.png)

**3. After the merge, the same commit goes to DEV, then PPD.** If one environment fails, the next ones are left untouched.

**4. Production waits for two human approvals.** The first unlocks access to the secrets, the second is given after reading the plan.

![Approval granted on the production secrets](docs/images/03-accord-prd.png)

**5. The table exists, created by the pipeline.** Shown here in PPD, where I am not allowed to create tables.

![Contents of REF.PAYS in Snowflake](docs/images/04-resultat-snowflake.png)

**6. Proof that the rule holds.** Trying to create a table by hand in production is denied.

![Table creation denied in PRD: insufficient privileges](docs/images/05-refus-ecriture.png)

## Security and access

Privileges are never granted directly to a person. They are held by an access role, which is granted to a functional role.

```mermaid
flowchart LR
    priv["Object<br/>privileges"] --> ar["Access roles<br/>AR_*"]
    ar --> fr["Functional roles<br/>FR_*_DEVELOPER"]
    fr --> human["Person"]
    ar --> dep["Deployment roles<br/>DEPLOY_*"]
    dep --> robot["Service accounts<br/>SVC_*"]
```

| Environment | What a developer can do |
|---|---|
| **DEV** | Everything on objects: create, alter, drop, execute |
| **PPD** | Read, insert and delete data. Cannot create or alter objects |
| **PRD** | Read `CURATED`, `REFINED` and `REF`. No write access |

- **Six encrypted private keys:** one per tool and per environment, stored outside Git.
- **The production approval protects the secret itself.** Editing the pipeline file is therefore not enough to bypass it.
- **The plan that was reviewed is the plan that gets applied.** Its SHA-256 hash is compared before execution. If it has changed, the deployment stops.
- **Schemas use managed access:** the owner of a table cannot grant privileges on it.

## Cost control

Each environment has its own warehouse and monthly budget, defined together in `infra-account/`.

| Budget threshold | Action |
|---|---|
| 50% and 80% | Alert |
| 90% | Suspend once running queries finish |
| 100% | Suspend immediately |

Warehouses are XSMALL and suspend after 60 seconds of inactivity.

## What I learned

- **A safeguard in Terraform only protects against Terraform.** A `DROP DATABASE` run by hand on PPD succeeded despite `prevent_destroy`. The pipeline recreated the database, then I removed that privilege from human users. The same command is now denied.
- **Terraform and Liquibase complement each other.** The first describes a target state, ideal for grants. The second records a sequence of changes, which is safer for tables that hold data.
- **Automated checks help their own author too.** They caught an empty SQL file I had just pushed.

## Limitations and next steps

- Add data tests in PPD before the production approval.
- Detect drift between the code and Snowflake every night.
- Test key rotation.
- Require a second reviewer, which makes no sense while I work alone.

## Repository structure

```text
infra-account/                  warehouses and budgets
infra-bootstrap/                databases and schemas
infra/                          roles and grants
liquibase/changelog/            tables, views, functions, procedures
pipelines/                      steps shared by all environments
scripts/                        checks and tool launchers
snowflake/                      initial account setup
azure-pipelines.yml             automatic checks, then deployment
azure-pipelines-bootstrap.yml   database creation, run manually
```

To understand the project quickly, start with [`infra/locals.tf`](infra/locals.tf), which holds the whole access policy, then [`azure-pipelines.yml`](azure-pipelines.yml).

## Author

**Dicken NGOLO** · [GitHub](https://github.com/D-kn)
