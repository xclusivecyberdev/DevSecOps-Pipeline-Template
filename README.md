# DevSecOps Pipeline Template

A comprehensive, production-ready DevSecOps pipeline template with security integrated at every stage of the software development lifecycle.

## Features

### Security at Every Stage

- **Pre-commit Hooks**: Secret scanning with Gitleaks and detect-secrets
- **SAST**: Static Application Security Testing with CodeQL, Semgrep, and SonarQube
- **DAST**: Dynamic Application Security Testing with OWASP ZAP
- **Dependency Scanning**: OWASP Dependency-Check, Trivy, Snyk
- **Container Scanning**: Trivy, Grype, and Syft SBOM generation
- **IaC Security**: tfsec, Checkov, Terrascan, and KICS
- **Runtime Security**: Falco for threat detection
- **Policy Enforcement**: Kyverno and OPA/Conftest
- **Compliance**: Automated compliance gates and security policies

### Infrastructure

- **Kubernetes**: Secure cluster deployment with Pod Security Standards
- **Terraform**: Infrastructure as Code with security best practices
- **Ansible**: Configuration management and security hardening
- **Network Policies**: Zero-trust network segmentation
- **RBAC**: Role-based access control configurations

## Quick Start

### Prerequisites

- Docker (20.10+)
- Kubernetes (1.28+)
- Terraform (1.6+)
- Ansible (2.15+)
- Python 3.11+
- Node.js 18+
- Pre-commit

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/devsecops-pipeline-template.git
   cd devsecops-pipeline-template
   ```

2. **Install pre-commit hooks**
   ```bash
   pip install pre-commit
   pre-commit install
   ```

3. **Initialize Terraform**
   ```bash
   cd terraform
   terraform init
   terraform plan
   ```

4. **Deploy infrastructure**
   ```bash
   terraform apply
   ```

5. **Configure Kubernetes**
   ```bash
   kubectl apply -f kubernetes/base/
   kubectl apply -f kubernetes/policies/
   ```

## Pipeline Stages

### 1. Secret Scanning

Automatically scans code for hardcoded secrets before commits and in CI/CD.

```bash
# Run locally
npm run security:secrets

# Pre-commit hook runs automatically
git commit -m "feat: add new feature"
```

**Tools**: Gitleaks, detect-secrets, TruffleHog

### 2. SAST (Static Application Security Testing)

Analyzes source code for security vulnerabilities without executing it.

```bash
# Run locally
npm run security:sast

# CodeQL analysis
codeql database create --language=javascript
```

**Tools**: Semgrep, CodeQL, SonarQube, Bandit (Python)

### 3. Dependency Vulnerability Scanning

Identifies known vulnerabilities in project dependencies.

```bash
# Run OWASP Dependency Check
./scripts/security/dependency-check.sh

# Or via npm
npm run security:dependencies
```

**Tools**: OWASP Dependency-Check, Trivy, Snyk, Dependabot

### 4. Build & Test

Builds container images with security best practices.

```bash
# Build Docker image
docker build -t myapp:latest .

# Run tests
npm test
```

### 5. Container Image Scanning

Scans container images for vulnerabilities and misconfigurations.

```bash
# Scan with Trivy and Grype
./scripts/security/container-scan.sh myapp:latest

# Generate SBOM
syft myapp:latest -o spdx-json
```

**Tools**: Trivy, Grype, Snyk Container, Syft

### 6. Infrastructure as Code Security

Validates Terraform and Kubernetes manifests for security issues.

```bash
# Scan IaC
./scripts/security/iac-scan.sh terraform

# Or individual tools
tfsec terraform/
checkov -d terraform/
terrascan scan -i terraform -d terraform/
```

**Tools**: tfsec, Checkov, Terrascan, KICS

### 7. Compliance & Policy Validation

Enforces security policies using OPA and Kyverno.

```bash
# Test Kubernetes manifests against policies
conftest test kubernetes/ --policy config/policies/

