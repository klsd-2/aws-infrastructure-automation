# AWS Infrastructure Automation

End-to-end DevOps portfolio project using **Terraform, Ansible, Jenkins, GitHub Actions and AWS**.

## What this project builds

- A custom VPC across two Availability Zones.
- Two public subnets for an internet-facing Application Load Balancer and the demo EC2 instance.
- Two private subnets for an Amazon RDS PostgreSQL database.
- Internet Gateway and public routing.
- One NAT Gateway and private routing (optional but enabled by default; it incurs hourly and data-processing charges).
- Security groups with least-privilege-style traffic rules.
- An EC2 Linux web server registered with an Application Load Balancer target group.
- An RDS PostgreSQL instance in private subnets.
- Ansible playbook to configure Nginx and deploy the sample web page.
- GitHub Actions workflows for validation and an explicitly triggered deployment.
- Jenkins pipeline for Terraform validation, planning and opt-in apply.

> **Cost and safety:** This is a learning environment, not a production reference architecture. NAT Gateway, ALB, EC2 and RDS can incur charges. Use a dedicated AWS lab account, set a budget alert, never commit credentials or state files, and run `terraform destroy` when finished. The demo EC2 has a public IP so Ansible can reach it; SSH ingress is restricted to `admin_cidr`. For production, prefer private compute with Systems Manager Session Manager, remote state with locking/encryption, multi-AZ database, backups, secrets management and stronger network controls.

## Repository layout

```text
aws-infrastructure-automation/
├── terraform/
│   ├── versions.tf
│   ├── providers.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── ansible/
│   ├── ansible.cfg
│   ├── inventory.ini.example
│   ├── site.yml
│   └── templates/index.html.j2
├── .github/workflows/
│   ├── validate.yml
│   └── deploy.yml
├── scripts/
│   └── configure-ansible-inventory.sh
├── app/
│   └── index.html
├── Jenkinsfile
├── .gitignore
└── README.md
```

## Prerequisites

- AWS account and an IAM identity allowed to create the resources in this lab.
- AWS CLI v2 configured locally (`aws configure` or an approved SSO profile).
- Terraform >= 1.5.
- Ansible >= 2.14 and Python 3.
- An EC2 key pair already created in the selected AWS region.
- SSH private key corresponding to that EC2 key pair.
- Jenkins with Git, Pipeline and AWS credentials support if using Jenkins.

Do not put AWS access keys, SSH private keys, database passwords, or Terraform state in Git.

## 1. Configure Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set:
- `key_name`: existing EC2 key pair name in the target region.
- `admin_cidr`: your public IPv4 address in CIDR notation, e.g. `203.0.113.10/32` (replace the example).
- `db_password`: a strong lab-only database password (at least 12 characters; use a secret manager for real deployments).

Choose a region where the selected instance class and PostgreSQL engine are available.

## 2. Validate and provision

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Review the plan before typing `yes`. Terraform uses local state in this starter project. For team/CI usage, configure an encrypted S3 backend with state locking before applying from shared automation.

Capture the outputs:

```bash
terraform output
terraform output -raw alb_dns_name
terraform output -raw ec2_public_ip
```

## 3. Configure the server with Ansible

From the repository root, export the private key path:

```bash
export ANSIBLE_PRIVATE_KEY_FILE="$HOME/.ssh/YOUR_EC2_KEY.pem"
chmod 600 "$ANSIBLE_PRIVATE_KEY_FILE"
```

Generate the inventory from Terraform output:

```bash
./scripts/configure-ansible-inventory.sh
```

Run the playbook:

```bash
cd ansible
ansible-playbook -i inventory.ini site.yml
```

If SSH is not ready immediately after creation, wait 30–60 seconds and retry. Ensure your current public IP matches `admin_cidr`, and that outbound SSH is permitted by your network.

## 4. Verify

Open the ALB URL printed by:

```bash
cd terraform
terraform output -raw alb_url
```

The page should display the AWS Infrastructure Automation demo. The ALB health check uses `/health`; Nginx serves that path.

## 5. GitHub Actions

### Validation workflow

`validate.yml` runs on pull requests and pushes to the default branch. It checks formatting and Terraform validation. It does not deploy resources.

### Deployment workflow

`deploy.yml` is manually triggered from the GitHub Actions tab. Configure:
- Repository variable `AWS_ROLE_ARN`: IAM role ARN trusted by GitHub OIDC for this repository.
- Repository variable `AWS_REGION`: e.g. `ap-south-1`.
- Repository secret `TF_VAR_db_password`: database password.
- Repository variable `TF_VAR_key_name`: existing EC2 key pair name.
- Repository variable `TF_VAR_admin_cidr`: your current public IP in `/32` notation.

The workflow uses GitHub OIDC rather than long-lived AWS access keys. Restrict the IAM role trust policy to your repository and branch/environment. The workflow provisions resources in a single run because this starter uses local runner state; do not split plan and apply into separate ephemeral runners without a remote backend.

## 6. Jenkins

Configure a Jenkins Pipeline job pointing to this repository. Set these job parameters/environment values:
- `AWS_DEFAULT_REGION`
- `TF_VAR_key_name`
- `TF_VAR_admin_cidr`
- `TF_VAR_db_password` (inject from Jenkins Credentials; never hardcode)
- AWS credentials through an IAM role on the agent or Jenkins Credentials binding.

The pipeline defaults to plan-only. Set the `APPLY` parameter to `true` only after reviewing the plan. Use a persistent, secured remote backend before using Jenkins for shared/team deployments.

## 7. Cleanup

Destroy resources from the same Terraform working directory and state:

```bash
cd terraform
terraform destroy
```

Review the destroy plan and confirm. Verify in the AWS console that no lab resources remain. Deleting the RDS instance can take several minutes.

## Troubleshooting

- **InvalidKeyPair.NotFound:** create an EC2 key pair in the configured region or correct `key_name`.
- **SSH timeout:** confirm `admin_cidr` matches your current public IP, the key file permissions are `600`, and the instance has finished booting.
- **ALB 503:** run Ansible successfully, check target health in EC2 > Target Groups, and verify Nginx listens on port 80.
- **Terraform provider/auth errors:** check `aws sts get-caller-identity`, region and IAM permissions.
- **Availability Zone errors:** select a region with at least two available AZs.

## Interview explanation

1. Terraform provisions repeatable AWS networking, compute, load balancing and database infrastructure.
2. Security groups separate internet-facing HTTP, administrator SSH, application traffic and database access.
3. Ansible configures Linux and deploys the web application idempotently.
4. GitHub Actions validates pull requests and supports an explicitly triggered deployment using OIDC.
5. Jenkins provides an alternative pipeline with manual approval before applying changes.
6. Terraform outputs are used to generate the Ansible inventory, connecting infrastructure provisioning to configuration management.

## Suggested improvements

- Move Terraform state to encrypted S3 with a locking mechanism and versioning.
- Replace public EC2/SSH access with private EC2 and Systems Manager.
- Use Auto Scaling across private subnets and deploy with rolling/blue-green strategies.
- Add CloudWatch alarms, dashboards, log shipping and automated tests.
- Store database credentials in AWS Secrets Manager and enable rotation.
- Add automated integration tests and policy checks (e.g. Checkov/tflint).
