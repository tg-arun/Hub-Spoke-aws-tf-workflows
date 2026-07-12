# Hub-Spoke Network + ECS Fargate Microservices + CI/CD

Terraform + GitHub Actions implementation of an AWS Hub-Spoke network (Transit Gateway),
two microservices on ECS Fargate behind a Hub ALB with path-based routing, and CI/CD
pipelines for both infrastructure and application deployment.

**Live:**

| Service | URL |
|---|---|
| Service A | http://platform-hub-alb-1615295126.ap-south-1.elb.amazonaws.com/service-a/ |
| Service B | http://platform-hub-alb-1615295126.ap-south-1.elb.amazonaws.com/service-b/ |

> HTTP only — no domain / ACM certificate was provided for this exercise. The ALB module
> supports HTTPS (`enable_https` + `certificate_arn`); it's simply not enabled.

---

## Architecture

![Architecture diagram](docs/architecture-diagram.png)

**Region:** `ap-south-1` (Mumbai) · **Account:** `629624132734`

| Layer | What's there |
|---|---|
| **Hub VPC** `10.0.0.0/16` | Public subnets (2 AZs) hosting the internet-facing ALB + IGW. Dedicated `tgw-attach` subnets for the Transit Gateway ENIs. |
| **Transit Gateway** | One TGW, one shared route table, one attachment per VPC. Routes: Hub → `10.1.0.0/16`, Spoke → `10.0.0.0/16`. |
| **Spoke VPC** `10.1.0.0/16` | Private app subnets (2 AZs) running the ECS Fargate tasks — no public IPs. Public subnets exist only to host the NAT Gateway. Dedicated `tgw-attach` subnets. |
| **ECS** | `platform-spoke-cluster` (Fargate). Two services, each with its own task definition and its own target group. |
| **ECR** | One immutable-tag repo per service. Images are tagged with the git SHA — never `:latest`. |

### How the ALB reaches tasks in another VPC

This is the crux of the design. The ALB lives in the **Hub**, the tasks run in the **Spoke**.
That works because:

1. Target groups use **`target_type = ip`** — so they register the ECS task ENI private IPs
   (`10.1.x.x`) directly, rather than instance IDs.
2. The Hub's route table has a route for `10.1.0.0/16` **via the Transit Gateway**, so those
   IPs are actually routable from the ALB's subnets.
3. The task security group allows inbound on the container port **from the Hub CIDR**.
   (Security groups can't be referenced across VPCs over a TGW attachment, so this is scoped
   by CIDR rather than by SG ID — a real constraint worth knowing about.)

### Egress

The Spoke's private subnets have **no route to the internet except through the NAT Gateway**,
which they need in order to pull images from ECR and ship logs to CloudWatch. Nothing from the
internet can reach the tasks directly — the only ingress path is Hub ALB → TGW.

*(VPC Interface Endpoints for ECR/Logs would remove the NAT entirely and are arguably tighter,
but NAT is the simpler, more conventional choice and keeps the egress path generic if a service
later needs to call a third-party API.)*

---

## Repository layout

```
infra/
  bootstrap/         one-time: S3 state bucket + DynamoDB lock table (applied manually)
  modules/
    vpc/             generic — used for BOTH hub and spoke, parameterised
    tgw/             transit gateway, attachments, route tables (spokes = a map)
    alb/             ALB, listener, path-based rules, target groups (target_type=ip)
    ecs-cluster/     Fargate cluster
    ecs-service/     task def + service + SG + IAM roles + log group (instantiated twice)
    iam-oidc/        GitHub OIDC provider + the two CI/CD roles
  hub/               Hub VPC, ALB, target groups, CI/CD IAM roles
  spoke/             Spoke VPC, NAT, TGW wiring, ECS cluster + services, ECR
services/
  service-a/         nginx-unprivileged + custom page, served at /service-a
  service-b/         nginx-unprivileged + custom page, served at /service-b
.github/workflows/
  terraform-plan.yml     PRs touching infra/**  → fmt, validate, tfsec, plan (posted as PR comment)
  terraform-apply.yml    merge to main          → apply hub, then spoke
  deploy-service-a.yml   push to services/a/**  → build → scan → ECR → ECS → sync routing
  deploy-service-b.yml   same, for service B
docs/
  architecture-diagram.png / .svg
```

**Why `hub` and `spoke` are separate root modules (separate state files):** they have different
change cadences and different blast radii. A routine ECS/service change in the Spoke should
never be able to touch the Hub's ALB or the TGW attachment. The Spoke reads what it needs from
the Hub via a read-only `terraform_remote_state` data source — the Hub has no dependency on the
Spoke, so there's no circular apply order.

---

## Setup

### Prerequisites
- Terraform ≥ 1.6, AWS CLI v2, Docker
- AWS credentials with permission to bootstrap (the CI/CD roles are created *by* Terraform)

### 1. Bootstrap the state backend (once, manually)

The backend can't be managed by the backend it hasn't created yet, so this one stack is applied
by hand with local state.

```bash
cd infra/bootstrap
terraform init && terraform apply
```

Creates `hub-spoke-demo-tfstate-<account-id>` (S3, versioned + encrypted) and
`hub-spoke-demo-tfstate-lock` (DynamoDB).

Then substitute your account ID into `ACCOUNT_ID` in `infra/hub/backend.tf`,
`infra/spoke/backend.tf` and `infra/spoke/terraform.tfvars`, and set your `github_org` /
`github_repo` in `infra/hub/terraform.tfvars`.

