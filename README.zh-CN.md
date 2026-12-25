# zaikan-mcp

**再看（zaikan.design）** 的远程 [MCP（Model Context Protocol）](https://modelcontextprotocol.io/) 服务接入文档与配置模板。无需包月订阅，**按实际用量计费**，直接在 **Claude Code、Claude Desktop、Cursor、Windsurf、Cline、Dify、Coze、n8n** 等客户端里生图、改图、抠图、去水印和生成视频。

- **官网与工作台**：https://zaikan.design
- **密钥管理控制台**：https://zaikan.design/agent
- **MCP 接入地址（Streamable HTTP）**：`https://api.zaikan.design/mcp/v1`
- **REST API 基址**：`https://api.zaikan.design/v1`
- **公开在线文档（免鉴权，Agent 可直接抓取）**：https://api.zaikan.design/mcp/docs
- **English README**: [README.md](./README.md)

> 本仓库仅提供公开接入文档、客户端配置模板和社区收录材料，不包含服务端源码或任何真实密钥。

## 特点

- **按用量付费，不绑月费**：充值点数永久有效。人民币 `¥1 = 100 点`（¥1–¥10,000 整数充值），美元 `$1 = 400 点`（$5 起充，Creem 单次购买，税费在付款前列明）。
- **提交前先询价**：提供 `quote_image`、`quote_video` 工具，Agent 可先确认准确点数再传 `expected_credits` 提交，遇到价格变动会在扣点前拒绝。
- **免费测试密钥**：新建 `im_test_...` 测试密钥即可零成本联调客户端，确认流程跑通后再切换正式密钥 `im_live_...`。
- **最小权限与每日上限**：每个密钥可单独勾选 `clean` / `gen` / `video` 权限，并设置每日任务上限（`1–100,000` 次，每天 UTC 00:00 / 北京时间 08:00 重置）。
- **与网页端共用钱包与资产库**：MCP 生成和修改的作品可在网页工作台和资产库查看，编辑保留历史版本。
- **失败自动退点**：任务异常、超时或未通过审核会自动退回本次点数。

## 3 分钟快速接入

1. 访问 [zaikan.design](https://zaikan.design) 注册并登录，打开 [zaikan.design/agent](https://zaikan.design/agent)。
2. 点击 **新建密钥**，建议先选 **测试模式（`im_test_...`）** 验证连通性，按需勾选 `clean`、`gen`、`video`。
3. 立即保存完整密钥（仅在创建时完整展示一次）。
4. 将下方配置写入你的客户端。**不要把密钥放进对话提示词或 URL 中。**

### Claude Code

```bash
claude mcp add --transport http zaikan "https://api.zaikan.design/mcp/v1" \
  --header "Authorization: Bearer im_live_你的密钥"
```

### Cursor（`.cursor/mcp.json`）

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

### Claude Desktop（`claude_desktop_config.json`）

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

### 通用 Streamable HTTP 客户端（Windsurf / Cline / Cherry Studio / Dify / n8n）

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

也支持 `X-Api-Key: im_live_你的密钥` 请求头。

## 内置 18 个 MCP 工具

### 查询类工具

| 工具名 | 说明 |
| --- | --- |
| `list_models` | 获取可用生图、视频与修图模型目录、单价与近 24 小时状态 |
| `quote_image` | 按模型、画质、比例和参考图数量查询生图报价 |
| `quote_video` | 按模型、分辨率、时长和参考素材查询视频报价（按条或按秒） |
| `get_wallet_balance` | 查询充值点数、体验点、总余额和到期时间 |
| `list_recent_assets` | 列出最近生成的图片/视频资产（`limit`: 1–50） |
| `get_task_status` | 轮询任务进度、扣退点和临时下载链接（需对应任务权限） |
| `diagnose_task` | 查询失败/异常任务的已保存结果与恢复建议（仅 `next=revise` 时配合修正后的 `optimize_prompt` 使用，不会自动重提） |

### 提示词优化工具

| 工具名 | 所需权限 | 必填参数 | 说明 |
| --- | --- | --- | --- |
| `optimize_prompt` | 对应模型权限 | `model_id` | 先 `mode=quote` 询价，再传 `mode=preview`、`prompt`、`expected_credits` 和唯一 `idempotency_key` 预览；`visuals` 最多 4 张 ≤512px 缩略图 data URL |

### 上传工具

`upload_file` 支持公网 HTTPS 地址 `source_url`，也可通过 `data` 传入 base64 或 data URL。支持 PNG、JPEG、WebP，单张最多 10 MB。文件暂存 2 小时，签名链接有效 5 分钟。先查看 `maxReferenceImages`。例如两张参考图，调用 `quote_image` 或 `quote_video` 时传 `reference_images: 2`，调用 `generate_image` 或 `generate_video` 时传 `reference_images: [front.url, back.url]`。单张生图也可以用 `reference_image_url`，两种写法不能混用。

### 任务类工具

| 工具名 | 所需权限 | 必填参数 | 说明 |
| --- | --- | --- | --- |
| `generate_image` | `gen` | `prompt` | 文生图或参考图生图（支持 `ratio`、`quality`、`model_id`） |
| `edit_image` | `gen` | `image_url`、`instruction` | 自然语言指令改图 |
| `canvas_edit` | `gen` | `asset_id`、`action` | 画布编辑（对话改图、批注、标注、调比例、白底），支持先询价再执行 |
| `remove_background` | `clean` | `image_url` | 智能抠图，返回透明背景 PNG |
| `clean_for_listing` | `clean` | `image_url` | 商品图清洗组合（`remove_text`、`remove_watermark`、`bg_white`、`upscale`） |
| `canvas_clean` | `clean` | `asset_id`、`action` | 抠图、遮罩擦除、去文字、去水印、4 倍放大与去模糊 |
| `generate_video` | `video` | 报价参数 + `prompt` | 生成 AI 视频（最长 60 秒，视模型而定），支持参考素材与首尾帧 |
| `upscale_video` | `video` | `video_url`, `resolution`, `expected_credits`, `idempotency_key` | 视频超分（3–180 秒 MP4）。用 `quote_video` 询价 `tool/t09`，默认保留原声。 |
| `clean_video_watermark` | `video` | `video_url`、`duration_sec` | 视频去水印（≤30 秒，可选归一化 `box: {x, y, w, h}`） |

## DeepSeek Harness 插件

1. 下载 [zaikan-deepseek-harness.zip](https://zaikan.design/integrations/zaikan-deepseek-harness.zip) 并解压。
2. 在 Harness「插件 → 添加插件」中选择解压后的 `dsh-zaikan-image` 目录。
3. 在「再看绘图」设置中填入勾选了「生成」（按需含「清理」）权限的 API 密钥即可使用。

## 注意事项

- 结果签名下载链接有效期为 **5 分钟**，Agent 请及时保存或转存文件。
- 正式调用前建议先询价并携带 `expected_credits` 和唯一 `idempotency_key`，避免重复扣费。
- 参考视频需先上传至再看以校验时长；视频去水印上限为 30 秒，且仅限拥有或已获授权的素材。
- 公开传播 AI 生成或编辑内容时，请遵守适用法规的 AIGC 标识要求。

## 许可

本仓库内的文档与配置模板基于 [MIT License](./LICENSE) 发布。
