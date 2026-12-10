
# Personal DevOps Lab

A hands-on cloud engineering and DevOps portfolio project built using AWS, Terraform, Git, and GitHub.

## Project Overview

The Personal DevOps Lab is a practical learning and portfolio project designed to demonstrate infrastructure as code (IaC), cloud networking, version control, and automation practices using Amazon Web Services (AWS).

The project is being developed incrementally, with an emphasis on repeatability, security, cost awareness, and sound engineering practices.

## Project Highlights

- Infrastructure as Code using Terraform
- AWS VPC networking, subnets, and EC2
- Secure EC2 management through AWS Systems Manager Session Manager (no SSH)
- AWS CLI instance management using PowerShell
- Resource-level and condition-based IAM authorization
- Customer-managed IAM policies
- Automated IAM security regression testing using PowerShell
- Nine successful authorization tests without provisioning infrastructure
- AWS authorization failure analysis and troubleshooting
- GitHub Actions CI automation for Terraform formatting, initialization, validation, and planning
- Infrastructure lifecycle management and cost-conscious design
- Technical troubleshooting knowledge base

### Featured Engineering Accomplishment

Designed, implemented, and tested a restrictive IAM policy governing
EC2 instance launches, including AMI ownership, instance type,
EBS volume configuration, network placement, environment tagging,
and AWS region.

Developed a reusable PowerShell regression testing script that
validated nine authorization scenarios with a 100% pass rate,
using AWS CLI dry-run operations without deploying additional
infrastructure.

- [IAM Regression Testing Script](scripts/Test-IAMLaunchPolicy.ps1)
- [Automation Documentation and Usage Guide](scripts/README.md)
- [IAM Troubleshooting Investigation and Test Results](troubleshooting/001-iam-ami-ownership-restriction.md)

## Current Status

**Phase 1: AWS Infrastructure Foundation — Complete**

- [x] AWS account and IAM configured
- [x] Terraform configuration created and validated
- [x] VPC, public and private subnets deployed
- [x] Internet Gateway and route tables deployed
- [x] Security group configured
- [x] EC2 instance deployed
- [x] IAM role and Systems Manager access configured
- [x] EC2 access verified through SSM Session Manager
- [x] AWS CLI start/stop workflow tested
- [x] GitHub Actions Terraform validation workflow implemented
- [x] Architecture diagram and project documentation published

**Phase 2: IAM Security and Authorization Testing — Complete**

- [x] Review existing IAM permissions
- [x] Migrate inline permissions to a customer-managed IAM policy
- [x] Implement resource-level and condition-based EC2 launch restrictions
- [x] Investigate and resolve unexpected AMI authorization behavior
- [x] Develop a reusable PowerShell regression testing script
- [x] Validate nine IAM authorization scenarios using AWS CLI dry-run operations
- [x] Implement readable authorization failure diagnostics
- [x] Document troubleshooting methodology and verified results

**Regression Test Results — December 10, 2026**

| Metric | Result |
|---|---:|
| Total tests | 9 |
| Passed | 9 |
| Failed | 0 |
| Unexpected errors | 0 |
| Additional EC2 instances provisioned | 0 |

All nine tested authorization scenarios behaved as expected.
Full decoding of every authorization failure context was not performed.

**Current State:** Infrastructure is deployed in AWS `us-east-2`. The EC2 instance is currently stopped.

## Technology Stack

- Amazon Web Services (AWS)
- Terraform
- Git
- GitHub
- Visual Studio Code
- PowerShell


## AWS Infrastructure Design

### Network Architecture

```mermaid
flowchart TB
    Internet((Internet))

    subgraph VPC["AWS VPC - 10.0.0.0/16"]
        IGW["Internet Gateway"]

        subgraph Public["Public Subnet - 10.0.1.0/24"]
            PublicRT["Public Route Table<br/>0.0.0.0/0 → IGW"]
        end

        subgraph Private["Private Subnet - 10.0.2.0/24"]
            PrivateRT["Main Route Table<br/>Local VPC routing only"]
        end

        SG["Security Group<br/>No inbound rules<br/>Outbound HTTPS TCP 443"]
    end

    Internet <--> IGW
    IGW --- PublicRT
    PublicRT --- Public
    PrivateRT --- Private
```


The initial infrastructure foundation defines the following AWS resources in the `us-east-2` (Ohio) region.

