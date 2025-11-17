#!/bin/bash

# Container Image Security Scanning Script
# Uses Trivy and Grype for comprehensive container scanning

set -e

# Configuration
IMAGE_NAME="${1}"
REPORT_DIR="${2:-reports/container-scan}"
SEVERITY="${3:-HIGH,CRITICAL}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ -z "$IMAGE_NAME" ]; then
  echo -e "${RED}Error: Image name is required${NC}"
  echo "Usage: $0 <image-name> [report-dir] [severity]"
  exit 1
fi

echo -e "${GREEN}Container Security Scanning${NC}"
echo "Image: $IMAGE_NAME"
echo "Severity: $SEVERITY"
echo "-----------------------------------"

# Create report directory
mkdir -p "$REPORT_DIR"

# Trivy Scan
echo -e "${YELLOW}Running Trivy scan...${NC}"
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(pwd)/$REPORT_DIR:/reports" \
  aquasec/trivy:latest \
  image \
  --severity "$SEVERITY" \
  --format json \
  --output "/reports/trivy-report.json" \
  "$IMAGE_NAME"

docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy:latest \
  image \
  --severity "$SEVERITY" \
  "$IMAGE_NAME"

# Grype Scan
echo -e "${YELLOW}Running Grype scan...${NC}"
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(pwd)/$REPORT_DIR:/reports" \
  anchore/grype:latest \
  "$IMAGE_NAME" \
  -o json \
  --file "/reports/grype-report.json"

docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  anchore/grype:latest \
  "$IMAGE_NAME" \
  -o table

# Syft SBOM Generation
echo -e "${YELLOW}Generating SBOM with Syft...${NC}"
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(pwd)/$REPORT_DIR:/reports" \
  anchore/syft:latest \
  "$IMAGE_NAME" \
  -o json \
  --file "/reports/sbom.json"

docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(pwd)/$REPORT_DIR:/reports" \
  anchore/syft:latest \
  "$IMAGE_NAME" \
  -o spdx-json \
  --file "/reports/sbom-spdx.json"

# Parse Trivy results
if [ -f "$REPORT_DIR/trivy-report.json" ]; then
  CRITICAL=$(jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "CRITICAL")] | length' "$REPORT_DIR/trivy-report.json")
  HIGH=$(jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "HIGH")] | length' "$REPORT_DIR/trivy-report.json")
  MEDIUM=$(jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "MEDIUM")] | length' "$REPORT_DIR/trivy-report.json")

  echo ""
  echo "Trivy Vulnerability Summary:"
  echo -e "${RED}Critical: $CRITICAL${NC}"
  echo -e "${RED}High: $HIGH${NC}"
  echo -e "${YELLOW}Medium: $MEDIUM${NC}"

  if [ "$CRITICAL" -gt 0 ]; then
    echo -e "${RED}FAILED: Critical vulnerabilities found in container image${NC}"
    exit 1
  fi
fi

echo -e "${GREEN}Container scan completed successfully${NC}"
echo "Reports saved in: $REPORT_DIR"
