# Generate Images and Videos Directly in Claude & Cursor via MCP (Pay-As-You-Go, No Subscription)

If you work inside **Claude Code**, **Cursor**, **Windsurf**, or **n8n**, switching back to a browser tab every time you need a hero image, a transparent cutout, a quick edit, or a short video breaks flow fast — and most AI media platforms lock you into a monthly subscription even if you only generate a handful of assets a week.

In this guide, I'll show how to wire up **remote MCP (Streamable HTTP)** so your coding agent can discover models, quote the exact credit cost before spending anything, generate/edit images and videos, and poll results directly inside your client.

> **Disclosure:** I built the hosted service used below — [zaikan](https://www.zaikan.design). I'm sharing it here because it solves three things that annoyed me about existing image/video integrations: **no monthly subscription**, **upfront price quotes with `expected_credits` guardrails**, and a **free simulated test key (`im_test_...`)** so you can debug your MCP setup without burning credits.

---

## What you get

- **Zaikan MCP 1.1.0** exposes up to **20 tools** over Streamable HTTP (`https://api.zaikan.design/mcp/v1`). Use `tools/list` for current availability.
- **Pay-as-you-go pricing** (no subscription, credits never expire):
  - USD: **`$1 = 400 credits`**, starting at **`$5`** one-time (via Creem; taxes shown before checkout)
  - CNY: **`¥1 = 100 credits`** (`¥1–¥10,000`)
- **Auto-refunds** if a task fails, times out, or is rejected by moderation
- **Scoped API keys** (`clean`, `gen`, `video`) + configurable daily task caps (`1–100,000`, resets `00:00 UTC`)
- **Shared library** — everything created via MCP also shows up in the web Studio with append-only version history for edits

---

## 1. Create an API key (start with Test mode)

1. Sign up at [zaikan.design](https://www.zaikan.design) and open [zaikan.design/agent](https://www.zaikan.design/agent).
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

Zaikan generates media without automatically analyzing video. The user's selected model can interpret media only within its abilities and authorization. If it cannot view a video, ask the user to describe the action or select frames. Identify the frames you saw. Never infer motion or audio from a still.

1. **Discover models & live health:** call `list_models` to inspect available image/video/editing models, parameter limits, and 24-hour status.
   - For a reference image, call `upload_file` with a public HTTPS `source_url` or base64 `data`. A file is stored for two hours and its signed URL lasts five minutes. For images or video, quote with `reference_images: 1` and pass `reference_images: [upload.url]` when submitting.
2. **Quote first (free):**
   - `quote_image` with `model_id`, `quality`, `ratio`, and `reference_images`
   - `quote_video` with `model_id`, `resolution`, and `duration_sec` (returns exact credits and whether billing is per-clip or per-second)
3. **Submit safely:** pass the quoted `credits` as `expected_credits` plus a unique `idempotency_key` (8–64 chars, reused on retries). If pricing changed between quote and submission, the request stops before any credits are charged.
   - Image generation & edits: `generate_image`, `edit_image`, `canvas_edit`
   - Cleanup & enhancement: `remove_background`, `clean_for_listing`, `canvas_clean`, `clean_video_watermark`, `upscale_video`
   - Video generation: `generate_video`
4. **Track the original job.** Save `task.id` and use the same API key to call `get_task_status` with `task_id` every 10–30 seconds. Keep the complete signed URL returned for the output version.

---

### Quote and submission fields

Use the selected `model_id`, `quality`, `ratio`, `format` and `transparent` for image quotes. Set `reference_source=platform` for owned assets and `upload_file` URLs. If any image is a direct external link, set it to `external`. For generation, omit `reference_source` and replace the `reference_images` count with an ordered URL array.

Treat `samplePrice` as an example. Quote the actual video `resolution`, `aspect_ratio`, `duration_sec` and reference inputs. For per-second billing, `unitCredits` is the rate per second. Requote after changes. Once approved, use total `credits` as `expected_credits`. Create an `idempotency_key` per job and reuse it only for identical retries.

For video references, upload a local MP4 through `POST /v1/uploads/presign` and `PUT` the file to `uploadUrl`. Quote with `reference_videos` as a count and `reference_seconds` as the sum of individual durations rounded up. For generation, replace counts with ordered HTTPS URL arrays and omit quote-only fields such as `reference_seconds`, `prompt_length` and `frames`. For keyframe mode, quote with `frames=true`, then send `first_frame` and optionally `last_frame` without reference arrays.

### Recover a job and open a specific version

Save the original `idempotency_key` before submitting a job. The following read-only examples are `params` objects for `tools/call`. Replace the example values with your own. Use the same API key that submitted the job, with its original scope still enabled.

If the connection drops before a task ID arrives, look up the original request.

```json
{"name":"lookup_task","arguments":{"idempotency_key":"lake-video-demo-01"}}
```

If the response contains `{"taskId":null,"next":"verify"}`, wait and check again. A timeout does not establish that the request failed. Do not submit another job. If a record is found, pass the returned `taskId` as `task_id`.

```json
{"name":"get_task_status","arguments":{"task_id":"tsk_example"}}
```

Keep `asset.id` and the actual `asset.version` from the completed task. For a result recovered with `diagnose_task`, use the corresponding `outputs[i].assetId` and `outputs[i].version`. Preserve this choice and the reference order even when `list_recent_assets` shows a newer `latestVersion`.

```json
{"name":"get_asset_version","arguments":{"asset_id":"ast_example","version":2}}
```

`asset.url` is a private, five-minute file link. Refresh it with the same ID and version while available. To keep creating, sign in with the owning account and open `asset.board_url`. The infinite canvas opens that exact image or video. You can compare branches, animate an image or select a video frame. A new generation needs its own quote and approval. Ask the user to choose a replacement if a version was deleted or expired.

REST clients can use `POST /v1/tasks/lookup` with `{"idempotencyKey":"lake-video-demo-01"}` and `POST /v1/tasks/asset` with `{"assetId":"ast_example","version":2}`. Read `data.taskId` and `data.asset.board_url`, respectively.

### Prompt previews and task recovery

Pass these objects as `params` to `tools/call`. First check the price.

```json
{"name":"optimize_prompt","arguments":{"mode":"quote","model_id":"image/i17"}}
```

If enabled, confirm any cost. For a zero-credit quote the preview could look like this. Generate a fresh key for each draft.

```json
{"name":"optimize_prompt","arguments":{"mode":"preview","model_id":"image/i17","prompt":"A small boat on a misty lake","expected_credits":0,"idempotency_key":"draft-lake-demo-01"}}
```

Use `edit=true` for a canvas edit. Supply thumbnail roles `image`, `video`, `first`, `last`, `canvas` or `guide` in `visuals`. Include the count in `reference_images` or `reference_videos` and set `first_frame` or `last_frame` when applicable. Use the original one-based `index`, or 1 for a frame, canvas or guide. Each `data` value must be an inline JPEG, PNG or WebP data URL (at most 262144 characters, 512 px per side, four images total). Never send full clips or audio. Check the draft before separately quoting generation.

After a failure, pass the original ID to `diagnose_task` with the submitting API key. The same key restriction applies to a prompt revision using this task ID.

```json
{"name":"diagnose_task","arguments":{"task_id":"tsk_example"}}
```

Follow `next`. For `open`, pass the saved asset ID and version to `get_asset_version`. For `wait`, poll the existing job. For `verify`, check the outcome before spending again. For `restore` or `adjust`, review the restored settings. Only for `revise`, correct the content and include `task_id` with the new preview. Request a new generation quote and confirmation before submitting.

## Honest caveats before you integrate

- **Signed download links expire in 5 minutes.** Have your agent save or upload outputs promptly (copies also remain in your web asset library until their displayed expiry date).
- **Video limits:** AI video generation supports up to 60 seconds depending on the chosen model. Reference videos must be uploaded to zaikan so duration can be verified accurately. Video watermark removal is capped at 30 seconds and restricted to media you own or have permission to edit.
- **Publish disclosures:** Follow applicable AIGC labeling rules when publishing generated or edited assets.

---

## Links

- **Public agent-readable docs (no auth):** https://api.zaikan.design/mcp/docs
- **Key management console:** https://www.zaikan.design/agent
- **Config templates & README:** [zaikan-mcp](../README.md)

If you hit any MCP compatibility quirk with a specific client, drop a comment or open an issue — happy to test and fix it.
