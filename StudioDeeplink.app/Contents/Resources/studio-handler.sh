#!/bin/bash

# --- CONFIG ---
DEFAULT_APP_NAME="Android Studio.app"
LOG_FILE="$HOME/studio-handler.log"

# Start logging
echo "--- $(date): New deeplink trigger ---" >> "$LOG_FILE"

RAW_URL="$1"
echo "1. Raw URL received: $RAW_URL" >> "$LOG_FILE"

if [ -z "$RAW_URL" ]; then
    echo "ERROR: No URL provided." >> "$LOG_FILE"
    echo "No URL provided" >&2 
    exit 1
fi

QUERY_STRING=$(echo "$RAW_URL" | cut -d '?' -f 2-)

FILE_PATH=""
LINE_PARAM=""
APP_PARAM=""

# Split by '&'
IFS='&' read -ra PARAMS <<< "$QUERY_STRING"
for param in "${PARAMS[@]}"; do
    key=$(echo "$param" | cut -d '=' -f 1)
    value=$(echo "$param" | cut -d '=' -f 2-)
    
    # Helper: URL Decode function (handles %20 and other chars)
    DECODED_VAL=$(printf '%b' "${value//%/\\x}")

    if [ "$key" == "file" ]; then
        FILE_PATH="$DECODED_VAL"
    fi
    
    if [ "$key" == "line" ]; then
        LINE_PARAM="$value"
    fi

    if [ "$key" == "app" ]; then
        APP_PARAM="$DECODED_VAL"
    fi
done

# Use the param if it exists, otherwise use default
TARGET_APP_NAME="${APP_PARAM:-$DEFAULT_APP_NAME}"

# Ensure it ends with .app (add it if missing)
if [[ "$TARGET_APP_NAME" != *".app" ]]; then
    TARGET_APP_NAME="${TARGET_APP_NAME}.app"
fi

# Construct the dynamic command path
STUDIO_CMD="/Applications/$TARGET_APP_NAME/Contents/MacOS/studio"

echo "Target App: $TARGET_APP_NAME" >> "$LOG_FILE"
echo "Target Path: $STUDIO_CMD" >> "$LOG_FILE"
echo "Parsed file: $FILE_PATH" >> "$LOG_FILE"
echo "Parsed line: $LINE_PARAM" >> "$LOG_FILE"

if [ -z "$FILE_PATH" ]; then
    echo "ERROR: Failed to parse file path." >> "$LOG_FILE"
    echo "Missing file argument" >&2
    exit 1
fi

if [ ! -f "$STUDIO_CMD" ]; then
    echo "ERROR: Android Studio binary not found at $STUDIO_CMD" >> "$LOG_FILE"
    # Echo generic error to UI
    echo "App not found: $TARGET_APP_NAME" >&2
    exit 1
fi

echo "Executing Studio..." >> "$LOG_FILE"

"$STUDIO_CMD" --line "$LINE_PARAM" "$FILE_PATH" >> "$LOG_FILE" 2>&1
EXIT_CODE=$?

echo "Execution finished with code $EXIT_CODE" >> "$LOG_FILE"
exit $EXIT_CODE