# Apply Kyverno policies
kubectl apply -f kubernetes/policies/kyverno-policies.yaml
```

**Tools**: OPA/Conftest, Kyverno

### 8. Deployment

Deploys to Kubernetes with security configurations.

```bash
# Using Ansible
ansible-playbook -i ansible/inventory/production.ini \
  ansible/playbooks/deploy-app.yml

# Or kubectl
kubectl apply -f kubernetes/base/
```

### 9. DAST (Dynamic Application Security Testing)

Tests running applications for vulnerabilities.

```bash
# Run OWASP ZAP scan
./scripts/security/run-dast.sh https://app.example.com
```

**Tools**: OWASP ZAP

### 10. Runtime Security Monitoring

Monitors running containers for suspicious behavior.

**Tools**: Falco, Trivy Operator, AWS GuardDuty

## CI/CD Pipelines

### GitHub Actions

The pipeline is defined in `.github/workflows/devsecops-pipeline.yml`:

```bash
# Triggers on push and PR
git push origin main
```

**Stages**:
1. Secret scanning
2. SAST analysis
3. Dependency scanning
4. Build & test
5. Container scanning
6. IaC security
7. Compliance gates
8. Deploy
9. DAST
10. Security reporting

### GitLab CI/CD

The pipeline is defined in `.gitlab-ci.yml`:

```bash
# Triggers automatically
git push origin main
```

## Security Tools Configuration

### Pre-commit Hooks

Configured in `.pre-commit-config.yaml`:
- Gitleaks (secret scanning)
- detect-secrets
- Terraform fmt/validate
- tfsec, Checkov
- Bandit (Python)
- yamllint
- Hadolint (Dockerfile)
- ShellCheck

### SAST Tools

**Semgrep**: Custom rules in `config/semgrep-rules.yml`
```bash
semgrep --config=config/semgrep-rules.yml .
```

**SonarQube**: Configuration in `sonar-project.properties`
```bash
sonar-scanner
```

**CodeQL**: GitHub Actions workflow in `.github/workflows/codeql-analysis.yml`

### Container Security

**Trivy**: Ignore file `.trivyignore`
```bash
trivy image --severity HIGH,CRITICAL myapp:latest
```

**Grype**: Configuration in `.grype.yaml`
```bash
grype myapp:latest
```

### IaC Security

**tfsec**: Configuration in `.tflint.hcl`
```bash
tfsec terraform/
```

**Checkov**: Built-in policies
```bash
checkov -d terraform/
```

## Kubernetes Security

### Pod Security Standards

Applied via namespace labels:
```yaml
pod-security.kubernetes.io/enforce: restricted
pod-security.kubernetes.io/audit: restricted
pod-security.kubernetes.io/warn: restricted
```

### Network Policies

Default deny-all with explicit allow rules:
- DNS resolution allowed
- Ingress from ingress controller
- Egress to external APIs (HTTPS)

### RBAC

Pre-configured roles:
- `developer-readonly`: Read-only access
- `developer`: Limited write access
- `devops-admin`: Full access
- `security-auditor`: Security audit access
- `cicd-deployer`: CI/CD deployment access

### Runtime Security

**Falco**: Runtime threat detection
```bash
kubectl logs -n falco-system -l app.kubernetes.io/name=falco
```

**Kyverno**: Policy enforcement
```bash
kubectl get clusterpolicy
kubectl describe clusterpolicy require-run-as-nonroot
```

## Directory Structure

```
.
├── .github/
│   ├── workflows/          # GitHub Actions workflows
│   ├── codeql/            # CodeQL configuration
│   └── dependabot.yml     # Dependabot config
├── .gitlab-ci.yml         # GitLab CI/CD pipeline
├── ansible/
│   ├── playbooks/         # Ansible playbooks
│   ├── roles/             # Ansible roles
│   └── inventory/         # Inventory files
├── config/
│   ├── policies/          # OPA/Conftest policies
│   ├── semgrep-rules.yml  # Semgrep custom rules
│   ├── zap-config.yml     # OWASP ZAP config
│   └── zap-rules.tsv      # ZAP rules
├── docs/                  # Documentation
├── kubernetes/
│   ├── base/             # Base Kubernetes manifests
│   ├── overlays/         # Kustomize overlays
│   └── policies/         # Security policies
├── scripts/
│   ├── security/         # Security scanning scripts
│   └── deployment/       # Deployment scripts
├── terraform/
│   ├── modules/          # Terraform modules
│   │   ├── eks/         # EKS cluster
│   │   ├── networking/  # VPC and networking
│   │   └── security/    # Security tools
│   ├── environments/     # Environment configs
│   ├── main.tf          # Main Terraform config
│   └── variables.tf     # Variables
├── tests/
│   ├── integration/     # Integration tests
│   └── security/        # Security tests
├── .pre-commit-config.yaml
├── Dockerfile           # Secure Dockerfile
├── package.json
└── README.md
```

## Environment Variables

Required environment variables for CI/CD:

```bash
# GitHub Actions Secrets
SONAR_TOKEN              # SonarQube token
SNYK_TOKEN              # Snyk API token
KUBECONFIG              # Kubernetes config (base64)
AWS_ACCESS_KEY_ID       # AWS credentials
AWS_SECRET_ACCESS_KEY   # AWS secret

