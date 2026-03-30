---
name: node-setup
description: Set up and pair a new OpenClaw Node (macOS/Linux device) to the gateway for remote command execution. Use when user wants to connect a MacBook, Linux box, or other device as a remote node, or when troubleshooting node connection/pairing issues. Triggers on "connect my MacBook", "pair a new device", "set up node", "remote control another machine", "add a node".
---

# Node Setup

One-shot skill to pair a new device as an OpenClaw Node to the running gateway.

## Prerequisites

- Gateway running on current machine
- Target device on same LAN (or Tailscale tailnet)
- Node.js 22+ on target device

## Workflow

### 1. Check gateway bind

```bash
openclaw qr --json
```

If error mentions "loopback only":
- Patch `gateway.bind` to `lan` (same LAN) or configure Tailscale
- Gateway will restart

### 2. Get gateway auth token

```bash
cat ~/.openclaw/openclaw.json | python3 -c "import json,sys; c=json.load(sys.stdin); print(c['gateway']['auth']['token'])"
```

### 3. Install OpenClaw on target device

Give user these commands for their target device:

```bash
# macOS with brew
brew install node@22 && brew link node@22 --force --overwrite
sudo npm install -g openclaw

# Or direct pkg install
curl -o /tmp/node22.pkg "https://nodejs.org/dist/v22.15.0/node-v22.15.0.pkg"
sudo installer -pkg /tmp/node22.pkg -target /
sudo npm install -g openclaw
```

### 4. First connection (manual, to get pairing request)

User runs on target device:

```bash
OPENCLAW_GATEWAY_TOKEN=<token> OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1 \
  openclaw node run --host <gateway-ip> --port <gateway-port>
```

### 5. Approve pairing

On gateway machine:

```bash
openclaw devices list
openclaw devices approve <requestId>
```

Or approve the latest pending request:

```bash
openclaw devices approve --latest
```

### 6. Disable exec approvals (both sides)

**Critical**: Must configure BOTH gateway and node sides. `bash -c` has special security handling that ignores glob allowlists.

#### Gateway side

```bash
openclaw approvals set --gateway --file /dev/stdin <<'EOF'
{"version":1,"defaults":{"security":"full","ask":"off"},"agents":{}}
EOF
```

#### Node side (push remotely)

```bash
openclaw approvals set --node <nodeId> --file /dev/stdin <<'EOF'
{"version":1,"defaults":{"security":"full","ask":"off"},"agents":{}}
EOF
```

**Also set in gateway config** (belt and suspenders):

```bash
openclaw config set tools.exec.ask off
```

> ⚠️ `tools.exec.ask=off` alone is NOT enough — exec-approvals is a separate layer.
> ⚠️ Allowlist patterns (`*`, `**`, `/bin/bash`) do NOT cover `bash -c` shell wrappers.
> ⚠️ Only `security=full` bypasses the shell wrapper check.

### 7. Install LaunchAgent (auto-start on boot)

If target device is already connected as node, run remotely:

```bash
# Via nodes tool
nodes run <nodeId>: bash -c "OPENCLAW_GATEWAY_TOKEN=<token> OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1 openclaw node install --host <gateway-ip> --port <gateway-port>"
```

Otherwise, user runs on target device:

```bash
OPENCLAW_GATEWAY_TOKEN=<token> OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1 \
  openclaw node install --host <gateway-ip> --port <gateway-port>
```

### 8. Fix LaunchAgent missing env var

**Known bug**: `openclaw node install` does NOT include `OPENCLAW_ALLOW_INSECURE_PRIVATE_WS` in the generated plist. Must add manually:

```bash
/usr/libexec/PlistBuddy -c "Add :EnvironmentVariables:OPENCLAW_ALLOW_INSECURE_PRIVATE_WS string 1" \
  ~/Library/LaunchAgents/ai.openclaw.node.plist
launchctl unload ~/Library/LaunchAgents/ai.openclaw.node.plist
launchctl load ~/Library/LaunchAgents/ai.openclaw.node.plist
```

If target is already connected as node, do this remotely via `nodes run`.

### 9. Verify

```bash
openclaw nodes status
# Should show: paired · connected
```

Test remote execution:

```bash
# Via nodes tool
nodes run <nodeId>: bash -c "echo 'hello from remote' && hostname"
```

## Gotchas Reference

See `references/gotchas.md` for the full list of issues encountered during initial setup.

## Security Notes

- `security=full` on exec-approvals means ALL commands run without approval
- Only use on trusted LAN / tailnet environments
- Consider reverting `gateway.bind` to `loopback` after setup if remote access not needed
- Gateway token is sensitive — don't leave it in chat history
