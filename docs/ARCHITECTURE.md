# Architecture Documentation

## Overview

This DevSecOps pipeline implements a secure, scalable architecture with security controls at every layer.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                          Development Phase                           │
├─────────────────────────────────────────────────────────────────────┤
│  Developer Workstation                                              │
│  ├── Pre-commit Hooks (Gitleaks, detect-secrets)                   │
│  ├── Local SAST (Semgrep)                                          │
│  └── Code Quality Checks                                            │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────────┐
│                         CI/CD Pipeline                               │
├─────────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌──────────────┐  ┌──────────────────┐          │
│  │   Secrets   │→ │     SAST     │→ │   Dependency     │          │
│  │  Scanning   │  │   Analysis   │  │    Scanning      │          │
│  └─────────────┘  └──────────────┘  └──────────────────┘          │
│         ↓                 ↓                    ↓                     │
│  ┌─────────────┐  ┌──────────────┐  ┌──────────────────┐          │
│  │    Build    │→ │  Container   │→ │       IaC        │          │
│  │   & Test    │  │   Scanning   │  │     Security     │          │
│  └─────────────┘  └──────────────┘  └──────────────────┘          │
│         ↓                 ↓                    ↓                     │
│  ┌─────────────┐  ┌──────────────┐  ┌──────────────────┐          │
│  │ Compliance  │→ │    Deploy    │→ │      DAST        │          │
│  │   Gates     │  │              │  │    Scanning      │          │
│  └─────────────┘  └──────────────┘  └──────────────────┘          │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────────┐
│                      Infrastructure Layer                            │
├─────────────────────────────────────────────────────────────────────┤
│  AWS Cloud                                                           │
│  ├── VPC (Isolated Network)                                         │
│  │   ├── Public Subnets (NAT Gateway, Load Balancer)              │
│  │   └── Private Subnets (EKS Nodes, Applications)                │
│  ├── EKS Cluster (Kubernetes 1.28+)                                │
│  │   ├── Control Plane (Managed by AWS)                           │
│  │   └── Node Groups (Auto-scaling)                               │
│  ├── Security Services                                              │
│  │   ├── KMS (Encryption)                                          │
│  │   ├── GuardDuty (Threat Detection)                             │
│  │   ├── WAF (Web Application Firewall)                           │
│  │   └── CloudTrail (Audit Logging)                               │
│  └── Monitoring                                                      │
│      ├── CloudWatch (Logs & Metrics)                               │
│      └── VPC Flow Logs                                             │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────────┐
│                     Kubernetes Security Layer                        │
├─────────────────────────────────────────────────────────────────────┤
│  ├── Pod Security Standards (Restricted)                           │
│  ├── Network Policies (Zero-Trust)                                 │
│  ├── RBAC (Least Privilege)                                        │
│  ├── Kyverno (Policy Enforcement)                                  │
│  ├── Falco (Runtime Security)                                      │
│  ├── Trivy Operator (Continuous Scanning)                         │
│  └── Service Mesh (Optional - Istio/Linkerd)                      │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────────┐
│                      Application Layer                               │
├─────────────────────────────────────────────────────────────────────┤
│  ├── Pods (Non-root, Read-only FS)                                 │
│  ├── Services (ClusterIP)                                          │
│  ├── Ingress (TLS, WAF)                                            │
│  └── ConfigMaps/Secrets (Encrypted)                                │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────────┐
│                      Monitoring & Response                           │
├─────────────────────────────────────────────────────────────────────┤
│  ├── Prometheus (Metrics Collection)                               │
│  ├── Grafana (Visualization)                                       │
│  ├── Falco (Security Events)                                       │
│  ├── CloudWatch (Centralized Logging)                             │
│  └── Alerting (PagerDuty, Slack)                                  │
└─────────────────────────────────────────────────────────────────────┘
```

## Component Details

### 1. CI/CD Pipeline

#### GitHub Actions / GitLab CI
- **Workflow Orchestration**: Manages pipeline stages
- **Parallel Execution**: Runs security scans concurrently
- **Artifact Management**: Stores reports and images
- **Secret Management**: GitHub Secrets / GitLab Variables

#### Key Stages
1. Secret Scanning (Gitleaks, TruffleHog)
2. SAST (Semgrep, CodeQL, SonarQube)
3. Dependency Scanning (OWASP Dependency-Check, Trivy)
4. Build & Test
5. Container Scanning (Trivy, Grype)
6. IaC Security (tfsec, Checkov, Terrascan)
7. Compliance Gates (OPA, Kyverno)
8. Deploy to Kubernetes
9. DAST (OWASP ZAP)
10. Security Reporting

### 2. Infrastructure

#### AWS VPC
- **CIDR**: 10.0.0.0/16
- **Public Subnets**: 10.0.101.0/24, 10.0.102.0/24, 10.0.103.0/24
- **Private Subnets**: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
- **Availability Zones**: 3 AZs for high availability
- **NAT Gateways**: One per AZ
- **VPC Flow Logs**: Enabled for all traffic

#### EKS Cluster
- **Version**: 1.28
- **Control Plane**: Fully managed by AWS
- **Node Groups**: Auto-scaling groups in private subnets
- **Encryption**: Secrets encrypted with KMS
- **Logging**: All control plane logs enabled
- **Authentication**: AWS IAM + RBAC

#### Security Services

**AWS KMS**
- Key rotation enabled
- Separate keys for different purposes
- CloudHSM integration available

**AWS GuardDuty**
- Threat detection for AWS accounts
- Kubernetes audit log monitoring
- S3 protection
- Malware scanning

**AWS WAF**
- Rate limiting
- Managed rule sets (OWASP, Bad Inputs)
- Custom rules for application
- Geo-blocking capabilities

**CloudTrail**
- All API calls logged
- Log file integrity validation
- Multi-region trail
- S3 bucket with versioning

### 3. Kubernetes Security

#### Pod Security Standards
```yaml
# Applied to all namespaces
pod-security.kubernetes.io/enforce: restricted
pod-security.kubernetes.io/audit: restricted
pod-security.kubernetes.io/warn: restricted
```

**Restrictions:**
- No privileged containers
- No host network/PID/IPC
- Read-only root filesystem
- Non-root user required
- Capabilities dropped
- Seccomp/AppArmor required

#### Network Policies
```yaml
# Default deny-all
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
```

**Allow rules:**
- DNS resolution
- Ingress from load balancer
- Egress to external APIs (HTTPS)
- Inter-pod communication (same app)

#### RBAC Model

**Roles:**
- `developer-readonly`: View pods, logs, deployments
- `developer`: Limited deployment permissions
- `devops-admin`: Full namespace admin
- `security-auditor`: Security resource viewing
- `cicd-deployer`: Automated deployment

**Principle of Least Privilege:**
- Service accounts have minimal permissions
- No cluster-admin in production
- Regular access reviews

### 4. Security Tools

#### Static Analysis
- **Semgrep**: Custom rules for security patterns
- **CodeQL**: Deep code analysis
- **SonarQube**: Code quality and security
- **Bandit**: Python-specific security

#### Dynamic Analysis
- **OWASP ZAP**: Web application scanning
- **Baseline scans**: Fast, on every deploy
- **Full scans**: Comprehensive, scheduled

#### Container Security
- **Trivy**: Multi-layer vulnerability scanning
- **Grype**: Additional CVE detection
- **Syft**: SBOM generation
- **Cosign**: Image signing and verification

#### Runtime Security
- **Falco**: Behavioral monitoring
- **Kyverno**: Policy enforcement
- **Trivy Operator**: Continuous vulnerability scanning

### 5. Data Flow

#### Secure Communication
```
Developer → Git (TLS) → GitHub/GitLab (TLS)
                              ↓
                         CI/CD (Secure)
                              ↓
                    Container Registry (TLS)
                              ↓
                         EKS (mTLS)
                              ↓
                      Application (TLS)
