# Generate Images and Videos Directly in Claude & Cursor via MCP (Pay-As-You-Go, No Subscription)

If you work inside **Claude Code**, **Cursor**, **Windsurf**, or **n8n**, switching back to a browser tab every time you need a hero image, a transparent cutout, a quick edit, or a short video breaks flow fast — and most AI media platforms lock you into a monthly subscription even if you only generate a handful of assets a week.

In this guide, I'll show how to wire up **remote MCP (Streamable HTTP)** so your coding agent can discover models, quote the exact credit cost before spending anything, generate/edit images and videos, and poll results directly inside your client.

> **Disclosure:** I built the hosted service used below — [zaikan](https://zaikan.design). I'm sharing it here because it solves three things that annoyed me about existing image/video integrations: **no monthly subscription**, **upfront price quotes with `expected_credits` guardrails**, and a **free simulated test key (`im_test_...`)** so you can debug your MCP setup without burning credits.

---

## What you get

- **14 MCP tools** over Streamable HTTP (`https://api.zaikan.design/mcp/v1`)
- **Pay-as-you-go pricing** (no subscription, credits never expire):
  - USD: **`$1 = 400 credits`**, starting at **`$5`** one-time (via Creem; taxes shown before checkout)
  - CNY: **`¥1 = 100 credits`** (`¥1–¥10,000`)
- **Auto-refunds** if a task fails, times out, or is rejected by moderation
- **Scoped API keys** (`clean`, `gen`, `video`) + configurable daily task caps (`1–100,000`, resets `00:00 UTC`)
- **Shared library** — everything created via MCP also shows up in the web Studio with append-only version history for edits

---

## 1. Create an API key (start with Test mode)

1. Sign up at [zaikan.design](https://zaikan.design) and open [zaikan.design/agent](https://zaikan.design/agent).
2. Click **New key**.
3. Pick **Test (`im_test_...`)** first — test keys return simulated responses with zero credit charge so you can verify your client safely before switching to `im_live_...`.
4. Enable only the scopes you need (`gen`, `clean`, and/or `video`) and set a daily cap.
5. Copy the key right away (it's shown once). Never paste real keys into chat prompts or commit them to Git.

---

## 2. Connect your MCP client

Endpoint: `https://api.zaikan.design/mcp/v1`  
Compatible with MCP protocol revisions `2024-11-05`, `2025-03-26`, `2025-06-18`, and `2025-11-25` (single/batch JSON-RPC, `Mcp-Session-Id`, JSON/SSE responses). Both `Authorization: Bearer ...` and `X-Api-Key: ...` are supported.

### Claude Code

```bash
claude mcp add --transport http zaikan "https://api.zaikan.design/mcp/v1" \
  --header "Authorization: Bearer im_live_YOUR_API_KEY"
```

### Cursor (`.cursor/mcp.json`)

```json
{
  "mcpServers": {
    "zaikan": {
      "type": "http",
      "url": "https://api.zaikan.design/mcp/v1",
      "headers": {
        "Authorization": "Bearer im_live_YOUR_API_KEY"
      }
    }
  }
}
```

### Claude Desktop (`claude_desktop_config.json`)

```json
{
  "mcpServers": {
    "zaikan": {
      "command": "npx",
      "args": [
        "-y",
        "mcp-remote",
        "https://api.zaikan.design/mcp/v1",
        "--header",
        "Authorization: Bearer im_live_YOUR_API_KEY"
      ]
    }
  }
}
```

### Windsurf / Cline / Cherry Studio / Dify / n8n

```json
{
  "mcpServers": {
    "zaikan": {
      "url": "https://api.zaikan.design/mcp/v1",
      "headers": {
        "Authorization": "Bearer im_live_YOUR_API_KEY"
      }
    }
  }
}
```

### Quick sanity check with `curl`

```bash
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_test_YOUR_TEST_KEY" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
```

---

## 3. Recommended agent workflow (quote before spending)

Instead of letting an agent fire blind generation calls, the toolset is designed around a 4-step loop:

1. **Discover models & live health:** call `list_models` to inspect available image/video/editing models, parameter limits, and 24-hour status.
2. **Quote first (free):**
   - `quote_image` with `model_id`, `quality`, `ratio`, and `reference_images`
   - `quote_video` with `model_id`, `resolution`, and `duration_sec` (returns exact credits and whether billing is per-clip or per-second)
3. **Submit safely:** pass the quoted `credits` as `expected_credits` plus a unique `idempotency_key` (8–64 chars, reused on retries). If pricing changed between quote and submission, the request stops before any credits are charged.
   - Image generation & edits: `generate_image`, `edit_image`, `canvas_edit`
   - Cleanup & enhancement: `remove_background`, `clean_for_listing`, `canvas_clean`, `clean_video_watermark`
   - Video generation: `generate_video`
4. **Poll until done:** call `get_task_status` every 10–30 seconds with `task_id`. Completed jobs return a signed download path (`/v1/files/{assetId}?token=...`).

---

## Honest caveats before you integrate

- **Signed download links expire in 5 minutes.** Have your agent save or upload outputs promptly (copies also remain in your web asset library until their displayed expiry date).
- **Video limits:** AI video generation supports up to 60 seconds depending on the chosen model. Reference videos must be uploaded to zaikan so duration can be verified accurately. Video watermark removal is capped at 30 seconds and restricted to media you own or have permission to edit.
- **Publish disclosures:** Follow applicable AIGC labeling rules when publishing generated or edited assets.

---

## Links

- **Public agent-readable docs (no auth):** https://api.zaikan.design/mcp/docs
- **Key management console:** https://zaikan.design/agent
- **Config templates & README:** [zaikan-mcp](../README.md)

If you hit any MCP compatibility quirk with a specific client, drop a comment or open an issue — happy to test and fix it.
