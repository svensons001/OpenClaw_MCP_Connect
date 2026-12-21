# OpenClaw_MCP_Connect

Connect **OpenWork** (its OpenCode engine) to an **OpenClaw** gateway through MCP — over SSH stdio, with no open ports on either side.

This is the "OpenWork's agent uses OpenClaw" direction of a two-way agent bridge. The companion repository [OpenWork_MCP_Connect](https://github.com/svensons001/OpenWork_MCP_Connect) provides the reverse direction (OpenClaw controls the OpenWork desktop).

## How it works

```
┌──────────────────┐   MCP stdio    ┌─────────────────────┐
│ OpenWork/OpenCode│ ─────────────► │ openclaw mcp serve  │
│ (OpenWork host)  │      SSH       │  (OpenClaw gateway  │
└──────────────────┘                │        host)        │
                                    └─────────────────────┘
```

- OpenWork's OpenCode engine spawns the MCP server defined in `opencode.json`.
- The command SSHes into the OpenClaw gateway host and runs `openclaw mcp serve`, which exposes OpenClaw conversations and events as MCP tools.
- stdio travels over the SSH connection; no additional listener is opened on either host.

## Requirements

- An OpenClaw installation on the gateway host (Node.js + the OpenClaw CLI entry point).
- SSH key-based login from the OpenWork host to the gateway host (BatchMode-capable).
- OpenWork desktop (or another OpenCode-based client) on the OpenWork host.

## Setup

Add the MCP server to the OpenCode config used by OpenWork (`~/.config/opencode/opencode.json`), see [`config/opencode-mcp.json`](config/opencode-mcp.json):

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "openclaw": {
      "type": "local",
      "command": [
        "ssh",
        "-o", "BatchMode=yes",
        "-o", "IdentitiesOnly=yes",
        "-o", "ConnectTimeout=10",
        "-o", "ServerAliveInterval=30",
        "-o", "ServerAliveCountMax=3",
        "-i", "/home/youruser/.ssh/openclaw_tunnel",
        "user@gateway-host",
        "/path/to/node /path/to/openclaw/dist/index.js mcp serve"
      ],
      "enabled": true
    }
  }
}
```

Replace:

- `/home/youruser/.ssh/openclaw_tunnel` — a dedicated private key on the OpenWork host whose public key is in the gateway user's `authorized_keys`.
- `user@gateway-host` — the SSH target on the OpenClaw gateway.
- `/path/to/node` — Node.js binary on the gateway host.
- `/path/to/openclaw/dist/index.js` — the OpenClaw CLI entry point on the gateway host.

The remote command is passed as **one argument** so SSH executes it as a single remote shell command.

## Tools

`openclaw mcp serve` exposes (list may grow with OpenClaw versions):

| Tool | Purpose |
| --- | --- |
| `conversations_list` | List OpenClaw channel-backed conversations |
| `conversation_get` | Get one conversation by session key |
| `messages_read` | Read recent messages of a conversation |
| `messages_send` | Send a message back through the same conversation route |
| `attachments_fetch` | List non-text attachments of a message |
| `events_poll` | Poll queued conversation events since a cursor |
| `events_wait` | Wait for the next queued conversation event |
| `permissions_list_open` | List open exec/plugin approval requests |

## Verify

Run a raw MCP handshake through the same SSH path from the OpenWork host:

```bash
./scripts/probe-mcp.sh user@gateway-host "/path/to/node /path/to/openclaw/dist/index.js mcp serve"
```

Expected: an `initialize` result with `serverInfo.name = "openclaw"`, followed by a `tools/list` result containing the tools above.

## Desktop tunnel convention (port 18799)

The MCP bridge in this repo opens its **own SSH connection** (stdio) and does
not need any forwarded port. The convention below matters for desktop **UI**
clients (Control UI, overlays) on the OpenWork host:

- The OpenClaw gateway listens on loopback only (`127.0.0.1:18789` on the
  gateway host); other machines must tunnel to reach it.
- On the reference desktop (`sven-HM90`), the systemd user service
  `openclaw-tunnel.service` (linger-enabled, `Restart=always`, dedicated key
  `~/.ssh/openclaw_tunnel`) forwards `127.0.0.1:18799` → `127.0.0.1:18789`
  on the gateway host.
- Port **18799** is deliberate: the Clowy Gateway Desktop app's own tunnel
  binds local 18789 (password auth, no auto-reconnect as of 0.8.6). Separate
  ports let both tunnels run in parallel; the app tunnel is optional/fallback.
- Rule: point new desktop clients and overlays at `http://127.0.0.1:18799`.

## Security

- `messages_send` posts into **live conversations**. Only connect agents you trust, and keep the SSH key dedicated to this integration.
- Use `BatchMode=yes` and `IdentitiesOnly=yes` so the connection never falls back to passwords or unrelated keys.
- The gateway's own tool policy and approvals still apply to anything OpenClaw does; this bridge exposes conversations, not shell access.
- No ports are opened; the only network path is SSH.

## License

Dual-licensed — choose either:

- [PolyForm Noncommercial License 1.0.0](LICENSE) — free for noncommercial use; commercial use requires separate permission from the copyright holder.
- [MIT License](LICENSE-MIT) — permissive alternative.

Copyright (c) 2026 Sven Hotzkow