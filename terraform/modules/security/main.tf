# Security Module for EKS
# Implements security tools and policies for Kubernetes

# KMS Key for encryption
resource "aws_kms_key" "secrets" {
  description             = "KMS key for encrypting Kubernetes secrets"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-secrets-key"
    }
  )
}

resource "aws_kms_alias" "secrets" {
  name          = "alias/${var.project_name}-${var.environment}-secrets"
  target_key_id = aws_kms_key.secrets.key_id
}

# Helm provider configuration happens in the caller
# Install Falco for runtime security
resource "helm_release" "falco" {
  count = var.enable_falco ? 1 : 0

  name       = "falco"
  repository = "https://falcosecurity.github.io/charts"
  chart      = "falco"
  namespace  = "falco-system"
  version    = "3.8.0"

  create_namespace = true

  values = [
    yamlencode({
      falco = {
        grpc = {
          enabled = true
        }
        grpcOutput = {
          enabled = true
        }
        jsonOutput = true
        jsonIncludeOutputProperty = true
        programOutput = {
          enabled = true
          keepAlive = false
          program = "jq '{text: .output}' | curl -d @- -X POST https://hooks.slack.com/services/XXX"
        }
      }
      falcosidekick = {
        enabled = true
        webui = {
          enabled = true
        }
      }
      driver = {
        kind = "ebpf"
      }
      tty = true
      resources = {
        limits = {
          cpu    = "1000m"
          memory = "1024Mi"
        }
        requests = {
          cpu    = "100m"
          memory = "512Mi"
        }
      }
    })
  ]

  depends_on = [var.cluster_name]
}

# Install Kyverno for policy enforcement
resource "helm_release" "kyverno" {
  count = var.enable_kyverno ? 1 : 0

  name       = "kyverno"
  repository = "https://kyverno.github.io/kyverno/"
  chart      = "kyverno"
  namespace  = "kyverno"
  version    = "3.1.0"

  create_namespace = true

  values = [
    yamlencode({
      replicaCount = 3

      podSecurityPolicy = {
        enabled = var.enable_pod_security_policy
      }

      resources = {
        limits = {
          cpu    = "400m"
          memory = "512Mi"
        }
        requests = {
          cpu    = "100m"
          memory = "128Mi"
        }
      }

      config = {
        webhooks = [{
          namespaceSelector = {
            matchExpressions = [{
              key      = "kyverno.io/webhook"
              operator = "NotIn"
              values   = ["ignore"]
            }]
          }
        }]
      }
    })
  ]

  depends_on = [var.cluster_name]
}

# Install Trivy Operator for vulnerability scanning
resource "helm_release" "trivy_operator" {
  name       = "trivy-operator"
  repository = "https://aquasecurity.github.io/helm-charts/"
  chart      = "trivy-operator"
  namespace  = "trivy-system"
  version    = "0.18.0"

  create_namespace = true

  values = [
    yamlencode({
      trivy = {
        ignoreUnfixed = false
        severity      = "CRITICAL,HIGH,MEDIUM"
      }

      operator = {
        scanJobTimeout = "5m"
        vulnerabilityScannerScanOnlyCurrentRevisions = true
      }

      serviceMonitor = {
        enabled = false
      }
    })
  ]

  depends_on = [var.cluster_name]
}

# Install cert-manager for certificate management
resource "helm_release" "cert_manager" {
  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  namespace  = "cert-manager"
  version    = "1.13.0"

  create_namespace = true

  set {
    name  = "installCRDs"
    value = "true"
  }

  set {
    name  = "global.leaderElection.namespace"
    value = "cert-manager"
  }

  depends_on = [var.cluster_name]
}

# AWS WAF for application firewall (if needed)
resource "aws_wafv2_web_acl" "main" {
  count = var.enable_waf ? 1 : 0

  name  = "${var.project_name}-${var.environment}-waf"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  rule {
    name     = "RateLimitRule"
    priority = 1

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 2000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitRule"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AWSManagedRulesCommonRuleSet"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AWSManagedRulesKnownBadInputsRuleSet"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project_name}-${var.environment}-waf"
    sampled_requests_enabled   = true
  }

  tags = var.tags
}

# GuardDuty for threat detection
resource "aws_guardduty_detector" "main" {
  count = var.enable_guardduty ? 1 : 0

  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = true
        }
      }
    }
  }

  tags = var.tags
}
