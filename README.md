# zaikan-mcp

[![zaikan MCP connector](https://glama.ai/mcp/connectors/io.github.hs-yuan/zaikan-mcp/badges/score.svg)](https://glama.ai/mcp/connectors/io.github.hs-yuan/zaikan-mcp)
[![hs-yuan/zaikan-mcp MCP server](https://glama.ai/mcp/servers/hs-yuan/zaikan-mcp/badges/score.svg)](https://glama.ai/mcp/servers/hs-yuan/zaikan-mcp)

Remote [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) server for **pay-as-you-go AI image generation, image editing, background/watermark removal, and video generation** — no monthly subscription required.

Connect **Claude Code**, **Claude Desktop**, **Cursor**, **Windsurf**, **Cline**, **n8n**, **Dify**, or any Streamable HTTP MCP client straight to [zaikan.design](https://www.zaikan.design).

- **Website & Web Studio**: https://www.zaikan.design
- **API Keys & Console**: https://www.zaikan.design/agent
- **MCP Endpoint (Streamable HTTP)**: `https://api.zaikan.design/mcp/v1`
- **REST API Base**: `https://api.zaikan.design/v1`
- **Live Agent Docs (no auth)**: https://api.zaikan.design/mcp/docs
- **Guides**: [English](./guides/mcp-guide-en.md) · [中文](./guides/mcp-guide-zh.md) · [Quickstart script](./examples/curl-quickstart.sh)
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

1. Create an account at [zaikan.design](https://www.zaikan.design) and open [zaikan.design/agent](https://www.zaikan.design/agent).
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

## Zaikan MCP 1.1.0

The full catalog has **24 tools** (plus `initialize` instructions, MCP `prompts/list` templates `zaikan_plan` / `zaikan_continue` / `zaikan_recover` / `zaikan_sketch_to_video`, and `resources/read` runbooks). Use `tools/list` to discover the tools currently enabled and `list_models` to check available models. The server release is independent of the date-based protocol version negotiated in `initialize`.

- **Step-by-step walkthrough (EN)**: https://www.zaikan.design/en/guides/walkthrough
- **Cross-device Handoff & Sketch Blocking**: Plan 1–8 multi-shot drafts (including `layout` placement/motion blocking and two-stage `sketch_to_video` flows) with `plan_creation`, save private cross-device handoffs via `save_project` (`Gen` for images, `Video` for videos), and resume them in web Works view, Infinite Canvas, DeepSeek Harness plugin (`dsh-zaikan-image` `v1.18.1` ZIP / `v1.16.0` npm), or Agent with `list_projects` and `get_project`.
- **Official Client Bundles** (`https://www.zaikan.design/agent`): Ready-to-install packages for [Claude Code](https://www.zaikan.design/integrations/zaikan-claude-code.zip), [Codex](https://www.zaikan.design/integrations/zaikan-codex.zip), [Agent Kit (Cursor / Copilot / VS Code)](https://www.zaikan.design/integrations/zaikan-agent-kit.zip), [Hermes Agent](https://www.zaikan.design/integrations/zaikan-hermes.zip), [WorkBuddy](https://www.zaikan.design/integrations/zaikan-workbuddy.zip), [n8n](https://www.zaikan.design/integrations/zaikan-n8n.zip), [Dify](https://www.zaikan.design/integrations/zaikan-dify.zip), [DeepSeek Harness](https://www.zaikan.design/integrations/zaikan-deepseek-harness.zip), and [Standalone Agent Skill](https://www.zaikan.design/integrations/zaikan-skill.zip).

### Query & planning tools

| Tool | Description |
| --- | --- |
| `list_models` | List available image, video, and editing models with pricing and 24h health status |
| `quote_image` | Estimate exact credit cost for an image task (`model_id`, `quality`, `ratio`, `reference_images`) |
| `quote_video` | Estimate exact credit cost and billing mode (per-clip or per-second) for a video task |
| `get_wallet_balance` | Check paid credits, trial credits, total balance, and expiry |
| `list_recent_assets` | List recently created image/video assets (`limit`: 1–50) |
| `plan_creation` | Pre-validate 1–8 image/video draft specs (`items`, optional `layout` & `sketch_to_video`) and calculate known credit estimates without saving or charging |
| `save_project` | Save a private cross-device handoff (`name`, optional `brief`, `items`, pinned `assets` versions) returning `studio_url` and `board_url` |
| `list_projects` | List recent private handoff projects (`limit`, `offset`) |
| `get_project` | Read a saved handoff project and pinned asset versions without issuing signed download links |
| `lookup_task` | Recover a missing `taskId` using the submitting API key and original `idempotency_key`. A null result is inconclusive. |
| `get_task_status` | Poll the original task with the submitting key and matching scope. Read the actual output version, progress and credit adjustments. |
| `diagnose_task` | Use the submitting key and original scope to retrieve saved asset IDs, versions and the recommended next step. |
| `get_asset_version` | Supply an owned image or video’s `asset_id` and `version` to renew its private file link and open the exact version on the canvas. |

### Recover a job and continue on the canvas

1. Save the unique `idempotency_key` before submitting. If the response is lost, call `lookup_task` with that same key and the original API credential. If `taskId` is null, wait and check again. Never submit another job just to check progress.
2. Pass `taskId` as `task_id` to `get_task_status` every 10–30 seconds. On failure, call `diagnose_task` before considering a new quote. The original credential must still have the task’s scope.
3. Keep `asset.id` and `asset.version`, even if `latestVersion` is higher. For saved diagnosis results, take `outputs[i].assetId` and `outputs[i].version`. Use `get_asset_version` with that pair. Keep the five-minute `asset.url` private. Sign in with the owning account to open `asset.board_url` on the [infinite canvas](https://www.zaikan.design/board). If a version is unavailable, ask the user for a replacement.

Zaikan generates media without automatically interpreting video. The user's chosen model should work within its capabilities and permissions. If it cannot watch a clip, ask for a description or selected frames. Identify the frames actually seen and never invent motion or sound. [Example requests](./guides/mcp-guide-en.md#recover-a-job-and-open-a-specific-version) show the full recovery path.

### Prompt optimization

Use `optimize_prompt` with an image or video model and its corresponding scope. First send `mode=quote` and `model_id`. For a preview, pass `mode=preview`, the model, `prompt`, the quoted `expected_credits` and a unique `idempotency_key`. Confirm any charge before requesting the draft.

Optional `visuals` accepts up to four thumbnails with `role`, one-based `index` and a JPEG, PNG or WebP data URL in `data`. Each side must be at most 512 pixels. Send a still from each video. See the [examples and recovery rules](./guides/mcp-guide-en.md#prompt-previews-and-task-recovery).

### Upload tool

`upload_file` accepts a public HTTPS `source_url` or base64 / data URL in `data`. Use PNG, JPEG or WebP up to 10 MB. Temporary storage lasts two hours. The signed `url` is valid for five minutes. Check `maxReferenceImages`. For two images, pass `reference_images: 2` to `quote_image` or `quote_video` and `reference_images: [front.url, back.url]` to `generate_image` or `generate_video`. For a single image, `generate_image` also accepts `reference_image_url`. Do not combine the two fields.

### Confirm the total

Use the selected `model_id`, `quality`, `ratio`, `format` and `transparent` for image quotes. Set `reference_source=platform` for owned assets and `upload_file` URLs. If any image is a direct external link, set it to `external`. For generation, omit `reference_source` and replace the `reference_images` count with an ordered URL array.

Treat `samplePrice` as an example. Quote the actual video `resolution`, `aspect_ratio`, `duration_sec` and reference inputs. For per-second billing, `unitCredits` is the rate per second. Requote after changes. Once approved, use total `credits` as `expected_credits`. Create an `idempotency_key` per job and reuse it only for identical retries.

### Task tools

| Tool | Scope | Required args | Description |
| --- | --- | --- | --- |
| `generate_image` | `gen` | `prompt` | Generate images from text or reference images (`ratio`, `quality`: `1k`/`2k`/`4k`, `model_id`) |
| `edit_image` | `gen` | `image_url`, `instruction` | Edit an image with natural language instructions |
| `canvas_edit` | `gen` | `asset_id`, `action` | Multi-step canvas edit (prompt, markup, annotations, resize, white background); supports `quote` then `apply` |
| `remove_background` | `clean` | `image_url` | Remove image background and return a transparent PNG |
| `clean_for_listing` | `clean` | `image_url` | Product-listing pipeline (`remove_text`, `remove_watermark`, `bg_white`, `upscale`) |
| `canvas_clean` | `clean` | `asset_id`, `action` | Background removal, mask erase, text/watermark removal, 4x upscale, and deblur |
| `generate_video` | `video` | `model_id`, `resolution`, `duration_sec`, `prompt` | Generate AI videos (up to 60s depending on model) with optional reference images, videos, audio, or first/last frames |
| `upscale_video` | `video` | `video_url`, `resolution`, `expected_credits`, `idempotency_key` | Upscale an uploaded 3–180s MP4. Quote `tool/t09` via `quote_video`. Audio is kept by default. |
| `clean_video_watermark` | `video` | `video_url`, `duration_sec` | Remove watermarks from authorized videos (≤30s; optional normalized `box: {x, y, w, h}`) |

## DeepSeek Harness plugin

The [companion plugin](https://www.npmjs.com/package/dsh-zaikan-image) supports images, videos and an infinite canvas. Select a card to compare versions, create a branch or add a reference to your current chat draft. In the web profile, run `dsh plugin --profile web add dsh-zaikan-image@latest` and restart Harness. For ZIP installs, follow these steps.

1. Download [zaikan-deepseek-harness.zip](https://www.zaikan.design/integrations/zaikan-deepseek-harness.zip) and unzip it.
2. In **Plugins → Add plugin**, select the extracted `dsh-zaikan-image` directory.
3. Save a key in the plugin settings with `gen` for images, `video` for video and `clean` for cleanup as needed. Run `/zaikan-check` in the main chat. Video and infinite canvas submissions each require confirmation.

## Good to know

- **Download links expire in five minutes.** Use the complete returned link, including the version. Use `get_asset_version` to refresh the same file while it remains available.
- **Quote safety**: Always call `quote_image` / `quote_video` before submitting paid jobs, pass `expected_credits`, and reuse the same `idempotency_key` when retrying.
- Upload local MP4 references via `POST /v1/uploads/presign` and `PUT` the bytes to the returned `uploadUrl` so duration can be checked. `upload_file` handles images only.
- **Authorized content only**: Watermark removal is strictly for media you own or have permission to edit. Please follow applicable AIGC labeling laws when publishing outputs.
- **Protocol compatibility**: Supports MCP Streamable HTTP (`2024-11-05` / `2025-03-26` / `2025-06-18` / `2025-11-25`), single & batch JSON-RPC, `Mcp-Session-Id`, JSON/SSE responses, `GET → 405`, and `DELETE → 204`.

## License

Documentation and configuration templates in this repository are released under the [MIT License](./LICENSE).
