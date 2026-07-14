# My Big Beautiful Org Plugins

This repository contains plugin packages managed by [Speakeasy](https://getgram.ai). Each plugin bundles MCP servers for distribution via Claude Code, Cursor, and Codex marketplaces.

## How this repo works

- **Read-only access.** Collaborators are granted pull permission only. You can clone and inspect the repository, but you cannot push to it.
- **Auto-managed by Speakeasy.** Each publish from the Speakeasy dashboard overwrites this repository's contents. Any manual edits, new branches, or local commits will be discarded on the next publish — make changes in Speakeasy instead.

> **Required:** install the `my-big-beautiful-org-observability` plugin alongside any feature plugins to enable Speakeasy observability. Without it, your team will install MCP servers but tool events will not be reported to your Speakeasy dashboard.

## Installation

### Claude Code

1. Go to your organization's [Claude admin console](https://claude.ai)
2. Navigate to **Settings → Plugin Marketplaces**
3. Click **Add Marketplace** and paste this repository's URL
4. Plugins will be automatically available to members of your organization

Mark the `my-big-beautiful-org-observability` plugin as required so observability is on by default for all team members:

```json
{
  "plugins": {
    "required": ["my-big-beautiful-org-observability@my-big-beautiful-org-speakeasy"]
  }
}
```

### Cursor

1. Open your team's [Cursor dashboard](https://cursor.com/dashboard)
2. Navigate to **Settings → Plugins → Import**
3. Paste this repository's URL to import the marketplace
4. Plugins will be available to team members

In Cursor's team marketplace settings, mark the `my-big-beautiful-org-observability-cursor` plugin as required so observability is on by default for all team members.

### Codex

Add this repository as a plugin marketplace from the Codex CLI:

```
codex plugin marketplace add <this-repo-url>
```

Then list available plugins with `codex /plugins` and install the ones you want.
Plugins that need authentication will prompt for any required environment variables on install.
