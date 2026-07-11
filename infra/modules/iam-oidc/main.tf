# GitHub OIDC federation — no static AWS keys in GitHub Secrets.
# Two roles: one for terraform (broader infra perms, main branch only) and
# one for app deploys (just ECR push + ECS update), so a compromised deploy
# workflow can't touch networking/IAM.

data "aws_caller_identity" "current" {}

resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  # Thumbprint is validated by AWS automatically for GitHub's OIDC provider as of
  # provider versions that support it; kept here for explicitness/older provider compat.
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = var.tags
}

locals {
  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : var.existing_oidc_provider_arn
}

# ---------------- Terraform (infra) role ----------------

data "aws_iam_policy_document" "terraform_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [for r in var.terraform_allowed_refs : "repo:${var.github_org}/${var.github_repo}:${r}"]
    }
  }
}

resource "aws_iam_role" "terraform" {
  name               = var.terraform_role_name
  assume_role_policy = data.aws_iam_policy_document.terraform_assume.json
  tags               = var.tags
}

# tfsec:ignore:aws-iam-no-policy-wildcards -- manages the whole hub/spoke network stack, most actions here don't support resource-level ARNs
data "aws_iam_policy_document" "terraform_permissions" {
  statement {
    sid    = "StateBackend"
    effect = "Allow"
    actions = [
      "s3:GetObject", "s3:PutObject", "s3:ListBucket",
    ]
    resources = [var.state_bucket_arn, "${var.state_bucket_arn}/*"]
  }

  statement {
    sid       = "StateLock"
    effect    = "Allow"
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:DeleteItem"]
    resources = [var.state_lock_table_arn]
  }

  # resource-level ARNs at all; this role manages the whole hub/spoke network stack
  statement {
    sid    = "NetworkingAndCompute"
    effect = "Allow"
    actions = [
      "ec2:*", # covers VPC/subnet/route table/TGW/security group management for this stack
      "elasticloadbalancing:*",
      "ecs:*",
      "logs:*",
      "application-autoscaling:*",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "IamForTaskRolesOnly"
    effect = "Allow"
    actions = [
      "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:TagRole",
      "iam:PutRolePolicy", "iam:DeleteRolePolicy", "iam:GetRolePolicy",
      "iam:AttachRolePolicy", "iam:DetachRolePolicy", "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies", "iam:PassRole",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*-exec-role", "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*-task-role"]
  }
  statement {
    sid    = "OidcProviderManagement"
    effect = "Allow"
    actions = [
      "iam:GetOpenIDConnectProvider",
      "iam:CreateOpenIDConnectProvider",
      "iam:TagOpenIDConnectProvider",
      "iam:UpdateOpenIDConnectProviderThumbprint",
      "iam:DeleteOpenIDConnectProvider",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"]
  }
  statement {
    sid    = "SelfRoleManagement"
    effect = "Allow"
    actions = [
      "iam:GetRole",
      "iam:TagRole",
      "iam:PutRolePolicy",
      "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
    ]
    resources = [aws_iam_role.terraform.arn, aws_iam_role.deploy.arn]
  }

  statement {
    sid    = "ServiceLinkedRoles"
    effect = "Allow"
    actions = [
      "iam:CreateServiceLinkedRole",
      "iam:GetRole",
    ]
    resources = ["arn:aws:iam::*:role/aws-service-role/*"]
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values = [
        "ecs.amazonaws.com",
        "elasticloadbalancing.amazonaws.com",
      ]
    }
  }
  statement {
    sid       = "EcrRepoManagement"
    effect    = "Allow"
    actions   = ["ecr:CreateRepository", "ecr:ListTagsForResource", "ecr:DeleteRepository", "ecr:DescribeRepositories", "ecr:TagResource", "ecr:SetRepositoryPolicy", "ecr:GetRepositoryPolicy"]
    resources = var.ecr_repository_arns
  }
}

resource "aws_iam_role_policy" "terraform" {
  name   = "${var.terraform_role_name}-policy"
  role   = aws_iam_role.terraform.id
  policy = data.aws_iam_policy_document.terraform_permissions.json
}

# ---------------- Deploy (application) role ----------------

data "aws_iam_policy_document" "deploy_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [for r in var.deploy_allowed_refs : "repo:${var.github_org}/${var.github_repo}:${r}"]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name               = var.deploy_role_name
  assume_role_policy = data.aws_iam_policy_document.deploy_assume.json
  tags               = var.tags
}

# tfsec:ignore:aws-iam-no-policy-wildcards -- RegisterTaskDefinition and describe/list actions don't support resource-level scoping; UpdateService is scoped separately below
data "aws_iam_policy_document" "deploy_permissions" {
  statement {
    sid       = "EcrAuth"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # GetAuthorizationToken does not support resource-level scoping
  }

  statement {
    sid    = "EcrPush"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer",
      "ecr:PutImage", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload", "ecr:BatchGetImage",
    ]
    resources = var.ecr_repository_arns
  }

  statement {
    sid    = "EcsDeploy"
    effect = "Allow"
    actions = [
      "ecs:RegisterTaskDefinition", "ecs:DescribeTaskDefinition",
      "ecs:EcsUpdateServiceScoped", "ecs:DescribeServices", "ecs:DescribeTasks",
      "ecs:ListTasks",
    ]
    resources = ["*"] # RegisterTaskDefinition doesn't support resource-level scoping; UpdateService scoped below where possible
  }

  statement {
    sid       = "EcsUpdateServiceScoped"
    effect    = "Allow"
    actions   = ["ecs:UpdateService"]
    resources = ["${var.ecs_cluster_arn}/*"]
  }

  statement {
    sid       = "PassTaskRolesOnly"
    effect    = "Allow"
    actions   = ["iam:PassRole"]
    resources = var.ecs_task_role_arns
  }
}

resource "aws_iam_role_policy" "deploy" {
  name   = "${var.deploy_role_name}-policy"
  role   = aws_iam_role.deploy.id
  policy = data.aws_iam_policy_document.deploy_permissions.json
}
