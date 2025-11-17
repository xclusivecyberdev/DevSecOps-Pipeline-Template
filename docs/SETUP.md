# Setup Guide

Complete setup instructions for the DevSecOps pipeline template.

## Prerequisites

### Required Tools

Install the following tools before proceeding:

```bash
# Docker
curl -fsSL https://get.docker.com | sh
docker --version  # Should be 20.10+

# Kubernetes CLI
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client

# Terraform
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/
terraform version

# Ansible
pip install ansible
ansible --version

# Python 3.11+
python3 --version

# Node.js 18+
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs
node --version

# Pre-commit
pip install pre-commit
pre-commit --version

# AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
aws --version

# Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
helm version
```

### AWS Account Setup

1. **Create AWS Account**
   - Sign up at https://aws.amazon.com
   - Enable MFA on root account
   - Create IAM user with admin permissions

2. **Configure AWS CLI**
   ```bash
   aws configure
   # AWS Access Key ID: YOUR_ACCESS_KEY
   # AWS Secret Access Key: YOUR_SECRET_KEY
   # Default region: us-east-1
   # Default output format: json
   ```

3. **Create S3 Bucket for Terraform State**
   ```bash
   aws s3 mb s3://devsecops-terraform-state
   aws s3api put-bucket-versioning \
     --bucket devsecops-terraform-state \
     --versioning-configuration Status=Enabled

   # Enable encryption
   aws s3api put-bucket-encryption \
     --bucket devsecops-terraform-state \
     --server-side-encryption-configuration '{
       "Rules": [{
         "ApplyServerSideEncryptionByDefault": {
           "SSEAlgorithm": "AES256"
         }
       }]
     }'
   ```

4. **Create DynamoDB Table for State Locking**
   ```bash
   aws dynamodb create-table \
     --table-name terraform-state-lock \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST
   ```

## Step-by-Step Setup

### 1. Clone and Configure Repository

```bash
# Clone repository
git clone https://github.com/yourusername/devsecops-pipeline-template.git
cd devsecops-pipeline-template

# Install dependencies
npm install

# Install pre-commit hooks
pre-commit install
```

### 2. Configure Pre-commit Hooks

```bash
# Test pre-commit hooks
pre-commit run --all-files

# Update hooks
pre-commit autoupdate
```

### 3. Configure Environment Variables

Create `.env` file (DO NOT commit this):

```bash
# AWS Configuration
export AWS_REGION=us-east-1
export AWS_ACCOUNT_ID=123456789012

# Terraform
export TF_VAR_environment=dev
export TF_VAR_project_name=devsecops

# SonarQube
export SONAR_TOKEN=your_sonar_token
export SONAR_HOST_URL=https://sonarcloud.io

# Snyk
export SNYK_TOKEN=your_snyk_token

# Slack (optional)
export SLACK_WEBHOOK_URL=https://hooks.slack.com/services/XXX
```

Load environment:
```bash
source .env
```

### 4. Deploy Infrastructure with Terraform

```bash
cd terraform

# Initialize Terraform
terraform init

# Review the plan
terraform plan -var-file=environments/dev/terraform.tfvars

# Apply (create infrastructure)
terraform apply -var-file=environments/dev/terraform.tfvars

# Save outputs
terraform output -json > outputs.json
```

### 5. Configure kubectl

```bash
# Get kubeconfig
aws eks update-kubeconfig \
  --region us-east-1 \
  --name devsecops-dev-eks

# Verify connection
kubectl get nodes
kubectl get namespaces
```

### 6. Deploy Kubernetes Resources

```bash
cd ../kubernetes

# Create namespaces
kubectl create namespace production
kubectl create namespace staging
kubectl create namespace monitoring
kubectl create namespace security-system

# Apply Pod Security Standards
kubectl label namespace production \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted

# Deploy base resources
kubectl apply -f base/

# Deploy policies
kubectl apply -f policies/

# Deploy Kyverno policies
kubectl apply -f policies/kyverno-policies.yaml

# Verify deployments
kubectl get pods -A
kubectl get networkpolicies
kubectl get clusterpolicies
```

### 7. Deploy Security Tools

```bash
# Install Falco
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm install falco falcosecurity/falco \
  --namespace falco-system \
  --create-namespace \
  --set driver.kind=ebpf

# Install Trivy Operator
helm repo add aqua https://aquasecurity.github.io/helm-charts/
helm install trivy-operator aqua/trivy-operator \
  --namespace trivy-system \
  --create-namespace

# Install Prometheus & Grafana
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace

# Verify installations
kubectl get pods -n falco-system
kubectl get pods -n trivy-system
kubectl get pods -n monitoring
```

### 8. Configure CI/CD

#### GitHub Actions

1. Add repository secrets:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`
   - `SONAR_TOKEN`
   - `SNYK_TOKEN`
   - `KUBECONFIG` (base64 encoded)

   ```bash
   # Generate base64 kubeconfig
   cat ~/.kube/config | base64 -w 0
   ```

2. Enable GitHub Actions in repository settings

3. Push code to trigger pipeline:
   ```bash
   git add .
   git commit -m "feat: initial setup"
   git push origin main
   ```

#### GitLab CI/CD

1. Add CI/CD variables in Project Settings:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`
   - `KUBE_CONTEXT_PROD`
   - `KUBE_CONTEXT_STAGING`

2. Push code to trigger pipeline

### 9. Deploy Sample Application

