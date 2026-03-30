# Node Setup Gotchas

Documented issues from real setup sessions. Check here before debugging.

## 1. `openclaw connect` doesn't exist

**Wrong**: `openclaw connect ws://host:port`
**Right**: `openclaw node run --host <ip> --port <port>`

## 2. Node.js version must be 22+

OpenClaw requires Node 22+. If target has older Node (e.g., v20):

```bash
# macOS
brew install node@22 && brew link node@22 --force --overwrite
# Or use nvm
nvm install 22 && nvm use 22 && nvm alias default 22
```

## 3. npm global install permission errors

If `npm install -g openclaw` fails with EACCES:

```bash
sudo npm install -g openclaw
# Or fix ownership first:
sudo chown -R $(id -u):$(id -g) ~/.npm
```

## 4. `OPENCLAW_ALLOW_INSECURE_PRIVATE_WS` required for LAN

Private IP WebSocket connections are blocked by default. Set this env var:

```bash
OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1
```

Without it: connection silently fails or errors with security warning.

## 5. `tools.exec.ask=off` does NOT disable node approval popups

Node exec has its own approval layer (`exec-approvals.json`) separate from `tools.exec.*` config. Must set `security=full` in exec-approvals on BOTH gateway and node sides.

## 6. `bash -c` has special security treatment

Even with allowlist `*` and `**` patterns, `bash -c` (and `sh -c`, `zsh -c`) commands are always blocked unless `security=full`. This is intentional — shell wrappers can execute arbitrary code.

Error message: `SYSTEM_RUN_DENIED: allowlist miss (shell wrappers like sh/bash/zsh -c require approval)`

## 7. Gateway vs Node approvals are independent

Approval popups can come from either side:
- **Gateway side**: popup in Mac Mini Control UI → fix with `openclaw approvals set --gateway`
- **Node side**: popup on node device → fix with `openclaw approvals set --node <id>`

Must configure BOTH. The system messages show which side denied:
- `approval-required` = gateway side
- `allowlist-miss` = node side

## 8. LaunchAgent missing `OPENCLAW_ALLOW_INSECURE_PRIVATE_WS`

`openclaw node install` generates a plist but does NOT include custom env vars like `OPENCLAW_ALLOW_INSECURE_PRIVATE_WS`. The LaunchAgent starts but can't connect.

**Symptoms**: `state = running` in `launchctl print` but `connected = false` in `openclaw nodes status`, empty log files.

**Fix**: Manually add via PlistBuddy (see SKILL.md step 8).

## 9. LaunchAgent bootstrap errors

`Bootstrap failed: 5: Input/output error` usually means the service is already registered. Use:

```bash
launchctl unload ~/Library/LaunchAgents/ai.openclaw.node.plist
launchctl load ~/Library/LaunchAgents/ai.openclaw.node.plist
```

Or force kick:

```bash
launchctl kickstart -k gui/$(id -u)/ai.openclaw.node
```

## 10. Node disconnects on gateway restart

When gateway restarts (e.g., config change), the node WebSocket drops. The LaunchAgent's `KeepAlive=true` should auto-reconnect, but if using manual `openclaw node run`, must restart manually.
