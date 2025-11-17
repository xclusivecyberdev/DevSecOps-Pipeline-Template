#!/bin/bash

# OWASP Dependency Check Script
# Scans project dependencies for known vulnerabilities

set -e

# Configuration
PROJECT_NAME="${1:-DevSecOps-Pipeline}"
SCAN_PATH="${2:-.}"
REPORT_DIR="${3:-reports/dependency-check}"
SEVERITY_THRESHOLD="${4:-MEDIUM}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}OWASP Dependency Check${NC}"
echo "Project: $PROJECT_NAME"
echo "Scan Path: $SCAN_PATH"
echo "-----------------------------------"

# Create report directory
mkdir -p "$REPORT_DIR"

# Run OWASP Dependency Check
echo -e "${YELLOW}Scanning dependencies...${NC}"
docker run --rm \
  -v "$(pwd):/src:rw" \
  -v "$HOME/.m2:/usr/share/maven/.m2:rw" \
  -v "$REPORT_DIR:/report:rw" \
  owasp/dependency-check:latest \
  --scan "/src/$SCAN_PATH" \
  --project "$PROJECT_NAME" \
  --format "ALL" \
  --out "/report" \
  --enableRetired \
  --enableExperimental \
  --failOnCVSS 7

echo -e "${GREEN}Dependency check complete${NC}"
echo "Reports generated in: $REPORT_DIR"

# Check for vulnerabilities
if [ -f "$REPORT_DIR/dependency-check-report.json" ]; then
  CRITICAL_VULNS=$(jq '[.dependencies[].vulnerabilities[] | select(.severity == "CRITICAL")] | length' "$REPORT_DIR/dependency-check-report.json")
  HIGH_VULNS=$(jq '[.dependencies[].vulnerabilities[] | select(.severity == "HIGH")] | length' "$REPORT_DIR/dependency-check-report.json")
  MEDIUM_VULNS=$(jq '[.dependencies[].vulnerabilities[] | select(.severity == "MEDIUM")] | length' "$REPORT_DIR/dependency-check-report.json")

  echo ""
  echo "Vulnerability Summary:"
  echo -e "${RED}Critical: $CRITICAL_VULNS${NC}"
  echo -e "${RED}High: $HIGH_VULNS${NC}"
  echo -e "${YELLOW}Medium: $MEDIUM_VULNS${NC}"

  if [ "$CRITICAL_VULNS" -gt 0 ] || [ "$HIGH_VULNS" -gt 0 ]; then
    echo -e "${RED}FAILED: Critical or High vulnerabilities found${NC}"
    exit 1
  fi
fi

echo -e "${GREEN}Dependency check passed${NC}"
