#!/bin/bash
# start.sh — Launch mcp-atlassian in local stdio mode.
# Called automatically by Claude Desktop and other MCP clients.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[ ! -f "$SCRIPT_DIR/.env" ] && { echo "❌ .env not found. Copy .env.example → .env and fill in your credentials." >&2; exit 1; }
! command -v uvx &>/dev/null && {
  echo "❌ uvx not found." >&2
  echo "   Install uv: curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
  echo "   Then add to your PATH: export PATH=\"\$HOME/.local/bin:\$PATH\"" >&2
  echo "   To make it permanent, add the above line to your ~/.zshrc or ~/.bashrc" >&2
  exit 1
}

set -a; source "$SCRIPT_DIR/.env"; set +a

[ -z "$JIRA_URL" ] && [ -z "$CONFLUENCE_URL" ] && { echo "❌ Set JIRA_URL or CONFLUENCE_URL in .env" >&2; exit 1; }

exec uvx mcp-atlassian
