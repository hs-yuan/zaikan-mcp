#!/usr/bin/env bash
set -euo pipefail

# Quick connectivity check for zaikan remote MCP (Streamable HTTP).
# Usage:
#   export ZAIKAN_API_KEY="im_test_YOUR_TEST_KEY"
#   bash examples/curl-quickstart.sh

ENDPOINT="${ZAIKAN_MCP_URL:-https://api.zaikan.design/mcp/v1}"
KEY="${ZAIKAN_API_KEY:-}"

if [[ -z "$KEY" ]]; then
  echo "Please set ZAIKAN_API_KEY (recommend starting with an im_test_... key from https://zaikan.design/agent)." >&2
  exit 1
fi

echo "==> 1. Initialize MCP session"
curl -sS -X POST "$ENDPOINT" \
  -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"zaikan-curl-quickstart","version":"1.0"}}}'
echo -e "\n"

echo "==> 2. List available tools"
curl -sS -X POST "$ENDPOINT" \
  -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
echo -e "\n"

echo "==> 3. Check wallet balance"
curl -sS -X POST "$ENDPOINT" \
  -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_wallet_balance","arguments":{}}}'
echo ""
