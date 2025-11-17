#!/bin/bash

# DAST Security Testing Script
# Runs OWASP ZAP against the target application

set -e

# Configuration
TARGET_URL="${1:-https://app.example.com}"
ZAP_CONFIG="${2:-config/zap-config.yml}"
REPORT_DIR="${3:-reports/dast}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Starting DAST Security Scan${NC}"
echo "Target: $TARGET_URL"
echo "-----------------------------------"

# Create report directory
mkdir -p "$REPORT_DIR"

# Run ZAP Baseline Scan
echo -e "${YELLOW}Running ZAP Baseline Scan...${NC}"
docker run --rm -v "$(pwd):/zap/wrk:rw" owasp/zap2docker-stable:latest \
  zap-baseline.py \
  -t "$TARGET_URL" \
  -r "$REPORT_DIR/zap-baseline-report.html" \
  -J "$REPORT_DIR/zap-baseline-report.json" \
  -w "$REPORT_DIR/zap-baseline-report.md" \
  -c config/zap-rules.tsv \
  -a

# Run ZAP Full Scan (more thorough but slower)
echo -e "${YELLOW}Running ZAP Full Scan...${NC}"
docker run --rm -v "$(pwd):/zap/wrk:rw" owasp/zap2docker-stable:latest \
  zap-full-scan.py \
  -t "$TARGET_URL" \
  -r "$REPORT_DIR/zap-full-report.html" \
  -J "$REPORT_DIR/zap-full-report.json" \
  -c config/zap-rules.tsv

# Run ZAP with Automation Framework
echo -e "${YELLOW}Running ZAP Automation Framework...${NC}"
docker run --rm -v "$(pwd):/zap/wrk:rw" owasp/zap2docker-stable:latest \
  zap.sh -cmd \
  -autorun "/zap/wrk/$ZAP_CONFIG"

# Parse results
echo -e "${GREEN}DAST Scan Complete${NC}"
echo "-----------------------------------"
echo "Reports generated in: $REPORT_DIR"
echo ""
echo "Summary:"
if [ -f "$REPORT_DIR/zap-baseline-report.json" ]; then
  HIGH_ALERTS=$(jq '[.site[].alerts[] | select(.riskcode == "3")] | length' "$REPORT_DIR/zap-baseline-report.json")
  MEDIUM_ALERTS=$(jq '[.site[].alerts[] | select(.riskcode == "2")] | length' "$REPORT_DIR/zap-baseline-report.json")
  LOW_ALERTS=$(jq '[.site[].alerts[] | select(.riskcode == "1")] | length' "$REPORT_DIR/zap-baseline-report.json")

  echo -e "${RED}High Risk Alerts: $HIGH_ALERTS${NC}"
  echo -e "${YELLOW}Medium Risk Alerts: $MEDIUM_ALERTS${NC}"
  echo -e "${GREEN}Low Risk Alerts: $LOW_ALERTS${NC}"

  # Fail if high risk alerts found
  if [ "$HIGH_ALERTS" -gt 0 ]; then
    echo -e "${RED}DAST scan failed due to high-risk vulnerabilities${NC}"
    exit 1
  fi
fi

echo -e "${GREEN}DAST scan passed successfully${NC}"