```

**Encryption in Transit:**
- TLS 1.3 for all external communication
- mTLS for service-to-service
- VPN for administrative access

**Encryption at Rest:**
- EBS volumes encrypted (KMS)
- S3 buckets encrypted
- Secrets encrypted in etcd
- Database encryption enabled

### 6. Monitoring & Alerting

#### Metrics Collection
```
Kubernetes Pods → Prometheus → Grafana
                     ↓
              AlertManager → PagerDuty/Slack
```

**Key Metrics:**
- Security events (Falco)
- Vulnerability counts
- Policy violations
- Failed authentication attempts
- Resource utilization
- Error rates

#### Logging
```
Pods → Fluent Bit → CloudWatch → Splunk/ELK
EKS Control Plane → CloudWatch
AWS Services → CloudTrail → S3
VPC → Flow Logs → CloudWatch
```

**Log Retention:**
- Application logs: 30 days
- Audit logs: 7 years
- Security logs: 1 year
- Debug logs: 7 days

### 7. Disaster Recovery

#### Backup Strategy
- **Kubernetes State**: Velero backups (daily)
- **Persistent Data**: EBS snapshots (hourly)
- **Terraform State**: S3 versioning + replication
- **Secrets**: AWS Secrets Manager backup

#### Recovery Objectives
- **RTO** (Recovery Time Objective): 4 hours
- **RPO** (Recovery Point Objective): 1 hour

#### High Availability
- Multi-AZ deployment
- Auto-scaling enabled
- Health checks configured
- Circuit breakers implemented

### 8. Compliance

#### CIS Benchmarks
- Kubernetes hardening
- Docker security
- AWS security best practices

#### Automation
- Policy as Code (OPA, Kyverno)
- Automated compliance checks
- Continuous monitoring
- Evidence collection

## Security Boundaries

### 1. Network Boundaries
- **Internet ↔ AWS WAF**: DDoS protection, rate limiting
- **WAF ↔ Load Balancer**: TLS termination
- **Load Balancer ↔ Ingress**: TLS re-encryption
- **Ingress ↔ Service**: ClusterIP, no external access
- **Service ↔ Pod**: Network policies

### 2. Trust Boundaries
- **Untrusted**: Internet traffic
- **Semi-trusted**: Authenticated users
- **Trusted**: Internal services with mTLS
- **Highly trusted**: Control plane, admin access

### 3. Data Classification
- **Public**: Marketing content
- **Internal**: Application code
- **Confidential**: User data, credentials
- **Restricted**: PII, payment info

## Scalability

### Horizontal Scaling
- Kubernetes HPA (CPU/Memory based)
- Custom metrics scaling
- Cluster autoscaler

### Vertical Scaling
- Resource limits defined
- Automatic pod resizing
- Node instance types

## Performance Considerations

### Security vs Performance
- Scanning parallelized
- Caching enabled (Trivy, dependencies)
- Incremental scans where possible
- Optimized Docker builds

### Monitoring Overhead
- Lightweight agents (Falco eBPF)
- Metrics sampling
- Log aggregation

## Future Enhancements

1. **Service Mesh**: Istio/Linkerd for mTLS
2. **Zero Trust**: Workload identity
3. **SIEM Integration**: Centralized security events
4. **Automated Remediation**: Self-healing
5. **Chaos Engineering**: Security chaos testing
6. **AI/ML**: Anomaly detection
7. **Binary Authorization**: Admission control
8. **Confidential Computing**: Encrypted execution

## References

- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [Kubernetes Security](https://kubernetes.io/docs/concepts/security/)
- [NIST Cybersecurity Framework](https://www.nist.gov/cyberframework)
- [OWASP DevSecOps Guideline](https://owasp.org/www-project-devsecops-guideline/)
