#!/bin/bash

APP_URL="http://3.235.222.237:8080"
DURATION=300  # 5 minutes in seconds
END_TIME=$(($(date +%s) + DURATION))
REQUEST_COUNT=0
SUCCESS_COUNT=0
ERROR_COUNT=0

echo "=========================================================================================================="
echo "BASELINE LOAD TEST - 5 MINUTES"
echo "=========================================================================================================="
echo "App URL: $APP_URL"
echo "Duration: 5 minutes"
echo "Test: Completion endpoint with positive feedback"
echo "Start Time: $(date)"
echo "=========================================================================================================="
echo ""

# Array of travel prompts
PROMPTS=(
  "Tell me about Paris"
  "What should I see in Tokyo"
  "Best places to visit in New York"
  "Travel guide for London"
  "Things to do in Barcelona"
  "Visiting Rome for the first time"
  "Sydney travel recommendations"
  "Dubai tourist attractions"
  "Amsterdam city guide"
  "Singapore travel tips"
)

while [ $(date +%s) -lt $END_TIME ]; do
  # Select random prompt
  PROMPT="${PROMPTS[$RANDOM % ${#PROMPTS[@]}]}"
  
  # Make completion request (URL encode the prompt)
  ENCODED_PROMPT=$(echo "$PROMPT" | sed 's/ /%20/g')
  RESPONSE=$(curl -s -w "\n%{http_code}" "$APP_URL/api/v1/completion?prompt=$ENCODED_PROMPT&pipeline=none")
  
  HTTP_CODE=$(echo "$RESPONSE" | tail -1)
  BODY=$(echo "$RESPONSE" | sed '$d')
  
  REQUEST_COUNT=$((REQUEST_COUNT + 1))
  
  if [ "$HTTP_CODE" = "200" ]; then
    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    
    # Send positive feedback (thumbs up) using the prompt
    FEEDBACK_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$APP_URL/api/v1/thumbsUp?prompt=$ENCODED_PROMPT")
    
    if [ "$FEEDBACK_RESPONSE" = "200" ]; then
      echo "[$(date +%H:%M:%S)] Request #$REQUEST_COUNT: ✓ Completion + Positive Feedback | Prompt: \"$PROMPT\""
    else
      echo "[$(date +%H:%M:%S)] Request #$REQUEST_COUNT: ✓ Completion | ⚠ Feedback failed ($FEEDBACK_RESPONSE)"
    fi
  else
    ERROR_COUNT=$((ERROR_COUNT + 1))
    echo "[$(date +%H:%M:%S)] Request #$REQUEST_COUNT: ✗ Failed (HTTP $HTTP_CODE)"
  fi
  
  # Wait 2 seconds between requests (30 requests/minute)
  sleep 2
done

echo ""
echo "=========================================================================================================="
echo "LOAD TEST COMPLETE"
echo "=========================================================================================================="
echo "End Time: $(date)"
echo "Total Requests: $REQUEST_COUNT"
echo "Successful: $SUCCESS_COUNT"
echo "Failed: $ERROR_COUNT"
echo "Success Rate: $(awk "BEGIN {printf \"%.2f\", ($SUCCESS_COUNT/$REQUEST_COUNT)*100}")%"
echo "=========================================================================================================="
echo ""
echo "Check Dynatrace for:"
echo "  - Service: travel-advisor"
echo "  - Traces: $SUCCESS_COUNT completion requests"
echo "  - Feedback: $SUCCESS_COUNT positive feedback events"
echo "  - URL: https://mqx80646.live.dynatrace.com/ui/apps/dynatrace.classic.services"
echo "=========================================================================================================="
