#!/bin/bash
# Push a Tidbyt app to the device
# Usage: ./push.sh [app_name]
# Example: ./push.sh my_muni

set -e

APP_NAME="${1:-my_muni}"
APP_PATH="apps/${APP_NAME}/${APP_NAME}.star"
OUTPUT_FILE="/tmp/${APP_NAME}.webp"
INSTALLATION_ID=$(echo "$APP_NAME" | tr -cd 'a-zA-Z0-9')  # Alphanumeric only

# Load environment variables
if [ -f .env ]; then
    source .env
else
    echo "Error: .env file not found"
    exit 1
fi

# Check required vars
if [ -z "$OPEN_DATA_511_API_KEY" ] || [ -z "$TIDBYT_API_KEY" ] || [ -z "$TIDBYT_DEVICE_ID" ]; then
    echo "Error: Missing required environment variables in .env"
    exit 1
fi

# Check app exists
if [ ! -f "$APP_PATH" ]; then
    echo "Error: App not found at $APP_PATH"
    exit 1
fi

echo "Rendering ${APP_NAME}..."
pixlet render "$APP_PATH" \
    api_key="$OPEN_DATA_511_API_KEY" \
    route1="$MUNI_ROUTE_1" \
    stop1_in="$MUNI_STOP_1_IN" \
    stop1_out="$MUNI_STOP_1_OUT" \
    route2="$MUNI_ROUTE_2" \
    stop2_in="$MUNI_STOP_2_IN" \
    -o "$OUTPUT_FILE"

echo "Pushing to Tidbyt..."
pixlet push "$TIDBYT_DEVICE_ID" "$OUTPUT_FILE" \
    --api-token "$TIDBYT_API_KEY" \
    --installation-id "$INSTALLATION_ID"

echo "Done! ${APP_NAME} pushed to device."
