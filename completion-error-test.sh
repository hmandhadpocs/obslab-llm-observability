#!/bin/bash

# Generate 100% errors ONLY on /api/v1/completion endpoint
# No thumbs down calls to avoid diluting the error rate

BASE_URL="http://3.235.222.237:8080"
DURATION_MINUTES=15
REQUESTS_PER_SECOND=3

echo "=========================================="
echo "Completion Endpoint Error Test"
echo "=========================================="
echo "Duration: ${DURATION_MINUTES} minutes"
echo "Rate: ${REQUESTS_PER_SECOND} requests/second"
echo "Strategy: 100% errors on /api/v1/completion ONLY"
echo "No thumbs down calls"
echo "=========================================="
echo ""

TOTAL_SECONDS=$((DURATION_MINUTES * 60))
TOTAL_REQUESTS=$((TOTAL_SECONDS * REQUESTS_PER_SECOND))

echo "Starting test at $(date)"
echo "Will send approximately ${TOTAL_REQUESTS} requests"
echo ""

ERROR_COUNT=0

# Valid cities
CITIES=("paris" "london" "tokyo" "berlin" "sydney")

# Invalid pipeline names (will cause 404 errors)
INVALID_PIPELINES=("invalid" "broken" "error" "fail" "wrong" "bad")

for i in $(seq 1 $TOTAL_REQUESTS); do
    # 100% errors - always use invalid pipeline name
    CITY=${CITIES[$((RANDOM % ${#CITIES[@]}))]}
    PIPELINE=${INVALID_PIPELINES[$((RANDOM % ${#INVALID_PIPELINES[@]}))]}
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}/api/v1/completion?prompt=${CITY}&pipeline=${PIPELINE}")
    
    ((ERROR_COUNT++))
    echo "[$(date +%H:%M:%S)] Request $i: ERROR (${CITY}, pipeline=${PIPELINE}, HTTP ${HTTP_CODE})"
    
    # Progress update every 30 requests
    if [ $((i % 30)) -eq 0 ]; then
        echo ""
        echo "--- Progress: $i/${TOTAL_REQUESTS} requests ---"
        echo "Total Errors: ${ERROR_COUNT}"
        echo "Error Rate: 100%"
        echo ""
    fi
    
    # Rate limiting
    sleep $(echo "scale=2; 1.0 / ${REQUESTS_PER_SECOND}" | bc)
done

echo ""
echo "=========================================="
echo "Test Complete at $(date)"
echo "=========================================="
echo "Total Requests: ${ERROR_COUNT}"
echo "All Failed: ${ERROR_COUNT}"
echo "Error Rate: 100%"
echo "=========================================="
echo ""
echo "Check Dynatrace:"
echo "- Endpoint /api/v1/completion should show 100% failure rate"
echo "- Service should also show 100% failure rate (no other endpoints)"
echo "- HTTP 404 errors from invalid pipeline names"
echo ""
