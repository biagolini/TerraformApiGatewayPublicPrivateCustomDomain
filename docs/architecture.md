# Architecture and Design

## Problem

A client runs containerized workloads on ECS that call API Gateway endpoints over the public internet. Some of those routes need to remain public, but others must be restricted to internal traffic only. The client has limited technical expertise, so the solution must be transparent at the application layer — a simple `curl` or HTTP call to a domain name, with no special headers, flags, or SDK configuration.

## Proposed Solution

Deploy two separate API Gateways under the same project:

- A **public** API Gateway (REGIONAL) for routes that should be internet-facing.
- A **private** API Gateway (PRIVATE) for routes that should only be reachable from within the VPC.

Each API gets its own custom domain with a valid TLS certificate. From the caller's perspective, the only difference is the domain name:

```
curl https://api.corp.com/v1/health              # public route
curl https://api.internal.corp.com/v1/health      # private route (VPC only)
```

This proof-of-concept validates the architecture using the `demo` environment before rolling it out to production.

## How It Works

### Public API

The public API uses a standard API Gateway REGIONAL endpoint with a Custom Domain Name.

1. The client sends an HTTPS request to `pocapi.demo.corp.com`.
2. Route 53 resolves the domain to the API Gateway Custom Domain endpoint.
3. API Gateway terminates TLS using an ACM certificate that covers the custom domain.
4. The request is routed to the correct stage and returns the response.

There is nothing unusual about this flow. It is the standard way to expose an API Gateway with a friendly domain name.

### Private API

The private API is more involved because AWS API Gateway PRIVATE endpoints are not directly accessible from outside the VPC. The architecture uses three components working together:

1. **Internal ALB** — An Application Load Balancer marked as `internal = true`. It sits inside the VPC and is only reachable from networks that have connectivity to the VPC (e.g., via VPN peering). The ALB holds the ACM certificate and terminates TLS, so the client gets a valid certificate for `pocapi.internal.demo.corp.com`.

2. **VPC Endpoint** — An interface endpoint for the `execute-api` service. It creates ENIs (Elastic Network Interfaces) with private IPs inside the VPC subnets. The ALB target group points to these IPs. When the ALB receives a request, it forwards it to the VPC Endpoint over HTTPS on port 443.

3. **Private Custom Domain Name** — A relatively new API Gateway feature that allows a PRIVATE API to recognize requests arriving with a custom Host header. Without this, the API Gateway would reject any request whose Host header does not match `<api-id>.execute-api.<region>.amazonaws.com`. The Private Custom Domain Name, combined with a Domain Name Access Association that links it to the VPC Endpoint, tells the API Gateway to accept and route requests for `pocapi.internal.demo.corp.com`.

The full request flow:

```
VPN Client
  --> DNS resolves pocapi.internal.demo.corp.com to a private IP (ALB)
  --> Internal ALB terminates TLS (ACM certificate)
  --> ALB forwards to VPC Endpoint ENI IPs (port 443)
  --> API Gateway recognizes the Host via Private Custom Domain Name
  --> Request is routed to the correct stage
  --> Response is returned
```

The DNS record for the private domain is a public Route 53 A record (alias to the ALB). It resolves to a private IP address. Anyone on the internet can resolve the DNS name, but only clients with network connectivity to the VPC can reach the IP. This is a common and accepted pattern — the security boundary is the network, not the DNS.

### TLS Certificate

A single ACM certificate covers both domains using Subject Alternative Names (SANs):

- `pocapi.demo.corp.com` (primary)
- `pocapi.internal.demo.corp.com` (SAN)

The certificate is validated via DNS using CNAME records in the public Route 53 hosted zone `demo.corp.com`. This works for the internal domain because `pocapi.internal.demo.corp.com` is a subdomain of `demo.corp.com`, so the validation record can be placed in the same zone.

The certificate is used in two places:

- The API Gateway Custom Domain Name (public API).
- The ALB HTTPS listener (private API).

### Why Not Just Use the VPC Endpoint Directly?

The VPC Endpoint for `execute-api` serves a TLS certificate for `*.execute-api.<region>.amazonaws.com`, not for custom domain names. If a client connects directly to the VPC Endpoint using a custom domain, the TLS handshake fails because the certificate does not match the requested hostname. The ALB solves this by terminating TLS with the correct certificate before forwarding to the VPC Endpoint.

## Infrastructure Components

| Component | Purpose |
|---|---|
| API Gateway (REGIONAL) | Public API, internet-facing |
| API Gateway (PRIVATE) | Private API, VPC-only access |
| API Gateway Custom Domain (REGIONAL) | Maps `pocapi.demo.corp.com` to the public API with valid TLS |
| API Gateway Custom Domain (PRIVATE) | Maps `pocapi.internal.demo.corp.com` Host header to the private API |
| Domain Name Access Association | Links the Private Custom Domain to the VPC Endpoint |
| ACM Certificate | Single cert covering both domains (DNS-validated) |
| VPC Endpoint (Interface) | Private network path to the API Gateway service |
| Internal ALB | TLS termination for the private domain, forwards to VPC Endpoint IPs |
| Route 53 Records | A records aliasing to API Gateway (public) and ALB (private) |
| Security Groups | Control HTTPS (443) access to the VPC Endpoint and ALB |

## Project Structure

```
infrastructure/              Terraform module — one file per AWS service
  aws_acm.tf                 ACM certificate and DNS validation
  aws_alb.tf                 Internal ALB, target group, listener
  aws_api_gateway.tf         Both API Gateways, custom domains, mappings
  aws_route53.tf             DNS records for public and private domains
  aws_vpc.tf                 VPC Endpoint and its security group
  locals.tf                  Shared local values
  variables.tf               Module input variables
  outputs.tf                 Module outputs

environments/demo/            Environment-specific configuration
  main.tf                    Module call, variables, outputs
  config.tf                  Provider and backend configuration
  terraform.tfvars.example   Example variable values (committed)
  backend.hcl.example        Example backend config (committed)
```

Sensitive files (`terraform.tfvars`, `backend.hcl`) are gitignored. Only `.example` files are committed.

## Prerequisites

- An existing VPC with `enableDnsSupport` and `enableDnsHostnames` enabled.
- An existing public Route 53 hosted zone (e.g., `demo.corp.com`).
- At least two subnets in different availability zones for the VPC Endpoint and ALB.
- Network connectivity from the caller to the VPC private subnets (e.g., VPN with VPC peering).

## Extending to Production

This PoC uses MOCK integrations that return a static `{"status": "ok"}` response. To move toward production:

- Replace `MOCK` integrations with `AWS_PROXY` pointing to Lambda functions or HTTP backends.
- Add authentication (Cognito, Lambda authorizer, or API keys).
- Restrict `vpce_allowed_cidrs` to specific CIDR blocks instead of `0.0.0.0/0`.
- Create a separate environment directory (e.g., `environments/prd/`) with production-specific values.
