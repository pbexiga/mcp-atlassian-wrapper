# mcp-atlassian-wrapper

Connects AI tools to Jira and Confluence via
[mcp-atlassian](https://github.com/sooperset/mcp-atlassian). Supports Jira and
Confluence in any combination of Data Center and Cloud editions.

Credentials live in a single `.env` file. Rotate a token once and every AI tool
picks it up automatically on next start — no changes to individual tool configs.

---

## Prerequisites

**uv** — install once, never think about it again:

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

uv installs to `~/.local/bin`. Make sure it's on your PATH:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

To make this permanent, add that line to your shell config:

```bash
# zsh (default on macOS)
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc

# bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

Verify it works:

```bash
uvx --version
```

---

## Quick start

```bash
cp .env.example .env
# edit .env — fill in your URLs and credentials
chmod +x start.sh start-server.sh
```

That's it. Point your AI tool at `start.sh` and you're done.

---

## Connecting AI tools

See [CLIENT.md](CLIENT.md) for how to connect Claude Desktop, Claude Code, Cursor,
Windsurf, OpenCode, and scripts to both local and server mode.

---

## Authentication

Each service (Jira, Confluence) uses one authentication method depending on whether
it's a Data Center or Cloud deployment. You can mix — e.g. Jira Data Center and
Confluence Cloud in the same `.env`.

### Jira Data Center — Personal Access Token

Generate a PAT: Jira → avatar → **Profile** → **Personal Access Tokens** → **Create token**

```bash
JIRA_URL=https://jira.your-company.com
JIRA_PERSONAL_TOKEN=your_pat_here
```

### Jira Cloud — API Token

Generate a token: [id.atlassian.com/manage-profile/security/api-tokens](https://id.atlassian.com/manage-profile/security/api-tokens)

```bash
JIRA_URL=https://your-company.atlassian.net
JIRA_USERNAME=your.email@company.com
JIRA_API_TOKEN=your_api_token_here
```

### Confluence Data Center — Personal Access Token

Generate a PAT from your Confluence profile (same process as Jira DC):

```bash
CONFLUENCE_URL=https://confluence.your-company.com
CONFLUENCE_PERSONAL_TOKEN=your_pat_here
```

### Confluence Cloud — API Token

Uses the same Atlassian account API token as Jira Cloud:

```bash
CONFLUENCE_URL=https://your-company.atlassian.net/wiki
CONFLUENCE_USERNAME=your.email@company.com
CONFLUENCE_API_TOKEN=your_api_token_here
```

---

## One Jira, one Confluence per instance

Each server instance supports exactly one Jira and one Confluence. You cannot
point a single instance at two different Jira servers simultaneously.

If you need to mix Data Center and Cloud in server mode, see
[Mixing DC and Cloud in server mode](#mixing-dc-and-cloud-in-server-mode) below.

---

## Server mode

A single shared instance runs on internal infra. Team members connect over HTTP —
no local scripts or credentials needed on each machine. Actions in Jira/Confluence
are attributed to the service account in `.env.server`.

### Starting the server

```bash
cp .env.server.example .env.server
# edit .env.server — use a service account, not a personal token

./start-server.sh               # default port 9000
PORT=8080 ./start-server.sh    # custom port
```

### Deployment options

**Background process:**
```bash
nohup ./start-server.sh > mcp.log 2>&1 &
```

**systemd service:**
```ini
[Unit]
Description=Atlassian MCP Server
After=network.target

[Service]
ExecStart=/absolute/path/to/atlassian-mcp/start-server.sh
Restart=on-failure
WorkingDirectory=/absolute/path/to/atlassian-mcp

[Install]
WantedBy=multi-user.target
```

**Behind nginx (recommended for production — always use TLS):**

The server uses streaming responses, so nginx must be configured with buffering
disabled and a long read timeout — otherwise responses will be delayed or connections
will drop.

```nginx
location /mcp {
  proxy_pass http://localhost:9000;
  proxy_http_version 1.1;
  proxy_set_header Host $host;
  proxy_set_header Connection "";
  proxy_buffering off;        # required — buffering breaks streaming
  proxy_cache off;
  proxy_read_timeout 86400s;  # required — MCP connections are long-lived
  chunked_transfer_encoding off;
}
```

### Connecting to the server — Claude Desktop

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp"
    }
  }
}
```

### Connecting to the server — Claude Code

```bash
claude mcp add atlassian --transport http https://mcp.internal.your-company.com/mcp
```

### Connecting to the server — Cursor / Windsurf

```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp"
    }
  }
}
```

---

## Running the server without credentials (per-user mode)

By default the server uses whatever credentials are in `.env.server`. But you can
run it with no credentials at all — just a URL — and have each client pass their
own token in the request header. This way the server holds no secrets and each
person authenticates as themselves, preserving the audit trail in Jira/Confluence.

To run in per-user mode, leave the token vars out of `.env.server`:

```bash
# .env.server — per-user mode, no tokens
JIRA_URL=https://jira.your-company.com
CONFLUENCE_URL=https://your-company.atlassian.net/wiki
READ_ONLY_MODE=true
TOOLSETS=default
STATELESS=true
```

Each client then passes their own token in the MCP config:

**Jira Data Center (PAT):**
```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Token YOUR_JIRA_PAT"
      }
    }
  }
}
```

**Confluence Cloud (API token):**
```json
{
  "mcpServers": {
    "atlassian": {
      "url": "https://mcp.internal.your-company.com/mcp",
      "headers": {
        "Authorization": "Bearer YOUR_CONFLUENCE_API_TOKEN"
      }
    }
  }
}
```

---

## Mixing DC and Cloud in server mode

When running a server with both Jira Data Center and Confluence Cloud, each service
needs its own authentication. Since a client can only send one `Authorization` header,
the solution is two MCP entries pointing at the same server — one per service:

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

Each service authenticates independently while sharing one server instance. Actions
are attributed to each user individually in both Jira and Confluence.

In **local mode** this isn't needed — your `.env` handles both services with their
own auth methods automatically.

---

## Configuration

See `.env.example` for the full list with inline comments. The key options:

### Read-only mode

```bash
READ_ONLY_MODE=true
```

Blocks all write operations. Start here and disable when you need to:
- Create or update Jira issues
- Transition issues between statuses
- Add comments or worklogs
- Create or update Confluence pages
- Upload attachments

### Toolsets

Controls which of the 72 available tools are exposed to the AI:

```bash
TOOLSETS=default              # core tools — issues, fields, comments, transitions, pages
TOOLSETS=default,jira_agile  # adds boards and sprints
TOOLSETS=all                  # all 72 tools
```

Set this explicitly — from v0.22.0, unset `TOOLSETS` will default to `default`
rather than `all`, so being explicit avoids surprises when upgrading.

### Project and space filtering

```bash
JIRA_PROJECTS_FILTER=PROJ,DEV      # only these Jira projects are visible
CONFLUENCE_SPACES_FILTER=DEV,TEAM  # only these Confluence spaces are visible
```

Recommended for large instances — limits scope and improves performance.

---

## Token rotation

Update the token in `.env` (local) or `.env.server` (server) and restart.
No changes needed to any AI tool config.
