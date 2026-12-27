# 给 Claude / Cursor 接上 AI 生图、改图和视频生成：远程 MCP 接入实战（按用量付费，免订阅）

平时用 Claude Code 或 Cursor 写代码、做页面、整理商品图时，经常会遇到一个很割裂的场景：文案和代码都在对话框里搞定了，但一到配图、抠图、改局部细节或者做个 10 秒演示短片，又得切回浏览器打开别的工具，而且很多 AI 平台还得先买月费会员。

这篇文章记录一下怎么通过 **远程 MCP（Streamable HTTP）** 直接给 Claude Code、Claude Desktop、Cursor、Windsurf、n8n 等客户端接上 **AI 生图、自然语言改图、抠图/去水印、以及视频生成** 能力。

文中用到的服务是我自己做的 **再看（[zaikan.design](https://www.zaikan.design)）**，先说明一下关系，免得像软广。之所以做成远程 MCP，核心是解决三个实际问题：

1. **按用量付费，不用绑月费**：人民币 `¥1 = 100 点`（¥1–¥10,000 整数充值），美元 `$1 = 400 点`（$5 起充），充值点数永久有效。
2. **先询价再扣点**：Agent 调用前可以先查报价，提交时带上 `expected_credits`，遇到变价直接拒绝，避免莫名其妙扣一大笔。
3. **带免费测试模式**：可以先用 `im_test_...` 密钥跑通整个工具调用流程（返回模拟结果，不扣点），确认没问题再换正式密钥。

---

## 一、准备工作（2 分钟）

1. 打开 [zaikan.design](https://www.zaikan.design) 注册并登录（游客模式无法创建密钥）。
2. 进入 [zaikan.design/agent](https://www.zaikan.design/agent) → **新建密钥**。
3. 填写名称、设置 **每日任务上限**（`1–100,000`，每天 UTC 00:00 / 北京时间 08:00 重置），并按最小权限勾选能力范围：
   - `gen`：文生图、参考图生图、自然语言改图、画布编辑
   - `clean`：智能抠图、去水印、对象擦除、去文字、超分放大、去模糊
   - `video`：AI 视频生成、视频去水印（≤30 秒）
4. **建议先建一把 `im_test_...` 测试密钥**把客户端跑通，再切正式密钥 `im_live_...`。完整密钥只展示一次，记得立刻存好。

> 安全提醒：不要把真实 API Key 写进对话提示词、代码仓库或 URL 查询参数里，统一放在客户端鉴权请求头 `Authorization: Bearer ...`（也支持 `X-Api-Key`）。

---

## 二、主流客户端配置

MCP 接入地址（Streamable HTTP）：

```text
https://api.zaikan.design/mcp/v1
```

协议兼容 `2024-11-05` / `2025-03-26` / `2025-06-18` / `2025-11-25`，支持单条/批量 JSON-RPC、`Mcp-Session-Id` 以及 JSON / SSE 响应。

### 1. Claude Code（一行命令）

```bash
claude mcp add --transport http zaikan "https://api.zaikan.design/mcp/v1" \
  --header "Authorization: Bearer im_live_你的密钥"
```

### 2. Cursor（`.cursor/mcp.json`）

```json
{
  "mcpServers": {
    "zaikan": {
      "type": "http",
      "url": "https://api.zaikan.design/mcp/v1",
      "headers": {
        "Authorization": "Bearer im_live_你的密钥"
      }
    }
  }
}
```

### 3. Claude Desktop（`claude_desktop_config.json`）

Claude Desktop 本地配置通常通过 `mcp-remote` 桥接远程 HTTP 服务：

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
        "Authorization: Bearer im_live_你的密钥"
      ]
    }
  }
}
```

### 4. Windsurf / Cline / Cherry Studio / Dify / n8n

选择 **Streamable HTTP** 类型，填入 URL 和鉴权 Header 即可：

```json
{
  "mcpServers": {
    "zaikan": {
      "url": "https://api.zaikan.design/mcp/v1",
      "headers": {
        "Authorization": "Bearer im_live_你的密钥"
      }
    }
  }
}
```

### 5. 用 `curl` 3 秒验证连通性

```bash
# 握手初始化
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_test_你的测试密钥" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"1.0"}}}'

