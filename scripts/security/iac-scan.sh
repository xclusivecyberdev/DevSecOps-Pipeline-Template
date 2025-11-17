#!/bin/bash

# Infrastructure as Code Security Scanning Script
# Runs multiple IaC security tools: tfsec, Checkov, and Terrascan

set -e

# Configuration
IAC_PATH="${1:-terraform}"
REPORT_DIR="${2:-reports/iac-scan}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}Infrastructure as Code Security Scanning${NC}"
echo "Path: $IAC_PATH"
echo "-----------------------------------"

# Create report directory
mkdir -p "$REPORT_DIR"

# Run tfsec
echo -e "${YELLOW}Running tfsec...${NC}"
docker run --rm \
  -v "$(pwd):/src" \
  aquasec/tfsec:latest \
  /src/$IAC_PATH \
  --format json \
  --out /src/$REPORT_DIR/tfsec-report.json \
  --soft-fail

docker run --rm \
  -v "$(pwd):/src" \
  aquasec/tfsec:latest \
  /src/$IAC_PATH

# Run Checkov
echo -e "${YELLOW}Running Checkov...${NC}"
docker run --rm \
  -v "$(pwd):/tf" \
  bridgecrew/checkov:latest \
  -d /tf/$IAC_PATH \
  -o json \
  --output-file-path /tf/$REPORT_DIR/checkov-report.json \
  --framework terraform \
  --soft-fail

docker run --rm \
  -v "$(pwd):/tf" \
  bridgecrew/checkov:latest \
  -d /tf/$IAC_PATH \
  --framework terraform

# Run Terrascan
echo -e "${YELLOW}Running Terrascan...${NC}"
docker run --rm \
  -v "$(pwd):/iac" \
  -w /iac \
  tenable/terrascan:latest \
  scan \
  -i terraform \
  -d $IAC_PATH \
  -o json \
  > "$REPORT_DIR/terrascan-report.json" || true

docker run --rm \
  -v "$(pwd):/iac" \
  -w /iac \
  tenable/terrascan:latest \
  scan \
  -i terraform \
  -d $IAC_PATH

# Run KICS
echo -e "${YELLOW}Running KICS...${NC}"
docker run --rm \
  -v "$(pwd):/path" \
  checkmarx/kics:latest \
  scan \
  -p /path/$IAC_PATH \
  -o /path/$REPORT_DIR/kics-results.json \
  --report-formats json

# Summarize results
echo ""
echo -e "${GREEN}IaC Security Scan Complete${NC}"
echo "-----------------------------------"
echo "Reports generated in: $REPORT_DIR"
echo ""

# Parse tfsec results
if [ -f "$REPORT_DIR/tfsec-report.json" ]; then
  CRITICAL=$(jq '[.results[] | select(.severity == "CRITICAL")] | length' "$REPORT_DIR/tfsec-report.json")
  HIGH=$(jq '[.results[] | select(.severity == "HIGH")] | length' "$REPORT_DIR/tfsec-report.json")
  MEDIUM=$(jq '[.results[] | select(.severity == "MEDIUM")] | length' "$REPORT_DIR/tfsec-report.json")

  echo "tfsec Results:"
  echo -e "${RED}Critical: $CRITICAL${NC}"
  echo -e "${RED}High: $HIGH${NC}"
  echo -e "${YELLOW}Medium: $MEDIUM${NC}"
  echo ""

  if [ "$CRITICAL" -gt 0 ] || [ "$HIGH" -gt 0 ]; then
    echo -e "${RED}FAILED: Critical or High severity issues found${NC}"
    exit 1
  fi
fi

echo -e "${GREEN}All IaC scans passed${NC}"
