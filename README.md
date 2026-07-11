# Hub-Spoke ECS Fargate Demo

Terraform + GitHub Actions setup for the machine test: a Hub VPC with an ALB,
a Spoke VPC connected via Transit Gateway, two Nginx microservices on ECS
Fargate, and CI/CD for both infra and app deploys.

## Architecture

```
Internet
   |
   v
Hub VPC (10.0.0.0/16)
  - public subnets: ALB (listener :80)
      /service-a*  -> target group A
      /service-b*  -> target group B
  - tgw-attach subnets
   |
   v
Transit Gateway
   |
   v
Spoke VPC (10.1.0.0/16)
  - tgw-attach subnets
  - public subnets: NAT Gateway
  - private subnets: ECS Fargate (Service A, Service B)
```

The ALB lives in the Hub. It reaches ECS tasks running in the Spoke's
private subnets because the target groups use `target_type = ip` and there's
a route between the two VPCs over the Transit Gateway. The Spoke has its own
NAT Gateway for pulling images from ECR and shipping logs to CloudWatch —
there's no direct route to the Spoke from the internet.

## Repo layout

```
infra/
  modules/       vpc, tgw, alb, ecs-cluster, ecs-service, iam-oidc
  hub/           Hub VPC, ALB, target groups, IAM roles for CI/CD
  spoke/         Spoke VPC, TGW attachment, ECS cluster + services, ECR
  bootstrap/     one-time: S3 state bucket + DynamoDB lock table
services/
  service-a/     nginx, custom page at /service-a
  service-b/     nginx, custom page at /service-b
.github/workflows/
  terraform-plan.yml    runs on PRs touching infra/
  terraform-apply.yml   runs on merge to main
  deploy-service-a.yml  build -> ECR -> ECS deploy -> sync ALB routing
  deploy-service-b.yml  same, for service B
```

## Setup

1. **Bootstrap state backend (once, manual):**
   ```bash
   cd infra/bootstrap
   terraform init && terraform apply
   ```
   Grab the account ID and swap it into `ACCOUNT_ID` in:
   `infra/hub/backend.tf`, `infra/spoke/backend.tf`, `infra/spoke/terraform.tfvars`

2. **Set your GitHub org/repo** in `infra/hub/terraform.tfvars`.

3. **Apply the Hub stack:**
   ```bash
   cd infra/hub
   terraform init && terraform apply
   ```
   Grab `gha_terraform_role_arn` and `gha_deploy_role_arn` from the output
   and add them as GitHub repo secrets (`AWS_TERRAFORM_ROLE_ARN`,
   `AWS_DEPLOY_ROLE_ARN`).

4. **Apply the Spoke stack** (after Hub — it reads Hub's state):
   ```bash
   cd infra/spoke
   terraform init && terraform apply
   ```

5. **Test it:**
   ```bash
   ALB_DNS=$(cd infra/hub && terraform output -raw alb_dns_name)
   curl http://$ALB_DNS/service-a/
   curl http://$ALB_DNS/service-b/
   ```

## CI/CD

- Any PR touching `infra/**` triggers `terraform-plan.yml` — fmt check,
  validate, tfsec, and posts the plan as a PR comment.
- Merging to `main` runs `terraform-apply.yml`.
- Pushing to `services/service-a/**` or `services/service-b/**` triggers
  the matching deploy workflow: builds the image, scans it with Trivy,
  pushes to ECR, registers a new task definition, updates the ECS service,
  and re-syncs the ALB target group/listener rule if that config changed.

Auth is via GitHub OIDC (no long-lived AWS keys in secrets) — two IAM
roles, one for terraform, one for deploys, so a broken deploy pipeline
can't touch the network/IAM side of things.

## Notes / known gaps

- HTTP only, no ACM cert — no domain was provided for this exercise.
- Single environment. The module layout (`infra/modules/*`) is reusable if
  a second environment is ever needed, but I didn't build stage/prod since
  it wasn't asked for.
- Health checks + `deployment_circuit_breaker` (rollback on failed deploy)
  cover the "unhealthy tasks get replaced" requirement.
