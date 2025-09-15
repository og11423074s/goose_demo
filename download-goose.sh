#!/bin/bash

# Script to download goose binary locally
GOOSE_VERSION="v3.15.0"
GOOSE_URL="https://github.com/pressly/goose/releases/download/${GOOSE_VERSION}/goose_linux_x86_64"
GOOSE_BIN="./goose"

echo "Downloading Goose ${GOOSE_VERSION}..."

if command -v wget >/dev/null 2>&1; then
    wget -O "${GOOSE_BIN}" "${GOOSE_URL}"
elif command -v curl >/dev/null 2>&1; then
    curl -L -o "${GOOSE_BIN}" "${GOOSE_URL}"
else
    echo "Error: Neither wget nor curl is available"
    exit 1
fi

if [ $? -eq 0 ]; then
    chmod +x "${GOOSE_BIN}"
    echo "Goose downloaded successfully to ${GOOSE_BIN}"
else
    echo "Error: Failed to download Goose"
    exit 1
fi
