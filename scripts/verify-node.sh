#!/bin/bash
# Verify OpenClaw node connection status
# Usage: bash verify-node.sh [node-id]

set -e

echo "=== OpenClaw Node Status ==="

# Get node status
STATUS=$(openclaw nodes status 2>&1) || true
echo "$STATUS"

echo ""
echo "=== Gateway Exec Approvals ==="
openclaw approvals get --gateway --json 2>/dev/null | python3 -c "
import json,sys
d = json.load(sys.stdin)
defaults = d.get('file',{}).get('defaults',{})
print(f\"  security: {defaults.get('security','(not set)')}\")
print(f\"  ask: {defaults.get('ask','(not set)')}\")
" 2>/dev/null || echo "  (unable to read)"

if [ -n "$1" ]; then
    echo ""
    echo "=== Node Exec Approvals (node: $1) ==="
    openclaw approvals get --node "$1" --json 2>/dev/null | python3 -c "
import json,sys
d = json.load(sys.stdin)
defaults = d.get('file',{}).get('defaults',{})
print(f\"  security: {defaults.get('security','(not set)')}\")
print(f\"  ask: {defaults.get('ask','(not set)')}\")
" 2>/dev/null || echo "  (unable to read)"
fi

echo ""
echo "=== Gateway Config ==="
echo "  bind: $(openclaw config get gateway.bind 2>/dev/null || echo '(not set)')"
echo "  port: $(openclaw config get gateway.port 2>/dev/null || echo '(not set)')"
echo "  exec.ask: $(openclaw config get tools.exec.ask 2>/dev/null || echo '(not set)')"