# 拉取工具列表
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_test_你的测试密钥" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'

# 查询点数余额
curl -sS -X POST "https://api.zaikan.design/mcp/v1" \
  -H "Authorization: Bearer im_test_你的测试密钥" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_wallet_balance","arguments":{}}}'
```

---

## 三、推荐的工作流：先查模型、先询价、再执行

再看 MCP **1.1.0** 最多提供 **20 个工具**，当前可用项以 `tools/list` 为准。再看提供生成能力，不自动分析视频。由用户选用的模型在自身能力和授权范围内理解素材。看不到视频时，请用户描述动作或选择关键帧，说明实际看过哪些帧，不能根据单帧编造整段动作或声音。

1. **查可用模型与状态**：`list_models`（会返回各模型的支持参数、单价和近 24 小时健康状态）
   - 有参考图时，用 `upload_file` 上传公网 HTTPS 地址 `source_url` 或 base64 图片 `data`。图片暂存 2 小时，签名链接有效 5 分钟。用一张图生成图片或视频时，询价传 `reference_images: 1`，提交传 `reference_images: [upload.url]`。
2. **先询价（不扣点）**：
   - 图片用 `quote_image`（传 `model_id`、`quality`、`ratio`、`reference_images`）
   - 视频用 `quote_video`（传 `model_id`、`resolution`、`duration_sec`，返回按条或按秒计费的总点数）
3. **确认总点数后提交**：
   - 把报价返回的 `credits` 填到 `expected_credits`
   - 带上一个 8–64 字符的唯一 `idempotency_key`（重试时复用，防止重复扣点）
   - 图片任务用 `generate_image` / `edit_image` / `canvas_edit`
   - 视频任务用 `generate_video`
   - 修图任务用 `remove_background` / `clean_for_listing` / `canvas_clean` / `clean_video_watermark`、`upscale_video`
4. **跟踪原任务**。保存 `task.id`，每隔 10–30 秒使用原密钥调用 `get_task_status`，传入 `task_id`。完成后使用返回的完整签名链接。

如果你用的是 **DeepSeek Harness**，也可以直接装打包好的绘图插件（[下载 ZIP](https://www.zaikan.design/integrations/zaikan-deepseek-harness.zip)），插件支持生图、生视频和无限画布，每次提交视频或画布任务前都需确认。

---

### 询价和提交的参数差异

生图询价请传入实际的 `model_id`、`quality`、`ratio`、`format` 和 `transparent`。参考图全部来自站内或 `upload_file` 时用 `reference_source=platform`，只要有一张直接使用外链，就用 `external`。仅在询价时传 `reference_source`。生成时把 `reference_images` 的张数换成有序网址数组。

目录中的 `samplePrice` 仅供参考。视频按实际 `resolution`、`aspect_ratio`、`duration_sec` 和参考素材询价。按秒计费时，`unitCredits` 是每秒点数。参数改变后重新询价，用户同意后将整单 `credits` 填入 `expected_credits`。每单生成新的 `idempotency_key`，仅在重试同一请求时复用。

本地 MP4 参考视频需先调用 `POST /v1/uploads/presign`，再用 `PUT` 将文件上传至 `uploadUrl`。询价时 `reference_videos` 填数量，`reference_seconds` 填各段视频分别向上取整后的秒数之和。提交时把数量换成有序 HTTPS 地址数组，移除 `reference_seconds`、`prompt_length`、`frames` 等询价专用字段。首尾帧模式询价时传 `frames=true`，提交时传 `first_frame` 和可选的 `last_frame`，不混用参考数组。

### 找回原任务并打开指定版本

提交前保存原 `idempotency_key`。以下示例是 `tools/call` 的 `params`，均为只读查询。请替换示例编号。查询任务须使用提交时的 API 密钥，保留对应权限。

如果网络中断，没拿到任务号，先按原幂等键查单。

```json
{"name":"lookup_task","arguments":{"idempotency_key":"lake-video-demo-01"}}
```

若返回 `{"taskId":null,"next":"verify"}`，请稍后再查。提交超时无法证明建单失败，不要重复提交。查到后，把返回的 `taskId` 作为 `task_id` 查询。

```json
{"name":"get_task_status","arguments":{"task_id":"tsk_example"}}
```

完成后记录 `asset.id` 和本次输出的 `asset.version`。若通过 `diagnose_task` 找回作品，取对应的 `outputs[i].assetId` 和 `outputs[i].version`。即使 `list_recent_assets` 显示更高的 `latestVersion`，也要保留原选版本和素材顺序。

```json
{"name":"get_asset_version","arguments":{"asset_id":"ast_example","version":2}}
```

`asset.url` 是有效期 5 分钟的私密文件链接。在作品有效期内，用同一编号和版本即可刷新链接。登录作品所属账号，打开 `asset.board_url` 会在无限画布载入所选图片或视频。可以对比不同分支、从图片做视频，或截取指定画面。新生成需要单独询价并确认。版本已删除或过期时，请用户重选。

REST 客户端用 `POST /v1/tasks/lookup` 传 `{"idempotencyKey":"lake-video-demo-01"}`，读 `data.taskId`。用 `POST /v1/tasks/asset` 传 `{"assetId":"ast_example","version":2}`，读 `data.asset.board_url`。

### 提示词预览与任务恢复

下面是 `tools/call` 的 `params` 示例。先查优化价格。

```json
{"name":"optimize_prompt","arguments":{"mode":"quote","model_id":"image/i17"}}
```

确认功能可用，有费用时先征得用户同意。下面假设报价为 0 点。每份新草稿请生成新的幂等键。

```json
{"name":"optimize_prompt","arguments":{"mode":"preview","model_id":"image/i17","prompt":"薄雾中的湖面有一艘小船","expected_credits":0,"idempotency_key":"draft-lake-demo-01"}}
```

画布改图时传 `edit=true`。用 `visuals` 附上缩略图，`role` 可填 `image`、`video`、`first`、`last`、`canvas` 或 `guide`。同步填写 `reference_images`、`reference_videos` 的数量或首尾帧标志 `first_frame`、`last_frame`。`index` 沿用原始序号，从 1 开始，首帧、尾帧、底图和标注图各填 1。`data` 只接受 JPEG、PNG 或 WebP 的 data URL，每项最多 262144 个字符，每边最多 512 像素，合计最多 4 张。视频只传单帧，无需传音频。预览后先检查草稿，生成作品需单独询价。

遇到失败任务，先用原 API 密钥和原任务编号查询。后续带原编号优化提示词时也须使用原密钥。

```json
{"name":"diagnose_task","arguments":{"task_id":"tsk_example"}}
```

根据返回的 `next` 操作。`open` 用已保存的作品编号和版本调用 `get_asset_version`，`wait` 继续查看原任务进度，`verify` 先核查结果，避免重复付费。`restore` 或 `adjust` 可以恢复草稿并检查设置。只有 `revise` 才在修正内容后随优化请求传原 `task_id`。重新生成前需再次询价、确认。

## 四、踩坑与限制说明（提前说清）

- **签名下载链接 5 分钟有效**：请勿公开分享链接。链接失效时可通过 `get_asset_version` 刷新该版本的链接。
- **视频限制**：AI 视频生成最长支持 60 秒（具体取决于所选模型）；参考视频需先上传到再看以便校验时长；视频去水印上限为 30 秒，且**仅限拥有或已获授权的素材**。
- **失败会自动退点**：因超时、模型异常或审核未通过导致任务失败时，消耗的点数会自动退回钱包。
- **与网页端完全同步**：MCP 生成的所有作品、版本链和扣点记录都能在 [zaikan.design](https://www.zaikan.design) 的资产库和任务中心里直接看到。

---

## 相关链接

- 在线免鉴权 MCP 文档（可直接丢给你的 Agent 读）：https://api.zaikan.design/mcp/docs
- 控制台与密钥管理：https://www.zaikan.design/agent
- 公开接入配置仓库：[zaikan-mcp](../README.zh-CN.md)

如果接入过程中遇到协议兼容问题或缺少某个工具参数，欢迎在评论区留言或直接提 Issue。
