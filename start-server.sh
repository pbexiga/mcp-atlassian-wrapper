#!/bin/bash
# start-server.sh — Launch mcp-atlassian as a shared network HTTP server.
# Default port: 9000. Override with: PORT=8080 ./start-server.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[ ! -f "$SCRIPT_DIR/.env.server" ] && { echo "❌ .env.server not found. Copy .env.server.example → .env.server and fill in your credentials." >&2; exit 1; }
! command -v uvx &>/dev/null && {
  echo "❌ uvx not found." >&2
  echo "   Install uv: curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
  echo "   Then add to your PATH: export PATH=\"\$HOME/.local/bin:\$PATH\"" >&2
  echo "   To make it permanent, add the above line to your ~/.zshrc or ~/.bashrc" >&2
  exit 1
}

set -a; source "$SCRIPT_DIR/.env.server"; set +a

[ -z "$JIRA_URL" ] && [ -z "$CONFLUENCE_URL" ] && { echo "❌ Set JIRA_URL or CONFLUENCE_URL in .env.server" >&2; exit 1; }

exec uvx mcp-atlassian --transport streamable-http --port "${PORT:-9000}" --stateless
