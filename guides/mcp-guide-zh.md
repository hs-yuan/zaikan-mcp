# 给 Claude / Cursor 接上 AI 生图、改图和视频生成：远程 MCP 接入实战（按用量付费，免订阅）

平时用 Claude Code 或 Cursor 写代码、做页面、整理商品图时，经常会遇到一个很割裂的场景：文案和代码都在对话框里搞定了，但一到配图、抠图、改局部细节或者做个 10 秒演示短片，又得切回浏览器打开别的工具，而且很多 AI 平台还得先买月费会员。

这篇文章记录一下怎么通过 **远程 MCP（Streamable HTTP）** 直接给 Claude Code、Claude Desktop、Cursor、Windsurf、n8n 等客户端接上 **AI 生图、自然语言改图、抠图/去水印、以及视频生成** 能力。

文中用到的服务是我自己做的 **再看（[zaikan.design](https://zaikan.design)）**，先说明一下关系，免得像软广。之所以做成远程 MCP，核心是解决三个实际问题：

1. **按用量付费，不用绑月费**：人民币 `¥1 = 100 点`（¥1–¥10,000 整数充值），美元 `$1 = 400 点`（$5 起充），充值点数永久有效。
2. **先询价再扣点**：Agent 调用前可以先查报价，提交时带上 `expected_credits`，遇到变价直接拒绝，避免莫名其妙扣一大笔。
3. **带免费测试模式**：可以先用 `im_test_...` 密钥跑通整个工具调用流程（返回模拟结果，不扣点），确认没问题再换正式密钥。

---

## 一、准备工作（2 分钟）

1. 打开 [zaikan.design](https://zaikan.design) 注册并登录（游客模式无法创建密钥）。
2. 进入 [zaikan.design/agent](https://zaikan.design/agent) → **新建密钥**。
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

直接让 Agent 调生图/视频工具最容易翻车的地方是不知道扣多少点、或者网络抖动重复提交。接入后目前内置了 **14 个工具**，比较稳的调用顺序是：

1. **查可用模型与状态**：`list_models`（会返回各模型的支持参数、单价和近 24 小时健康状态）
2. **先询价（不扣点）**：
   - 图片用 `quote_image`（传 `model_id`、`quality`、`ratio`、`reference_images`）
   - 视频用 `quote_video`（传 `model_id`、`resolution`、`duration_sec`，返回按条或按秒计费的总点数）
3. **带防呆参数提交**：
   - 把报价返回的 `credits` 填到 `expected_credits`
   - 带上一个 8–64 字符的唯一 `idempotency_key`（重试时复用，防止重复扣点）
   - 图片任务用 `generate_image` / `edit_image` / `canvas_edit`
   - 视频任务用 `generate_video`
   - 修图任务用 `remove_background` / `clean_for_listing` / `canvas_clean` / `clean_video_watermark`
4. **轮询结果**：每 10–30 秒调用 `get_task_status` 查询进度；完成后返回签名下载路径（`/v1/files/{assetId}?token=...`）。

如果你用的是 **DeepSeek Harness**，也可以直接装打包好的绘图插件（[下载 ZIP](https://zaikan.design/integrations/zaikan-deepseek-harness.zip)），插件自带确认报价和内置画布编辑。

---

## 四、踩坑与限制说明（提前说清）

- **签名下载链接 5 分钟有效**：Agent 拿到输出链接后，要及时下载到本地或转存，过期需要重新查询或从网页资产库导出。
- **视频限制**：AI 视频生成最长支持 60 秒（具体取决于所选模型）；参考视频需先上传到再看以便校验时长；视频去水印上限为 30 秒，且**仅限拥有或已获授权的素材**。
- **失败会自动退点**：因超时、模型异常或审核未通过导致任务失败时，消耗的点数会自动退回钱包。
- **与网页端完全同步**：MCP 生成的所有作品、版本链和扣点记录都能在 [zaikan.design](https://zaikan.design) 的资产库和任务中心里直接看到。

---

## 相关链接

- 在线免鉴权 MCP 文档（可直接丢给你的 Agent 读）：https://api.zaikan.design/mcp/docs
- 控制台与密钥管理：https://zaikan.design/agent
- 公开接入配置仓库：[zaikan-mcp](../README.zh-CN.md)

如果接入过程中遇到协议兼容问题或缺少某个工具参数，欢迎在评论区留言或直接提 Issue。
