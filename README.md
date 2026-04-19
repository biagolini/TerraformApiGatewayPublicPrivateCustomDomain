# Public and Private API Gateways with Clean Custom Domains on AWS

Proof-of-concept that deploys two AWS API Gateways (public + private) with MOCK integrations, custom domains with valid TLS, and DNS via Route 53. Both APIs respond to a clean `curl` command — no flags required.

## Architecture

![Architecture Diagram](docs/architecture.jpg)

## Quick Start

```bash
cd environments/demo
cp terraform.tfvars.example terraform.tfvars   # fill with your values
cp backend.hcl.example backend.hcl             # fill with your values

export AWS_PROFILE=your-aws-profile            # single place for AWS credentials
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
```

## AWS Authentication

This project uses the `AWS_PROFILE` environment variable for authentication. Set it once before running any Terraform command — both the S3 backend and the AWS provider will inherit it automatically.

```bash
export AWS_PROFILE=your-aws-profile
```

This avoids duplicating the profile in `backend.hcl` and `terraform.tfvars`.

## Testing

After deployment, both commands work with a clean `curl` (valid TLS, no extra flags):

```bash
# Public API — accessible from anywhere
curl https://pocapi.demo.corp.com/v1/health

# Private API — accessible only via VPN/VPC
curl https://pocapi.internal.demo.corp.com/v1/health
```

Both return `{"status": "ok"}`.

## Prerequisites

- AWS CLI configured with a named profile
- VPC with `enableDnsSupport` and `enableDnsHostnames` enabled
- Existing public Route 53 hosted zone
- Subnets in the VPC for the VPC Endpoint and ALB

## Project Structure

```
infrastructure/          # Terraform module (one file per AWS service)
environments/demo/       # Environment-specific config + module call
docs/                    # Detailed documentation
```

## Related Content

This project is part of an architecture study published on my [Medium](https://medium.com/@biagolini), where I share PoCs and articles on Architecture, AI, SRE, DevOps, Security, Serverless, Cloud Computing, AWS, and more.

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
.
