# zaikan-mcp

[![zaikan MCP connector](https://glama.ai/mcp/connectors/design.zaikan.api/zaikan/badges/score.svg)](https://glama.ai/mcp/connectors/design.zaikan.api/zaikan)

Remote [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) server for **pay-as-you-go AI image generation, image editing, background/watermark removal, and video generation** — no monthly subscription required.

Connect **Claude Code**, **Claude Desktop**, **Cursor**, **Windsurf**, **Cline**, **n8n**, **Dify**, or any Streamable HTTP MCP client straight to [zaikan.design](https://zaikan.design).

- **Website & Web Studio**: https://zaikan.design
- **API Keys & Console**: https://zaikan.design/agent
- **MCP Endpoint (Streamable HTTP)**: `https://api.zaikan.design/mcp/v1`
- **REST API Base**: `https://api.zaikan.design/v1`
- **Live Agent Docs (no auth)**: https://api.zaikan.design/mcp/docs
- **Chinese README**: [README.zh-CN.md](./README.zh-CN.md)

> This repository hosts public documentation, client configuration templates, and directory submission materials for the hosted zaikan MCP service. No secrets or application source code live here.

## Why use zaikan via MCP?

- **Pay as you go, no subscription** — Credits never expire. Top up from **$5** (`$1 = 400 credits`, one-time purchase via Creem, taxes shown before checkout) or **¥1–¥10,000** (`¥1 = 100 credits`).
- **Quote before you spend** — Dedicated `quote_image` and `quote_video` tools let your agent check the exact credit cost before running a job, then pass `expected_credits` so unexpected price changes are rejected before charging.
- **Free test mode** — Create an `im_test_...` key to verify your client workflow with simulated responses and zero credit cost before switching to `im_live_...`.
- **Scoped keys & daily caps** — Limit each key to `clean`, `gen`, and/or `video` scopes with a configurable daily task cap (`1–100,000`, resets `00:00 UTC`).
- **Shared wallet & versioned assets** — Everything generated via MCP appears in your web Studio and asset library, with append-only version history for edits.
- **Automatic refunds on failure** — Failed or timed-out tasks automatically return credits to your wallet.

## Quick start

1. Create an account at [zaikan.design](https://zaikan.design) and open [zaikan.design/agent](https://zaikan.design/agent).
2. Click **New key**, choose **Test (`im_test_...`)** first or **Live (`im_live_...`)**, pick scopes (`clean`, `gen`, `video`), and set a daily cap.
3. Copy the full secret immediately — it is only shown once.
4. Add the server to your MCP client below. **Never paste your API key into prompts or URLs.**

### Claude Code

```bash
claude mcp add --transport http zaikan "https://api.zaikan.design/mcp/v1" \
  --header "Authorization: Bearer im_live_YOUR_API_KEY"
```

### Cursor (`.cursor/mcp.json`)

See [`configs/cursor.mcp.json`](./configs/cursor.mcp.json):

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

See [`configs/claude-desktop.json`](./configs/claude-desktop.json):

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

### Generic Streamable HTTP client (Windsurf / Cline / Cherry Studio / Dify / n8n)

See [`configs/generic-mcp.json`](./configs/generic-mcp.json):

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

You can also authenticate using `X-Api-Key: im_live_YOUR_API_KEY`.

### Verify connectivity with `curl`

```bash
# 1. Initialize MCP session
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_live_YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"1.0"}}}'

# 2. List tools
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_live_YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'

# 3. Check wallet balance
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_live_YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_wallet_balance","arguments":{}}}'
```

## Available MCP tools (18)

### Query tools (no extra scope required)

| Tool | Description |
| --- | --- |
| `list_models` | List available image, video, and editing models with pricing and 24h health status |
| `quote_image` | Estimate exact credit cost for an image task (`model_id`, `quality`, `ratio`, `reference_images`) |
| `quote_video` | Estimate exact credit cost and billing mode (per-clip or per-second) for a video task |
| `get_wallet_balance` | Check paid credits, trial credits, total balance, and expiry |
| `list_recent_assets` | List recently created image/video assets (`limit`: 1–50) |
| `get_task_status` | Poll task progress, credit charges/refunds, and temporary download URLs (requires matching task scope) |
| `diagnose_task` | Check a task for saved outputs and recommended next step (`next=revise` only after fixing issues; no resubmission, requires matching task scope) |

### Draft & prompt preview tool

| Tool | Scope | Required args | Description |
| --- | --- | --- | --- |
| `optimize_prompt` | Model scope | `model_id` | Quote with `mode=quote`, then pass `mode=preview`, `prompt`, `expected_credits`, and unique `idempotency_key`. Optional `visuals` accepts up to 4 thumbnails (≤512 px per side) as JPEG/PNG/WebP data URLs. |

### Upload tool

`upload_file` accepts a public HTTPS `source_url` or base64 / data URL in `data`. Use PNG, JPEG or WebP up to 10 MB. Temporary storage lasts two hours. The signed `url` is valid for five minutes. Check `maxReferenceImages`. For two images, pass `reference_images: 2` to `quote_image` or `quote_video` and `reference_images: [front.url, back.url]` to `generate_image` or `generate_video`. For a single image, `generate_image` also accepts `reference_image_url`. Do not combine the two fields.

### Task tools

| Tool | Scope | Required args | Description |
| --- | --- | --- | --- |
| `generate_image` | `gen` | `prompt` | Generate images from text or reference images (`ratio`, `quality`: `1k`/`2k`/`4k`, `model_id`) |
| `edit_image` | `gen` | `image_url`, `instruction` | Edit an image with natural language instructions |
| `canvas_edit` | `gen` | `asset_id`, `action` | Multi-step canvas edit (prompt, markup, annotations, resize, white background); supports `quote` then `apply` |
| `remove_background` | `clean` | `image_url` | Remove image background and return a transparent PNG |
| `clean_for_listing` | `clean` | `image_url` | Product-listing pipeline (`remove_text`, `remove_watermark`, `bg_white`, `upscale`) |
| `canvas_clean` | `clean` | `asset_id`, `action` | Background removal, mask erase, text/watermark removal, 4x upscale, and deblur |
| `generate_video` | `video` | quote params + `prompt` | Generate AI videos (up to 60s depending on model) with optional reference images, videos, audio, or first/last frames |
| `upscale_video` | `video` | `video_url`, `resolution`, `expected_credits`, `idempotency_key` | Upscale an uploaded 3–180s MP4. Quote `tool/t09` via `quote_video`. Audio is kept by default. |
| `clean_video_watermark` | `video` | `video_url`, `duration_sec` | Remove watermarks from authorized videos (≤30s; optional normalized `box: {x, y, w, h}`) |

## DeepSeek Harness plugin

If you use DeepSeek Harness, you can also install the companion plugin directly:

1. Download [zaikan-deepseek-harness.zip](https://zaikan.design/integrations/zaikan-deepseek-harness.zip) and unzip it.
2. In **Plugins → Add plugin**, select the extracted `dsh-zaikan-image` directory.
3. Save an API key with `gen` (and optionally `clean`) scope inside the plugin settings.

## Good to know

- **Download URL expiry**: Signed result download links (`/v1/files/{assetId}?token=...`) stay valid for **5 minutes**. Save or re-host files promptly.
- **Quote safety**: Always call `quote_image` / `quote_video` before submitting paid jobs, pass `expected_credits`, and reuse the same `idempotency_key` when retrying.
- **Reference videos**: Must be uploaded to zaikan so duration can be verified accurately before billing.
- **Authorized content only**: Watermark removal is strictly for media you own or have permission to edit. Please follow applicable AIGC labeling laws when publishing outputs.
- **Protocol compatibility**: Supports MCP Streamable HTTP (`2024-11-05` / `2025-03-26` / `2025-06-18` / `2025-11-25`), single & batch JSON-RPC, `Mcp-Session-Id`, JSON/SSE responses, `GET → 405`, and `DELETE → 204`.

## License

Documentation and configuration templates in this repository are released under the [MIT License](./LICENSE).
