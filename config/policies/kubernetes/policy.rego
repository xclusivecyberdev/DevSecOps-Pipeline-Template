# OPA/Conftest Policies for Kubernetes Security
# These policies enforce security best practices

package main

import future.keywords.in

# Deny containers running as root
deny[msg] {
    input.kind == "Deployment"
    not input.spec.template.spec.securityContext.runAsNonRoot

    msg := sprintf("Deployment %s must specify runAsNonRoot in securityContext", [input.metadata.name])
}

deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.securityContext.runAsNonRoot

    msg := sprintf("Container %s in deployment %s must specify runAsNonRoot", [container.name, input.metadata.name])
}

# Deny privilege escalation
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    container.securityContext.allowPrivilegeEscalation

    msg := sprintf("Container %s in deployment %s must not allow privilege escalation", [container.name, input.metadata.name])
}

# Require capabilities to be dropped
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.securityContext.capabilities.drop

    msg := sprintf("Container %s in deployment %s must drop all capabilities", [container.name, input.metadata.name])
}

deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not "ALL" in container.securityContext.capabilities.drop

    msg := sprintf("Container %s in deployment %s must drop ALL capabilities", [container.name, input.metadata.name])
}

# Require read-only root filesystem
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.securityContext.readOnlyRootFilesystem

    msg := sprintf("Container %s in deployment %s must use read-only root filesystem", [container.name, input.metadata.name])
}

# Require resource limits
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.resources.limits

    msg := sprintf("Container %s in deployment %s must specify resource limits", [container.name, input.metadata.name])
}

deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.resources.limits.memory

    msg := sprintf("Container %s in deployment %s must specify memory limit", [container.name, input.metadata.name])
}

deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.resources.limits.cpu

    msg := sprintf("Container %s in deployment %s must specify CPU limit", [container.name, input.metadata.name])
}

# Deny latest tag
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    endswith(container.image, ":latest")

    msg := sprintf("Container %s in deployment %s must not use 'latest' tag", [container.name, input.metadata.name])
}

# Require liveness and readiness probes
warn[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.livenessProbe

    msg := sprintf("Container %s in deployment %s should have a liveness probe", [container.name, input.metadata.name])
}

warn[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    not container.readinessProbe

    msg := sprintf("Container %s in deployment %s should have a readiness probe", [container.name, input.metadata.name])
}

# Deny privileged containers
deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    container.securityContext.privileged

    msg := sprintf("Container %s in deployment %s must not be privileged", [container.name, input.metadata.name])
}

# Deny host network access
deny[msg] {
    input.kind == "Deployment"
    input.spec.template.spec.hostNetwork

    msg := sprintf("Deployment %s must not use host network", [input.metadata.name])
}

# Deny host PID namespace
deny[msg] {
    input.kind == "Deployment"
    input.spec.template.spec.hostPID

    msg := sprintf("Deployment %s must not use host PID namespace", [input.metadata.name])
}

# Deny host IPC namespace
deny[msg] {
    input.kind == "Deployment"
    input.spec.template.spec.hostIPC

    msg := sprintf("Deployment %s must not use host IPC namespace", [input.metadata.name])
}

# Require seccomp profile
warn[msg] {
    input.kind == "Deployment"
    not input.spec.template.spec.securityContext.seccompProfile

    msg := sprintf("Deployment %s should specify a seccomp profile", [input.metadata.name])
}