| Resource | Terraform Resource | Purpose |
|---|---|---|
| Virtual Private Cloud | `aws_vpc` | Provides an isolated network environment |
| Public Subnet | `aws_subnet` | Hosts resources that may require internet connectivity |
| Private Subnet | `aws_subnet` | Provides a subnet without direct internet routing |
| Internet Gateway | `aws_internet_gateway` | Provides internet connectivity for the public subnet |
| Public Route Table | `aws_route_table` | Defines the public subnet's default internet route |
| Route Table Association | `aws_route_table_association` | Associates the public subnet with its route table |
| Security Group | `aws_security_group` | Defines network traffic access controls |

### Network Addressing

| Component | CIDR Block |
|---|---|
| VPC | `10.0.0.0/16` |
| Public Subnet | `10.0.1.0/24` |
| Private Subnet | `10.0.2.0/24` |

Both subnets are currently configured in Availability Zone `us-east-2a`.

### Networking and Security Decisions

- The public subnet is configured to assign public IPv4 addresses to instances launched within it.
- The private subnet has no direct internet route.
- No NAT Gateway is configured, avoiding its ongoing hourly and data-processing costs.
- **Security Group:** No inbound rules; outbound TCP 443 (HTTPS) only.
- AWS credentials are managed outside the Terraform configuration.



## Repository Structure

```text
Personal-DevOps-Lab/
├── .github/
│   └── workflows/
│       └── terraform.yml
├── screenshots/
│   ├── github-actions-success.png
│   ├── ec2-instance.png
│   └── vpc-architecture.png
├── scripts/
│   ├── README.md
│   └── Test-IAMLaunchPolicy.ps1
├── troubleshooting/
│   ├── README.md
│   └── 001-iam-ami-ownership-restriction.md
├── terraform/
│   ├── .terraform.lock.hcl
│   ├── ec2.tf
│   ├── iam.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── variables.tf
│   └── versions.tf
├── .gitignore
└── README.md
```
## Terraform Workflow

The project uses Terraform to manage AWS infrastructure and GitHub Actions to automatically check configuration quality.

**Manual Terraform Workflow:**

1. `terraform init` — Initialize the working directory and download providers.
2. `terraform fmt` — Format Terraform configuration files.
3. `terraform validate` — Check configuration syntax and consistency.
4. `terraform plan` — Preview proposed infrastructure changes before deployment.
5. `terraform apply` — Deploy infrastructure only after reviewing the complete plan and explicitly approving deployment.

**Automated GitHub Actions Workflow:**

The GitHub Actions workflow provides automated Terraform
configuration checks and infrastructure change previews.

The workflow performs the following operations:

1. Terraform formatting (`terraform fmt -check -recursive`).
2. Terraform initialization (`terraform init`).
3. Terraform validation (`terraform validate`).
4. Terraform planning (`terraform plan`).

The most recent verified Terraform plan reported no
infrastructure changes.

This automation helps identify formatting errors, invalid
configurations, and unintended infrastructure changes.

Infrastructure deployment remains manually controlled.
GitHub Actions does not run `terraform apply`.

[View GitHub Actions Workflow](.github/workflows/terraform.yml)

## Cost Management

Cost awareness is a core design consideration.

- AWS region restricted to `us-east-2`.
- No NAT Gateway or unnecessary networking resources deployed.
- One EC2 `t3.micro` instance with an 8 GB gp3 root volume.
- EC2 instance can be stopped when not in use.
- AWS monthly budget configured at $10, with actual and forecasted spending notifications.
- Budget notifications provide alerts only; they do not automatically stop AWS spending.
- Infrastructure changes reviewed before deployment.
- Terraform state and saved plans excluded from Git.

## Planned Development

The project follows an incremental roadmap focused on practical
AWS CloudOps and DevOps engineering.

### Completed Milestones

- [x] AWS network infrastructure deployment
- [x] EC2 compute infrastructure deployment
- [x] Secure instance access through Systems Manager
- [x] AWS CLI operational management using PowerShell
- [x] GitHub Actions Terraform CI automation
- [x] Infrastructure lifecycle protection
- [x] Customer-managed IAM policy implementation
- [x] IAM authorization troubleshooting and remediation
- [x] Automated IAM regression testing
- [x] Technical troubleshooting knowledge base

### Upcoming Milestones

- [ ] Implement GitLab CI/CD pipelines for Terraform
- [ ] Evaluate secure remote Terraform state management
- [ ] Further harden IAM permissions and network access controls
- [ ] Develop Python-based AWS operational automation
- [ ] Implement cost-conscious monitoring and alerting
- [ ] Expand operational and troubleshooting documentation

