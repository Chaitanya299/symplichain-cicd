# Symplichain CI/CD Pipeline

CI/CD and Infrastructure as Code for the Symplichain platform. Covers GitHub Actions workflows for staging and production, blue-green deployment, and Terraform for all AWS infrastructure.

---

## What's in here

```
.
├── .github/
│   └── workflows/
│       ├── deploy-staging.yml   # push to staging branch → deploy to staging
│       └── deploy-prod.yml      # push to main branch → manual approval → blue-green deploy to prod
├── terraform/
│   ├── main.tf                  # AWS provider + S3 remote state backend
│   ├── ec2.tf                   # Blue/Green EC2 instances + IAM roles
│   ├── rds.tf                   # PostgreSQL RDS
│   ├── elasticache.tf           # Redis (ElastiCache)
│   ├── s3.tf                    # Frontend bucket + CloudFront + POD uploads bucket
│   ├── variables.tf             # All input variables
│   ├── outputs.tf               # IPs, endpoints, domain names after apply
│   ├── staging.tfvars           # Staging-specific values
│   └── prod.tfvars              # Production-specific values
└── scripts/
    └── rollback.sh              # Emergency manual rollback script
```

---

## How the CI/CD works

### Staging

Push to the `staging` branch. GitHub Actions:

1. Spins up Postgres + Redis service containers and runs `pytest`
2. Builds the React frontend
3. If tests pass — SSHs into staging EC2, pulls code, installs deps, runs migrations, restarts gunicorn + celery
4. Syncs frontend build to S3, invalidates CloudFront cache

The `needs: test` dependency means deploy never starts if tests fail.

### Production — Blue-Green

Push to `main` → tests run → GitHub waits for a human to click **Approve** in the GitHub UI (configured via Settings → Environments → production → required reviewers).

After approval:

1. Deploys to the **Green** EC2 instance (new code, isolated from live traffic)
2. Hits `/health/` endpoint on Green — if it fails, the job fails and Blue keeps all traffic
3. If health check passes — updates Nginx upstream to point to Green
4. Syncs frontend to S3 + busts CloudFront cache
5. Blue stays up for 10 minutes as a rollback target, then can be terminated

**Rollback:** if something goes wrong after traffic switch, run:
```bash
./scripts/rollback.sh <nginx-host> <blue-ip> <green-ip>
```
Traffic flips back to Blue in under 10 seconds.

---

## GitHub Secrets to configure

Go to your repo → Settings → Secrets and variables → Actions, and add:

| Secret | What it is |
|---|---|
| `STAGING_EC2_HOST` | Staging EC2 private IP |
| `PROD_GREEN_EC2_HOST` | Green EC2 private IP |
| `PROD_BLUE_EC2_HOST` | Blue EC2 private IP |
| `NGINX_HOST` | Nginx instance IP |
| `EC2_SSH_KEY` | Private SSH key (PEM content) |
| `STAGING_S3_BUCKET` | Staging frontend S3 bucket name |
| `PROD_S3_BUCKET` | Production frontend S3 bucket name |
| `STAGING_CF_DISTRIBUTION_ID` | Staging CloudFront distribution ID |
| `PROD_CF_DISTRIBUTION_ID` | Production CloudFront distribution ID |
| `STAGING_DATABASE_URL` | Staging DB URL (for test runs) |
| `PROD_DATABASE_URL` | Production DB URL (for test runs) |
| `AWS_ACCESS_KEY_ID` | AWS IAM user key (S3 + CloudFront access) |
| `AWS_SECRET_ACCESS_KEY` | AWS IAM user secret |

---

## Terraform — first time setup

> **Note:** I have hands-on experience with the GitHub Actions and AWS side. Terraform is theory-informed for me — I understand the concepts and can write HCL, but I'd validate this with someone who has managed state in production before running `apply` on prod.

### 1. Create the remote state bucket first (one-time, manual)

Before you can run `terraform init`, the S3 bucket for remote state needs to exist:

```bash
aws s3 mb s3://symplichain-terraform-state --region ap-south-1
aws s3api put-bucket-versioning \
  --bucket symplichain-terraform-state \
  --versioning-configuration Status=Enabled

aws dynamodb create-table \
  --table-name symplichain-terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region ap-south-1
```

### 2. Initialize and plan

```bash
cd terraform

terraform init

# Preview what will be created — review this like a code diff before applying
terraform plan -var-file=staging.tfvars
```

### 3. Apply

```bash
# Staging
terraform apply -var-file=staging.tfvars

# Production (separate state, same files)
terraform apply -var-file=prod.tfvars
```

### 4. Import existing resources (if infra already exists in AWS)

Since Symplichain already has EC2, RDS, etc. — don't recreate them. Import them into state instead:

```bash
# Example: import existing RDS instance
terraform import -var-file=prod.tfvars aws_db_instance.postgres symplichain-db-prod

# Example: import existing S3 bucket
terraform import -var-file=prod.tfvars aws_s3_bucket.frontend symplichain-frontend-prod
```

This is the safe path — import first, then manage going forward.

---

## Why Blue-Green over Rolling deployment

Rolling deployment updates instances one at a time — you always have a mix of old and new code serving traffic during the deploy window. For a supply chain platform where data consistency matters (Celery tasks, DB state), that's risky.

Blue-Green keeps the switch atomic — one moment all traffic is on old code, next moment it's all on new code. And rollback is instant (Nginx config reload, ~1 second) vs re-deploying old code.

---

## Assumptions

- Ubuntu 22.04, Nginx + Gunicorn on EC2 (systemd services)
- Django app lives at `/app`, virtualenv at `/app/venv`
- Gunicorn service: `gunicorn`, Celery service: `celery`, Beat: `celery-beat`
- `/health/` endpoint exists in Django and returns 200 when the app is up
- EC2 instances are in private subnets, Nginx in public subnet (standard VPC pattern)
- Secrets (DB passwords etc.) are stored in AWS Secrets Manager and loaded at app startup
