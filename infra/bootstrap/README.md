Run this once, manually, before anything else:

```bash
terraform init
terraform apply
```

Creates the S3 bucket + DynamoDB table used as the remote backend for
`infra/hub` and `infra/spoke`. After it's done, take the account ID and
replace `ACCOUNT_ID` in `infra/hub/backend.tf`, `infra/spoke/backend.tf`,
and `infra/spoke/terraform.tfvars`.