### Related Portfolio Projects

- [Linux Practice Lab](https://github.com/adaniel67/Linux-Practice-Lab)
- [Docker and Kubernetes Lab](https://github.com/adaniel67/Docker-Kubernetes-Lab)
- [AWS Skills Lab](https://github.com/adaniel67/AWS-Skills-Lab)
---

## Author

**adaniel67**

GitHub: [github.com/adaniel67](https://github.com/adaniel67)

## Deployed Infrastructure

The Terraform configuration provisions the following AWS resources in `us-east-2`:

- **VPC:** `10.0.0.0/16`
- **Public subnet:** `10.0.1.0/24`
- **Private subnet:** `10.0.2.0/24`
- **Internet Gateway** and public route table
- **Private route table** for the private subnet
- **Security group:** No inbound rules; outbound HTTPS (TCP 443) only
- **EC2 instance:** Amazon Linux 2023, `t3.micro`, with an 8 GB gp3 root volume
- **IAM role and instance profile:** Attached to EC2 for Systems Manager access

### Instance Management

The EC2 instance is managed through AWS Systems Manager
Session Manager. SSH access and inbound port 22 are not required.

The instance can be stopped when not in use and started again
when needed.

Terraform lifecycle configuration ignores changes to the
following attributes:

- `associate_public_ip_address`
- `ami`

These lifecycle settings help prevent unintended EC2 replacement
during routine operations or when a newer Amazon Linux AMI
becomes available.

AMI upgrades must therefore be planned and performed deliberately,
rather than occurring automatically during routine Terraform
deployments.

### Connecting to the EC2 Instance

The instance is accessed through AWS Systems Manager Session Manager. No SSH key or inbound SSH rule is required.

To connect:

1. Sign in to the AWS Management Console.
2. Set the AWS Region to **US East (Ohio) – `us-east-2`**.
3. Open **EC2 → Instances**.
4. Select `Personal-DevOps-Lab-EC2`.
5. Choose **Connect**.
6. Open the **Session Manager** tab.
7. Select **Connect**.

A browser-based terminal opens when the connection succeeds.

The instance must be running, and its Systems Manager status must be Online.

### Starting and Stopping the EC2 Instance with AWS CLI

The EC2 instance is managed from PowerShell using the AWS CLI.

**Start the instance:**

```powershell
aws ec2 start-instances --instance-ids i-01dfe8c2aafde46d4 --region us-east-2
```

**Stop the instance:**

```powershell
aws ec2 stop-instances --instance-ids i-01dfe8c2aafde46d4 --region us-east-2
```

**Verify the instance state:**

```powershell
aws ec2 describe-instances --instance-ids i-01dfe8c2aafde46d4 --region us-east-2 --query "Reservations[0].Instances[0].State.Name" --output text
```

The instance should be stopped when it is not required.
Always verify the instance state after performing a start
or stop operation.

Stopping an EC2 instance does not eliminate all potential
AWS resource costs. Associated persistent storage remains
provisioned.

## Screenshots

### GitHub Actions Validation

![Successful GitHub Actions Terraform validation](screenshots/github-actions-success.png)

### EC2 Instance

![EC2 instance summary](screenshots/ec2-instance.png)

### VPC Architecture

![AWS VPC resource map](screenshots/vpc-architecture.png)

## Troubleshooting Knowledge Base

This project maintains a technical knowledge base documenting
real-world engineering challenges, diagnostic techniques,
root cause analysis, remediation attempts, and verified solutions.

| Investigation | Technical Focus | Status |
|---|---|---|
| [001 - IAM AMI Ownership Restriction](troubleshooting/001-iam-ami-ownership-restriction.md) | IAM condition keys, AMI ownership, authorization failure analysis, and automated regression testing | Resolved for tested scenarios |

### Operational Automation

The project includes reusable PowerShell automation for validating
AWS IAM authorization behavior without provisioning infrastructure.

| Script | Purpose | Latest Test Results |
|---|---|---|
| [Test-IAMLaunchPolicy.ps1](scripts/Test-IAMLaunchPolicy.ps1) | Automated EC2 launch authorization regression testing | 9 of 9 passed |

These resources demonstrate practical troubleshooting, security
validation, automation, and technical documentation skills.

[Explore the Troubleshooting Knowledge Base](troubleshooting/README.md)