### 2. Apply the Hub

```bash
cd infra/hub
terraform init && terraform apply
```

Take the two role ARNs from the output and add them as **GitHub repository secrets**:

| Secret | From output |
|---|---|
| `AWS_TERRAFORM_ROLE_ARN` | `gha_terraform_role_arn` |
| `AWS_DEPLOY_ROLE_ARN` | `gha_deploy_role_arn` |

### 3. Apply the Spoke

Must come after the Hub — it reads the Hub's remote state.

```bash
cd infra/spoke
terraform init && terraform apply
```

### 4. Verify

```bash
ALB=http://$(cd infra/hub && terraform output -raw alb_dns_name)

for p in /service-a /service-a/ /service-b /service-b/; do
  curl -sL -o /dev/null -w "$p -> %{http_code}\n" $ALB$p
done
```

All four should return `200`. That single check proves the whole chain:
**Hub ALB → Transit Gateway → Spoke ECS Fargate.**

---

## CI/CD

Auth is **GitHub OIDC** — there are no long-lived AWS access keys stored anywhere. Two roles,
deliberately separated so a bug (or compromise) in the app-deploy pipeline can't reach the
networking or IAM layer:

| Role | Used by | Can do |
|---|---|---|
| `gha-terraform-role` | terraform-plan / terraform-apply | Manage VPC / TGW / ALB / ECS / IAM (task roles only) |
| `gha-deploy-role` | deploy-service-a / -b | ECR push + `ecs:RegisterTaskDefinition` / `UpdateService` on this cluster only |

Both trust policies are scoped to this repo, on the `main` branch (plus `pull_request` events
for plan).

### Infrastructure changes
Branch → PR → `terraform-plan.yml` runs `fmt -check`, `init`, `validate`, `tfsec`, and posts
the plan as a PR comment for review → merge → `terraform-apply.yml` applies hub, then spoke.

### Application changes
Push to `services/service-a/**` → build → **Trivy** scan (fails on CRITICAL/HIGH) → push to
ECR tagged with the git SHA → render a new task definition revision → `ecs update-service` →
wait for service stability → **`sync-routing`**: an idempotent, `-target`-scoped `terraform apply`
covering only *that* service's target group and listener rule, so an application deploy never
triggers a full infrastructure apply.

**Rollback** is cheap and doesn't need a rebuild: task definition revisions are immutable and
retained, and images are SHA-tagged, so rolling back is just re-deploying the previous
revision ARN.

---

## Security

- Spoke tasks have **no public IPs**; nothing from the internet can reach them directly.
- Task SG allows inbound **only** from the Hub CIDR, **only** on the container port.
- Separate ECS **execution role** (pull image, write logs) and **task role** (empty — nginx
  makes no AWS API calls; this is the extension point for a real service).
- ECR repos are **immutable-tag** with scan-on-push.
- State bucket: versioned, encrypted, public access blocked.
- `tfsec` runs on every infra PR: **0 critical / 0 high / 0 medium**. The remaining findings are
  intentional and annotated inline with `tfsec:ignore` plus a reason — public ALB ingress (it's
  the entrypoint), HTTP-only listener (no cert available), and broad `ec2:*` on the Terraform
  role (most EC2/ELB/ECS actions don't support resource-level ARNs).

---

## Scope decisions

- **HTTPS not enabled** — no domain or ACM certificate was provided. The ALB module supports it
  (`enable_https` + `certificate_arn`).
- **Single environment.** The task only asked for one, so I didn't build stage/prod. The module
  layout under `infra/modules/` is reusable if a second is ever needed — it'd be a new root
  module with different tfvars, not a rewrite.
- **No autoscaling.** Not requested. `desired_count` is fixed at 2 per service. Application Auto
  Scaling on ECS CPU or ALB `RequestCountPerTarget` would be the obvious addition.
- VPC flow logs and CloudWatch alarms would both be worth adding for anything production-facing.

---

## Issues hit during the build

Worth recording, since several were real bugs rather than environment noise:

- **The hub → spoke route didn't exist.** Both `aws_route` blocks in the TGW module were named
  `spoke_to_hub` and both wrote routes into the Spoke's route tables — meaning the ALB could
  never have reached the tasks. Fixed by adding the missing `hub_to_spoke` route.
- **TGW route `for_each` keys were built from route table IDs**, which don't exist yet on a
  first apply — Terraform requires `for_each` *keys* to be known at plan time. Switched to
  list-index keys, keeping the unknown value in the resource body where it's allowed.
- **`ecs:UpdateService` was scoped to the wrong ARN shape.** The policy used
  `arn:...:cluster/<cluster>/*`, but ECS *service* ARNs are
  `arn:...:service/<cluster>/<service>`. IAM does literal matching, not "belongs to that
  cluster" reasoning, so the pattern never matched anything.
- **GitHub OIDC uses a different `sub` claim for `pull_request` events**
  (`repo:org/repo:pull_request`) than for pushes (`repo:org/repo:ref:refs/heads/main`), so the
  plan workflow couldn't assume its role until both were allowed.
- **nginx `absolute_redirect`.** nginx listens on `:8080` but the ALB serves on `:80`. With
  `absolute_redirect` on (the default), the `/service-a` → `/service-a/` redirect was building
  an absolute URL containing `:8080`, sending clients to a port nothing was listening on.
  Turning it off makes the redirect relative, so it resolves against the ALB's host and port.
