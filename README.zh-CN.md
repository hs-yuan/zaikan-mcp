# zaikan-mcp

[![zaikan MCP connector](https://glama.ai/mcp/connectors/io.github.hs-yuan/zaikan-mcp/badges/score.svg)](https://glama.ai/mcp/connectors/io.github.hs-yuan/zaikan-mcp)

**再看（zaikan.design）** 的远程 [MCP（Model Context Protocol）](https://modelcontextprotocol.io/) 服务接入文档与配置模板。无需包月订阅，**按实际用量计费**，直接在 **Claude Code、Claude Desktop、Cursor、Windsurf、Cline、Dify、Coze、n8n** 等客户端里生图、改图、抠图、去水印和生成视频。

- **官网与工作台**：https://www.zaikan.design
- **密钥管理控制台**：https://www.zaikan.design/agent
- **MCP 接入地址（Streamable HTTP）**：`https://api.zaikan.design/mcp/v1`
- **REST API 基址**：`https://api.zaikan.design/v1`
- **公开在线文档（免鉴权，Agent 可直接抓取）**：https://api.zaikan.design/mcp/docs
- **完整接入指南**：[中文](./guides/mcp-guide-zh.md) · [English](./guides/mcp-guide-en.md) · [连通性脚本](./examples/curl-quickstart.sh)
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

1. 访问 [zaikan.design](https://www.zaikan.design) 注册并登录，打开 [zaikan.design/agent](https://www.zaikan.design/agent)。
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

## 再看 MCP 1.1.0

完整目录有 **24 个工具**（支持 `initialize` 附带创作规范、`prompts/list` 提示词模板 `zaikan_plan` / `zaikan_continue` / `zaikan_recover` / `zaikan_sketch_to_video` 及 `resources/read` 操作说明）。用 `tools/list` 查看当前开放的工具，用 `list_models` 查询可用模型。1.1.0 是服务端版本，`initialize` 中的协议版本仍使用日期。

- **图文实操教程**：https://www.zaikan.design/guides/walkthrough
- **跨端项目接力与草图走位**：用 `plan_creation` 预检 1–8 份图像/视频草稿（含 `layout` 构图标注与两阶段 `sketch_to_video`）并计算已知估价；经用户同意后用 `save_project` 保存私人跨端接力（按媒体需 `gen`/`video` 权限），并在网页作品视图、无限画布、DeepSeek Harness 插件（官网 ZIP `v1.18.1` / npm `v1.16.0`）或 Agent 端用 `list_projects`、`get_project` 接续。
- **官方客户端专用包**（`https://www.zaikan.design/agent`）：提供 [Claude Code](https://www.zaikan.design/integrations/zaikan-claude-code.zip)、[Codex](https://www.zaikan.design/integrations/zaikan-codex.zip)、[Agent Kit（Cursor / Copilot / VS Code）](https://www.zaikan.design/integrations/zaikan-agent-kit.zip)、[Hermes Agent](https://www.zaikan.design/integrations/zaikan-hermes.zip)、[WorkBuddy](https://www.zaikan.design/integrations/zaikan-workbuddy.zip)、[n8n](https://www.zaikan.design/integrations/zaikan-n8n.zip)、[Dify](https://www.zaikan.design/integrations/zaikan-dify.zip)、[DeepSeek Harness](https://www.zaikan.design/integrations/zaikan-deepseek-harness.zip) 与 [独立 Agent Skill](https://www.zaikan.design/integrations/zaikan-skill.zip) 开箱即用压缩包。

### 查询与规划工具

| 工具名 | 说明 |
| --- | --- |
| `list_models` | 获取可用生图、视频与修图模型目录、单价与近 24 小时状态 |
| `quote_image` | 按模型、画质、比例和参考图数量查询生图报价 |
| `quote_video` | 按模型、分辨率、时长和参考素材查询视频报价（按条或按秒） |
| `get_wallet_balance` | 查询充值点数、体验点、总余额和到期时间 |
| `list_recent_assets` | 列出最近生成的图片/视频资产（`limit`: 1–50） |
| `plan_creation` | 预检 1–8 份图像/视频草稿（`items`，可选 `layout` 与 `sketch_to_video`）并计算已知点数估价，不保存也不扣点 |
| `save_project` | 新增私人跨端接力记录（`name`、可选 `brief`、`items` 与指定素材版本 `assets`），返回 `studio_url` 和 `board_url` |
| `list_projects` | 获取最近的跨端接力项目列表（`limit`、`offset`） |
| `get_project` | 读取原接力项目内容与指定素材版本（不签发临时下载链接） |
| `lookup_task` | 提交后未收到任务编号时，使用原密钥和原 `idempotency_key` 找回 `taskId`。返回空值时请稍后再查。 |
| `get_task_status` | 使用提交任务的密钥及对应权限，查询进度、扣退点和本次输出的实际版本。 |
| `diagnose_task` | 使用原密钥和原任务对应权限，查询已保存的作品编号、版本和恢复建议。 |
| `get_asset_version` | 传本人图片或视频的 `asset_id` 和 `version`，获取该版本的文件链接与无限画布入口。 |

### 找回任务，在画布继续创作

1. 提交前先保存唯一的 `idempotency_key`。如果提交响应丢失，使用原 API 密钥和原幂等键调用 `lookup_task`。若 `taskId` 为 `null`，稍后再查。不要为查询进度重复提交。
2. 将 `taskId` 作为 `task_id` 传给 `get_task_status`，每隔 10–30 秒查一次。任务失败先用 `diagnose_task` 核实结果。原密钥须保留对应权限。
3. 保存 `asset.id` 和本次输出的 `asset.version`，即使已有更新版本也沿用原选择。诊断找回的作品使用 `outputs[i].assetId` 和 `outputs[i].version`。把作品编号与版本传给 `get_asset_version`，可获得有效期 5 分钟的私密文件链接 `asset.url`。登录作品所属账号，打开 `asset.board_url` 即可在[无限画布](https://www.zaikan.design/board)继续创作。版本已删除或过期时，请用户重新选择。

再看提供生成能力，不自动分析视频。由用户选择的模型在自身能力和授权范围内理解素材。看不到视频时，请用户描述动作或选取关键帧，说明实际看过哪些帧，不能编造镜头和声音。[查看恢复示例](./guides/mcp-guide-zh.md#找回原任务并打开指定版本)。

### 提示词优化

`optimize_prompt` 需要所选生图或视频模型的权限。先传 `mode=quote` 和 `model_id` 询价。有费用时先征得用户同意，再传 `mode=preview`、模型编号、`prompt`、报价对应的 `expected_credits` 和唯一的 `idempotency_key` 获取草稿。

可用 `visuals` 附上最多 4 张缩略图。每张需注明角色 `role`、从 1 开始的原始序号 `index`，以及 JPEG、PNG 或 WebP 格式的 data URL `data`。每边最多 512 像素，视频取单帧。[查看调用示例和重做规则](./guides/mcp-guide-zh.md#提示词预览与任务恢复)。

### 上传工具

`upload_file` 支持公网 HTTPS 地址 `source_url`，也可通过 `data` 传入 base64 或 data URL。支持 PNG、JPEG、WebP，单张最多 10 MB。文件暂存 2 小时，签名链接有效 5 分钟。先查看 `maxReferenceImages`。例如两张参考图，调用 `quote_image` 或 `quote_video` 时传 `reference_images: 2`，调用 `generate_image` 或 `generate_video` 时传 `reference_images: [front.url, back.url]`。单张生图也可以用 `reference_image_url`，两种写法不能混用。

### 确认本次总点数

生图询价请传入实际的 `model_id`、`quality`、`ratio`、`format` 和 `transparent`。参考图全部来自站内或 `upload_file` 时用 `reference_source=platform`，只要有一张直接使用外链，就用 `external`。仅在询价时传 `reference_source`。生成时把 `reference_images` 的张数换成有序网址数组。

目录中的 `samplePrice` 仅供参考。视频按实际 `resolution`、`aspect_ratio`、`duration_sec` 和参考素材询价。按秒计费时，`unitCredits` 是每秒点数。参数改变后重新询价，用户同意后将整单 `credits` 填入 `expected_credits`。每单生成新的 `idempotency_key`，仅在重试同一请求时复用。

### 任务类工具

| 工具名 | 所需权限 | 必填参数 | 说明 |
| --- | --- | --- | --- |
| `generate_image` | `gen` | `prompt` | 文生图或参考图生图（支持 `ratio`、`quality`、`model_id`） |
| `edit_image` | `gen` | `image_url`、`instruction` | 自然语言指令改图 |
| `canvas_edit` | `gen` | `asset_id`、`action` | 画布编辑（对话改图、批注、标注、调比例、白底），支持先询价再执行 |
| `remove_background` | `clean` | `image_url` | 智能抠图，返回透明背景 PNG |
| `clean_for_listing` | `clean` | `image_url` | 商品图清洗组合（`remove_text`、`remove_watermark`、`bg_white`、`upscale`） |
| `canvas_clean` | `clean` | `asset_id`、`action` | 抠图、遮罩擦除、去文字、去水印、4 倍放大与去模糊 |
| `generate_video` | `video` | `model_id`、`resolution`、`duration_sec`、`prompt` | 生成 AI 视频（最长 60 秒，视模型而定），支持参考素材与首尾帧 |
| `upscale_video` | `video` | `video_url`, `resolution`, `expected_credits`, `idempotency_key` | 视频超分（3–180 秒 MP4）。用 `quote_video` 询价 `tool/t09`，默认保留原声。 |
| `clean_video_watermark` | `video` | `video_url`、`duration_sec` | 视频去水印（≤30 秒，可选归一化 `box: {x, y, w, h}`） |

## DeepSeek Harness 插件

[再看创作](https://www.npmjs.com/package/dsh-zaikan-image) 支持生图、生视频和无限画布。选中卡片后，可对比版本、从图片制作视频，或将指定版本引用到会话草稿。使用 web 配置时，执行 `dsh plugin --profile web add dsh-zaikan-image@latest` 后重启 Harness。使用 ZIP 时按以下步骤安装。

1. 下载 [zaikan-deepseek-harness.zip](https://www.zaikan.design/integrations/zaikan-deepseek-harness.zip) 并解压。
2. 在 Harness「插件 → 添加插件」中选择解压后的 `dsh-zaikan-image` 目录。
3. 在「再看创作」设置中填入 API 密钥。按需勾选生图 `gen`、生视频 `video`、清理 `clean` 权限。主会话单独发送 `/zaikan-check` 检查配置。视频和无限画布每次提交都需要确认。

## 注意事项

- 结果签名下载链接有效期为 **5 分钟**，Agent 请及时保存或转存文件。
- 正式调用前建议先询价并携带 `expected_credits` 和唯一 `idempotency_key`，避免重复扣费。
- 本地 MP4 参考视频先调用 `POST /v1/uploads/presign`，再将文件用 `PUT` 上传至返回的 `uploadUrl`，便于校验时长。`upload_file` 只处理图片。视频去水印上限为 30 秒，仅限拥有或已获授权的素材。
- 公开传播 AI 生成或编辑内容时，请遵守适用法规的 AIGC 标识要求。

## 许可

本仓库内的文档与配置模板基于 [MIT License](./LICENSE) 发布。