```bash
# Build Docker image
docker build -t devsecops-app:v1.0.0 .

# Tag for registry
docker tag devsecops-app:v1.0.0 \
  ghcr.io/yourusername/devsecops-app:v1.0.0

# Push to registry
docker push ghcr.io/yourusername/devsecops-app:v1.0.0

# Deploy to Kubernetes
kubectl apply -f kubernetes/base/

# Check deployment
kubectl get deployment devsecops-app
kubectl get pods -l app=devsecops-app
kubectl get svc devsecops-app
```

### 10. Configure Monitoring

```bash
# Access Grafana
kubectl port-forward -n monitoring \
  svc/prometheus-grafana 3000:80

# Open browser to localhost:3000
# Default credentials: admin / prom-operator

# Import dashboards:
# - Kubernetes Cluster Monitoring
# - Kubernetes Security Dashboard
# - Falco Security Events
```

### 11. Run Security Scans

```bash
# Secret scanning
npm run security:secrets

# SAST
npm run security:sast

# Dependency scanning
npm run security:dependencies

# Container scanning
./scripts/security/container-scan.sh devsecops-app:v1.0.0

# IaC scanning
./scripts/security/iac-scan.sh terraform

# DAST (after deployment)
./scripts/security/run-dast.sh https://your-app-url.com
```

## Environment-Specific Setup

### Development Environment

```bash
# Use local Kubernetes (minikube/kind)
minikube start --cpus=4 --memory=8192

# Deploy to local cluster
kubectl config use-context minikube
kubectl apply -f kubernetes/base/
kubectl apply -f kubernetes/overlays/dev/
```

### Staging Environment

```bash
# Update kubeconfig for staging
aws eks update-kubeconfig \
  --region us-east-1 \
  --name devsecops-staging-eks

# Deploy staging configuration
kubectl apply -f kubernetes/overlays/staging/
```

### Production Environment

```bash
# Update kubeconfig for production
aws eks update-kubeconfig \
  --region us-east-1 \
  --name devsecops-prod-eks

# Deploy production configuration
kubectl apply -f kubernetes/overlays/prod/

# Verify deployment
kubectl get pods -n production
kubectl get svc -n production
```

## Verification

### 1. Verify Infrastructure

```bash
# Check EKS cluster
aws eks describe-cluster --name devsecops-dev-eks

# Check VPC
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=devsecops-dev-vpc"

# Check security groups
aws ec2 describe-security-groups \
  --filters "Name=vpc-id,Values=vpc-xxxxx"
```

### 2. Verify Kubernetes

```bash
# Check nodes
kubectl get nodes -o wide

# Check system pods
kubectl get pods -n kube-system

# Check security tools
kubectl get pods -n falco-system
kubectl get pods -n kyverno
kubectl get pods -n trivy-system

# Check policies
kubectl get networkpolicies
kubectl get clusterpolicies
```

### 3. Verify Security

```bash
# Test network policies
kubectl run test-pod --image=busybox --rm -it -- sh
# Try connecting to different services

# Check Falco events
kubectl logs -n falco-system -l app.kubernetes.io/name=falco

# Check Kyverno policy reports
kubectl get policyreport -A

# Check Trivy scans
kubectl get vulnerabilityreports -A
```

### 4. Verify Monitoring

```bash
# Check Prometheus targets
kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090

# Check Grafana dashboards
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# Check alerts
kubectl get prometheusrules -n monitoring
```

## Troubleshooting

### Common Issues

#### 1. Terraform State Lock

```bash
# If state is locked
aws dynamodb delete-item \
  --table-name terraform-state-lock \
  --key '{"LockID":{"S":"devsecops-terraform-state/infrastructure/terraform.tfstate"}}'
```

#### 2. kubectl Access Denied

```bash
# Update IAM role mapping
kubectl edit configmap aws-auth -n kube-system

# Add your IAM user/role
```

#### 3. Pod Security Policy Blocking

```bash
# Check PSP violations
kubectl get events --sort-by='.lastTimestamp'

# Temporarily audit mode
kubectl label namespace default \
  pod-security.kubernetes.io/enforce=baseline --overwrite
```

#### 4. Network Policy Blocking

```bash
# Temporarily disable
kubectl delete networkpolicy default-deny-all

# Check connectivity
kubectl run test --image=busybox --rm -it -- sh
```

## Next Steps

1. **Customize Configuration**
   - Update application code
   - Modify Kubernetes manifests
   - Adjust security policies

2. **Integrate with Existing Systems**
   - Connect to existing databases
   - Integrate with SSO
   - Link to monitoring systems

3. **Production Hardening**
   - Review all security policies
   - Conduct penetration testing
   - Perform load testing
   - Configure backups

4. **Team Onboarding**
   - Train team on pipeline
   - Document processes
   - Set up access controls

## Support

- Documentation: [docs/](.)
- Issues: GitHub Issues
- Security: [SECURITY.md](../SECURITY.md)

## Clean Up

To destroy all resources:

```bash
# Delete Kubernetes resources
kubectl delete -f kubernetes/base/
kubectl delete -f kubernetes/policies/

# Destroy Terraform infrastructure
cd terraform
terraform destroy -var-file=environments/dev/terraform.tfvars

# Delete S3 bucket (optional)
aws s3 rm s3://devsecops-terraform-state --recursive
aws s3 rb s3://devsecops-terraform-state

# Delete DynamoDB table (optional)
aws dynamodb delete-table --table-name terraform-state-lock
```
