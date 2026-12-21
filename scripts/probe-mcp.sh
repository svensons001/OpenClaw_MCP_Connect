#!/usr/bin/env bash
# Probe the OpenClaw MCP bridge through the same SSH stdio path OpenWork uses.
# Usage: ./probe-mcp.sh user@gateway-host "/path/to/node /path/to/openclaw/dist/index.js mcp serve" [ssh-key-path]
# Sends initialize -> notifications/initialized -> tools/list and prints answers.
set -euo pipefail

TARGET="${1:?Usage: probe-mcp.sh user@gateway-host \"<node> <openclaw-dist> mcp serve\" [ssh-key-path]}"
REMOTE_CMD="${2:?Missing remote command, e.g. \"/path/to/node /path/to/openclaw/dist/index.js mcp serve\"}"
KEY="${3:-}"

SSH_OPTS=(-o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=10)
if [ -n "$KEY" ]; then
  SSH_OPTS+=(-i "$KEY")
fi

printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"mcp-probe","version":"0.0.1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
| timeout 35 ssh "${SSH_OPTS[@]}" "$TARGET" "$REMOTE_CMD" 2>&1 | head -c 4000
echo