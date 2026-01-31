#!/bin/bash
# Local preview for Tidbyt apps (web browser at localhost:8080)
# Usage: ./serve.sh [app_name]
# Example: ./serve.sh my_muni

set -e

APP_NAME="${1:-my_muni}"
APP_PATH="apps/${APP_NAME}/${APP_NAME}.star"
TEMP_FILE="/tmp/${APP_NAME}_serve.star"

# Load environment variables
if [ -f .env ]; then
    source .env
else
    echo "Error: .env file not found"
    exit 1
fi

# Check app exists
if [ ! -f "$APP_PATH" ]; then
    echo "Error: App not found at $APP_PATH"
    exit 1
fi

# Create a temp file with DEV values injected
echo "Setting up preview..."
sed -e "s|^DEV_API_KEY = \"\"$|DEV_API_KEY = \"$OPEN_DATA_511_API_KEY\"|" \
    "$APP_PATH" > "$TEMP_FILE"

# Add default config values to the temp file by modifying the config.get calls
# We'll inject defaults into the main function
sed -i '' -e "s|config.get(\"route1\", \"\")|config.get(\"route1\", \"$MUNI_ROUTE_1\")|g" \
    -e "s|config.get(\"stop1_in\", \"\")|config.get(\"stop1_in\", \"$MUNI_STOP_1_IN\")|g" \
    -e "s|config.get(\"stop1_out\", \"\")|config.get(\"stop1_out\", \"$MUNI_STOP_1_OUT\")|g" \
    -e "s|config.get(\"route2\", \"\")|config.get(\"route2\", \"$MUNI_ROUTE_2\")|g" \
    -e "s|config.get(\"stop2_in\", \"\")|config.get(\"stop2_in\", \"$MUNI_STOP_2_IN\")|g" \
    "$TEMP_FILE"

# Cleanup on exit
cleanup() {
    rm -f "$TEMP_FILE"
    echo "Cleaned up temp file."
}
trap cleanup EXIT

echo "Starting preview server..."
echo "Open http://localhost:8080 in your browser"
echo "Press Ctrl+C to stop"
echo ""

pixlet serve "$TEMP_FILE"
