# AWS EC2 Web Server

[![validate](https://github.com/Sameern10/aws-ec2-web-server-terraform/actions/workflows/validate.yml/badge.svg)](https://github.com/Sameern10/aws-ec2-web-server-terraform/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Infrastructure as Code that launches an **Amazon Linux 2023 (kernel 6.1)** EC2 instance into an **existing VPC, subnet and security group**, and serves an interactive website with a live server dashboard through Apache HTTPD. No manual steps after `apply`.

## Screenshots

### Home page with live clock
![Home page](docs/hero.png)

### Live server dashboard
![Live server dashboard](docs/dashboard.png)

### Interactive tools
![Task list and subnet calculator](docs/tools.png)

### Dark mode
![Dark theme](docs/dark-mode.png)

### Deployment output
![terraform apply output](docs/apply-output.png)

## Architecture

```mermaid
flowchart LR
    user["Browser"] -->|"HTTP :80"| igw["Internet Gateway"]
    subgraph vpc["Existing VPC"]
        igw --> sg["Security group"]
        subgraph subnet["Public subnet"]
            sg --> ec2["EC2: Amazon Linux 2023<br/>Apache HTTPD"]
        end
    end
    ssm["SSM public parameter<br/>latest AL2023 AMI"] -.->|"AMI lookup"| ec2
```

## Features

- Always uses the latest Amazon Linux 2023 (kernel 6.1) AMI through the public SSM parameter, so no hardcoded AMI IDs
- Deploys into your own VPC, subnet and security group, with input validation on the IDs
- Verifies that the subnet belongs to the VPC before creating anything
- A multi-section website deployed at first boot from the `website/` folder (HTML, CSS and JavaScript), with light and dark themes
- **Live server dashboard** with real data from the instance: instance ID, type, Availability Zone, CPU load, memory, disk and uptime, refreshed every 5 seconds
- **Response-time widget** that measures real requests to `/health.html`
- **Interactive tools:** a task list saved in the browser and a VPC subnet calculator (network, broadcast, range and AWS usable IPs)
- Custom 404 page and a `/health.html` endpoint
- Security defaults: IMDSv2 enforced, encrypted gp3 root volume
- Formatting and validation checked on every push by GitHub Actions

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.3 or newer
- An AWS account and credentials configured (`aws configure` or environment variables)
- An existing VPC with a **public subnet** (route to an Internet Gateway)
- An existing security group that allows inbound **TCP 80** (and TCP 22 only if you need SSH)

## Quick start

```bash
git clone https://github.com/Sameern10/aws-ec2-web-server-terraform.git
cd aws-ec2-web-server-terraform

cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your vpc_id, subnet_id and security_group_id

terraform init
terraform plan
terraform apply
```

Open the `website_url` output in your browser. Allow 1 to 2 minutes after the instance starts for the boot script to finish.

## Configuration

| Variable | Description | Default | Required |
|---|---|---|---|
| `vpc_id` | Existing VPC ID | none | yes |
| `subnet_id` | Public subnet ID in that VPC | none | yes |
| `security_group_id` | Security group ID in that VPC | none | yes |
| `region` | AWS region | `ap-south-1` | no |
| `instance_type` | EC2 instance type | `t3.micro` | no |
| `instance_name` | `Name` tag of the instance | `web-server` | no |
| `project_name` | `Project` tag on all resources | `aws-ec2-web-server` | no |
| `key_name` | EC2 key pair for SSH (null disables) | `null` | no |

## Outputs

| Output | Description |
|---|---|
| `instance_id` | ID of the EC2 instance |
| `public_ip` | Public IP of the web server |
| `website_url` | URL of the deployed website |

## Project structure

```
.
├── main.tf                    # EC2 instance
├── data.tf                    # AMI lookup and subnet check
├── variables.tf               # Inputs with validation
├── outputs.tf                 # Instance ID, public IP, website URL
├── providers.tf               # AWS provider and default tags
├── user_data.sh.tpl           # Boot script: installs Apache, deploys the site, starts the stats service
├── website/
│   ├── index.html             # Page structure
│   ├── css/style.css          # Styles, light and dark theme
│   └── js/app.js              # Dashboard, ping, task list, subnet calculator
├── terraform.tfvars.example   # Sample values
└── .github/workflows/         # fmt, validate and syntax checks
```

## How the website works

The page is static HTML, CSS and JavaScript served by Apache. Terraform injects the three website files into the boot script, so the whole site is rebuilt on every new instance. A small systemd service writes `stats.json` every 5 seconds, and the instance details in `info.json` are read once at boot from the EC2 metadata service (IMDSv2). The page fetches both files to draw the live dashboard. The task list and theme are stored in your browser only, and the contact form is a demo that does not send data anywhere.

## Troubleshooting

| Problem | Likely cause |
|---|---|
| Page does not load | Security group is missing inbound TCP 80 |
| No public IP, or timeouts | Subnet is not public (no route to an Internet Gateway) |
| Page loads but looks unfinished | Boot script still running, wait a minute and refresh |
| Anything else | SSH in and read `/var/log/cloud-init-output.log` |

## Security notes

- Never open SSH (port 22) to `0.0.0.0/0`. Restrict it to your own IP.
- Do not commit `terraform.tfvars` or state files. The `.gitignore` already excludes them.
- This demo serves plain HTTP. For production, put the instance behind an Application Load Balancer with an ACM certificate.

## Cost and cleanup

A `t3.micro` instance is inexpensive, but it is not free forever. Remove everything when you are done:

```bash
terraform destroy
```

## Possible improvements

- Application Load Balancer with HTTPS (ACM) in front of an Auto Scaling group
- Remote state in S3 with DynamoDB locking
- Route 53 record for a custom domain
- CloudWatch alarms for instance health

## License

[MIT](LICENSE)
