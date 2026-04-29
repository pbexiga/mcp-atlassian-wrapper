# Connecting to mcp-atlassian-wrapper

This guide covers how to connect AI tools to the MCP server, whether running
locally or as a shared server on internal infra.

---

## Local mode vs server mode

**Local mode** — each person runs `start.sh` on their own machine. The AI tool
manages the process automatically. Your `.env` holds your personal credentials and
all Jira/Confluence actions are attributed to you.

**Server mode** — a shared instance runs on internal infra via `start-server.sh`.
Team members connect over HTTP — no local scripts or credentials needed per machine.

Server mode has two variants:
- **With credentials in `.env.server`** — the server authenticates using a service
  account. All actions appear under that account in Jira/Confluence.
- **Without credentials (per-user mode)** — the server holds only URLs, no tokens.
  Each client passes their own token in the request header. Actions are attributed
  to each individual. Better audit trail, recommended for SOX environments.

---

## Local mode

### Claude Desktop

Config file:
- macOS: `~/Library/Application Support/Claude/claude_desktop_config.json`
- Windows: `%APPDATA%\Claude\claude_desktop_config.json`
- Linux: `~/.config/Claude/claude_desktop_config.json`

```json
{
  "mcpServers": {
    "atlassian": {
      "command": "/absolute/path/to/atlassian-mcp/start.sh",
      "args": []
    }
  }
}
```

Restart Claude Desktop after saving.

### Claude Code

```bash
claude mcp add atlassian /absolute/path/to/atlassian-mcp/start.sh
```

### Cursor / Windsurf

Add to your editor's MCP settings file (refer to your editor's documentation
for the exact location):

```json
{
  "mcpServers": {
    "atlassian": {
      "command": "/absolute/path/to/atlassian-mcp/start.sh",
      "args": []
    }
  }
}
```

### OpenCode

Global config: `~/.config/opencode/opencode.json`
Project config: `opencode.json` in your project root

```json
{
  "mcp": {
    "atlassian": {
      "type": "local",
      "command": "/absolute/path/to/atlassian-mcp/start.sh",
      "enabled": true
    }
  }
}
```

---

## Server mode — server has credentials

The server's `.env.server` contains the credentials. Clients connect with just a URL,
no auth header needed.

### Claude Desktop

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp"
    }
  }
}
```

### Claude Code

```bash
claude mcp add atlassian --transport http https://mcp.internal.your-company.com/mcp
```

### Cursor / Windsurf

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp"
    }
  }
}
```

### OpenCode

```json
{
  "mcp": {
    "atlassian": {
      "type": "remote",
      "url": "https://mcp.internal.your-company.com/mcp",
      "enabled": true
    }
  }
}
```

---

## Server mode — per-user (no credentials on server)

The server holds only URLs. Each client passes their own token.

For Data Center, use a PAT. For Cloud, use a Bearer token from your API token.

### Claude Desktop

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_PERSONAL_ACCESS_TOKEN"
      }
    }
  }
}
```

### Claude Code

```bash
claude mcp add atlassian --transport http https://mcp.internal.your-company.com/mcp \
  --header "Authorization: Token YOUR_PERSONAL_ACCESS_TOKEN"
```

### Cursor / Windsurf

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_PERSONAL_ACCESS_TOKEN"
      }
    }
  }
}
```

### OpenCode

```json
{
  "mcp": {
    "atlassian": {
      "type": "remote",
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_PERSONAL_ACCESS_TOKEN"
      },
      "enabled": true
    }
  }
}
```

---

## Mixing DC and Cloud in server mode

Each server instance supports one Jira and one Confluence. When mixing deployment
types — e.g. Jira Data Center (PAT) and Confluence Cloud (Bearer token) — you
cannot pass both auth methods in a single MCP entry since each can only carry one
`Authorization` header.

The solution is two MCP entries pointing at the same server, each authenticating
independently:

### Claude Desktop

```json
{
  "mcpServers": {
    "jira": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_JIRA_DC_PAT"
      }
    },
    "confluence": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Bearer YOUR_CONFLUENCE_CLOUD_TOKEN"
      }
    }
  }
}
```

### OpenCode

```json
{
  "mcp": {
    "jira": {
      "type": "remote",
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_JIRA_DC_PAT"
      },
      "enabled": true
    },
    "confluence": {
      "type": "remote",
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Bearer YOUR_CONFLUENCE_CLOUD_TOKEN"
      },
      "enabled": true
    }
  }
}
```

In **local mode** this isn't needed — your `.env` handles both services with their
correct auth methods automatically.

---

## Using the MCP from scripts

The server speaks JSON-RPC over HTTP. You can call it from any script — no SDK needed.

Every request requires these headers:
```
Content-Type: application/json
Accept: application/json, text/event-stream
```

### curl

**Initialize the session:**
```bash
curl -X POST https://mcp.internal.your-company.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"script","version":"1.0"}}}'
```

**Search Jira:**
```bash
curl -X POST https://mcp.internal.your-company.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"jira_search","arguments":{"jql":"project = PROJ AND status = \"In Progress\"","limit":10}}}'
```

**Search Confluence:**
```bash
curl -X POST https://mcp.internal.your-company.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"confluence_search","arguments":{"query":"onboarding","limit":5}}}'
```

**With per-user auth:**
```bash
curl -X POST https://mcp.internal.your-company.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -H "Authorization: Token YOUR_PAT" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"jira_search","arguments":{"jql":"assignee = currentUser()","limit":5}}}'
```

### Python

```python
import requests
import json

MCP_URL = "https://mcp.internal.your-company.com/mcp"
HEADERS = {
    "Content-Type": "application/json",
    "Accept": "application/json, text/event-stream",
    # For per-user auth, add:
    # "Authorization": "Token YOUR_PAT",
}

def call_tool(name, arguments, request_id=1):
    payload = {
        "jsonrpc": "2.0",
        "id": request_id,
        "method": "tools/call",
        "params": {
            "name": name,
            "arguments": arguments
        }
    }
    response = requests.post(MCP_URL, headers=HEADERS, json=payload)
    # Response is SSE — parse the data line
    for line in response.text.splitlines():
        if line.startswith("data: "):
            return json.loads(line[6:])

# Search for open issues assigned to you
result = call_tool("jira_search", {
    "jql": "assignee = currentUser() AND status != Done",
    "limit": 10
})
issues = json.loads(result["result"]["content"][0]["text"])
for issue in issues["issues"]:
    print(f"{issue['key']}: {issue['summary']}")

# Search Confluence
result = call_tool("confluence_search", {
    "query": "deployment runbook",
    "limit": 5
})
pages = json.loads(result["result"]["content"][0]["text"])
for page in pages:
    print(f"{page['title']} — {page['url']}")
```

### List available tools

Useful for discovering what's available or verifying the server is up:

```bash
curl -X POST https://mcp.internal.your-company.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```