# Optional
SLACK_WEBHOOK_URL       # Slack notifications
GITLEAKS_LICENSE        # Gitleaks Pro license
```

## Security Best Practices

### Container Security
- Use minimal base images (Alpine, Distroless)
- Run as non-root user
- Use read-only root filesystem
- Drop all capabilities
- Scan images before deployment
- Sign images with Cosign

### Kubernetes Security
- Enable Pod Security Standards
- Implement Network Policies
- Use RBAC with least privilege
- Disable service account token auto-mounting
- Use secrets encryption at rest
- Enable audit logging

### Infrastructure Security
- Enable VPC Flow Logs
- Use encrypted EBS volumes
- Implement IMDSv2 for EC2
- Enable GuardDuty
- Use AWS WAF for web applications
- Rotate credentials regularly

## Compliance

This template helps achieve compliance with:
- **CIS Benchmarks**: Kubernetes, Docker, Cloud Provider
- **PCI DSS**: Payment Card Industry Data Security Standard
- **SOC 2**: Service Organization Control 2
- **HIPAA**: Health Insurance Portability and Accountability Act
- **GDPR**: General Data Protection Regulation

## Troubleshooting

### Pre-commit hooks failing
```bash
# Update pre-commit hooks
pre-commit autoupdate

# Run manually
pre-commit run --all-files
```

### Container scan false positives
Add to `.trivyignore`:
```
CVE-2023-12345  # Reason for ignoring
```

### Terraform plan failures
```bash
# Validate configuration
terraform validate

# Check formatting
terraform fmt -check -recursive
```

### Kubernetes pod not starting
```bash
# Check pod status
kubectl describe pod <pod-name>

# Check logs
kubectl logs <pod-name>

# Check security policies
kubectl get psp
kubectl get networkpolicy
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Run pre-commit hooks
4. Submit a pull request

All contributions must pass security scans.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Support

- Documentation: [docs/](docs/)
- Issues: GitHub Issues
- Security: See [SECURITY.md](SECURITY.md)

## Acknowledgments

This template uses the following open-source security tools:
- OWASP ZAP
- Trivy (Aqua Security)
- Falco (CNCF)
- Kyverno (CNCF)
- Gitleaks
- Semgrep
- And many more...

## References

- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [CIS Kubernetes Benchmark](https://www.cisecurity.org/benchmark/kubernetes)
- [NSA Kubernetes Hardening Guide](https://media.defense.gov/2022/Aug/29/2003066362/-1/-1/0/CTR_KUBERNETES_HARDENING_GUIDANCE_1.2_20220829.PDF)
- [Kubernetes Security Best Practices](https://kubernetes.io/docs/concepts/security/)

---

**Built with security in mind from day one.**
