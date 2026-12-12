# Cloudflare and Supabase MCP setup

This runbook connects Claude Code or Codex to the official hosted MCP servers for
interactive development. Start with a dedicated development account/project and
read-only access. Keep production credentials and data out of these sessions.

## Before connecting

1. Sign in to Cloudflare in a browser at [dash.cloudflare.com](https://dash.cloudflare.com/).
   Check which account and zones you can access. Ask an account administrator to
   grant only the read permissions needed for the development account and services.
   Cloudflare's MCP OAuth screen asks you to choose permissions. Do not approve
   write, deploy, DNS edit, security, or billing permissions for this setup. If the
   screen cannot limit the grant to read-only access, stop and use the CLI fallback
   below for read-only inspection.
2. Sign in to [Supabase](https://supabase.com/dashboard) and use an existing
   dedicated development project (made with the
   [Supabase setup guide](setup/SUPABASE.md)). Copy its project reference from the project
   settings; it is an identifier, not a credential. Do not create an account,
   project, branch, or paid resource as part of MCP setup. Ask an administrator to
   provision the development project and grant the narrowest suitable project
   role separately.
3. Keep both clients in interactive approval mode. Do not enable hooks or rules
   that automatically approve MCP requests. OAuth opens a browser for you to sign
   into each provider and approve the requested access; the clients store the
   resulting authorization locally. Never copy access tokens into Git, this guide,
   a prompt, or a terminal command. Do not save credentials in project config.

## Claude Code

Run these commands in the repository. They configure user-local MCP entries, not
tracked project files.

1. Add Cloudflare's official API server:

   ```sh
   claude mcp add --scope user --transport http cloudflare https://mcp.cloudflare.com/mcp
   ```

   What it does: registers Cloudflare's hosted API and documentation tools.
2. Add Supabase's official server, replacing `YOUR_DEV_PROJECT_REF` with the
   development project's reference:

   ```sh
   claude mcp add --scope user --transport http supabase 'https://mcp.supabase.com/mcp?project_ref=YOUR_DEV_PROJECT_REF&read_only=true&features=database,docs'
   ```

   What it does: locks the connection to one project, makes database SQL
   read-only, and enables only database and documentation tools. Project scoping
   disables Supabase account-management tools.
3. In Claude Code, run `/mcp`, select each server, and choose **Authenticate**.
   Complete the Cloudflare and Supabase browser sign-ins yourself. Review the
   permissions before approving. Restart Claude Code if either server is not
   detected.
4. Check the connection from Claude Code by asking it to use MCP tools to:
   - call Cloudflare `whoami`, then make a read-only request to list visible
     accounts; and
   - list tables in the named Supabase development project.

   Confirm the account/project is the intended development target. Do not ask it
   to run SQL other than a read-only query. `/mcp` shows whether the servers are
   connected; `claude mcp list` also reports configured server status.

## Codex

Run these commands in a terminal. Codex stores these entries in its user config.

1. Add Cloudflare's official API server:

   ```sh
   codex mcp add cloudflare --url 'https://mcp.cloudflare.com/mcp'
   ```

   What it does: registers Cloudflare's hosted API and documentation tools.
2. Add the project-scoped, read-only Supabase server, replacing
   `YOUR_DEV_PROJECT_REF` with the development project's reference:

   ```sh
   codex mcp add supabase --url 'https://mcp.supabase.com/mcp?project_ref=YOUR_DEV_PROJECT_REF&read_only=true&features=database,docs'
   ```

   What it does: locks the connection to one project, makes database SQL
   read-only, and enables only database and documentation tools. Project scoping
   disables Supabase account-management tools.
3. Sign in to both servers interactively:

   ```sh
   codex mcp login cloudflare
   codex mcp login supabase
   ```

   Complete each provider's browser sign-in and review its permissions yourself.
   Codex keeps the OAuth authorization locally; do not copy it into prompts or
   repository files.
4. In Codex, run `/mcp` (or `codex mcp list` in a terminal) and check that both
   servers are connected. Ask Codex to call Cloudflare `whoami` and make a
   read-only request to list visible accounts, then list tables in the named
   Supabase development project. Confirm the targets before proceeding.

## What to use MCP for, and what needs your approval

MCP can inspect Cloudflare account and development-service settings, search
Cloudflare documentation, inspect Supabase development schemas and migrations,
read project logs, and suggest configuration or code changes. A tool being
available does not make its action safe. Supabase read-only mode restricts SQL,
but it does not replace client approval or the provider's permissions. Cloudflare
offers a broad API server, so restrict OAuth permissions at sign-in and account
level.

The agent may prepare a proposed change for review. You must make and approve any
new account, project, or branch creation; billing or paid-resource choice;
production access or write; schema/data migration; deployment; DNS/security
change; or secret entry. Keep approval prompts enabled and inspect each requested
tool and target before allowing it. Never put secret values in prompts or tool
arguments. Production mutation, secret changes, billing changes, and automatic
account creation are outside this setup.

## CLI fallback

If a client cannot connect to MCP, use the vendor CLI for read-only inspection.
Install each CLI from its official documentation and sign in interactively; do
not create API tokens for this fallback.

1. For Cloudflare, use `wrangler login`, then `wrangler whoami` to check the
   signed-in identity. Inspect the development account in the Cloudflare
   dashboard. Do not run deploy, secret, DNS, or configuration write commands.
2. For Supabase, use `supabase login`, then `supabase projects list` to identify
   the development project. Inspect its schema in the dashboard. Do not run
   database push, migration, branch, or project-creation commands.

CLI authentication may be broader than one project; verify the selected target
and do not use the CLI against production for this setup.

## Connection check status

The factory runner used for this guide has no Cloudflare or Supabase OAuth session
and cannot complete the providers' interactive browser authorization. Therefore
neither live connection check was run here. The owner must complete the steps
above in the intended Claude Code and Codex runners and confirm the displayed
development account/project before relying on the connections.

## Official references

- [Cloudflare's own MCP servers](https://developers.cloudflare.com/agents/model-context-protocol/cloudflare/servers-for-cloudflare/)
- [Supabase MCP server](https://supabase.com/docs/guides/ai-tools/mcp)
- [Codex MCP servers](https://developers.openai.com/codex/mcp/)
- [Claude Code MCP](https://code.claude.com/docs/en/mcp)
- [Wrangler CLI](https://developers.cloudflare.com/workers/wrangler/)
- [Supabase CLI](https://supabase.com/docs/guides/cli)
