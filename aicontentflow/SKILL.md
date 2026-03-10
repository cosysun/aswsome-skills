---
name: aicontentflow
description: AIContentFlow 是一套 AI 内容创作自动化工作流系统，位于 /data/workspace/AIContentFlow/。当用户要求执行热点监控、内容创作、审校、发布等内容创作相关任务时使用此 skill。触发词包括："执行AIContentFlow"、"热点监控"、"内容创作"、"写文章"、"选题"、"审校"、"发布推广"、"归档文章"等。此 skill 包含十段式专业写作工作流的完整操作规范。
---

# AIContentFlow 工作流 Skill

## 项目概览

**路径**：`/data/workspace/AIContentFlow/`  
**目标**：每天创作 1 篇高质量 AI 行业内容（3000-10000 字）  
**核心模块**：

| 模块 | 路径 | 用途 |
|------|------|------|
| 热点监控 | `monitor/aicontentflow_monitor.py` | 采集 AI 行业热点，生成 Top 5 选题 |
| 内容检索 | `writer/aicontentflow_search.py` | 深度调研，检索 ≥15 个信息源 |
| 内容发布 | `publisher/notion_publisher.py` | 发布到 Notion |
| 内容发布 | `publisher/wechat_publisher.py` | 发布到微信公众号 |

**关键路径**：
- 监控报告：`/data/workspace/AIContentFlow/monitor/topic_monitor_report.md`
- 草稿暂存：`/data/workspace/.draft/YYYY-MM-DD/`
- 已发布归档：`/data/workspace/AI-Content-Archive/YYYY/MM/DD-标题/`
- 环境变量：`/data/workspace/AIContentFlow/.env`

---

## 🔍 依赖项检查（首次运行或出错时必须执行）

**脚本路径**：`/data/workspace/AIContentFlow/scripts/check_deps.sh`

```bash
bash /data/workspace/AIContentFlow/scripts/check_deps.sh
```

检查脚本会自动验证以下四项，**任意一项失败则停止执行，提示用户修复后再继续**：

| 检查项 | 内容 |
|--------|------|
| `.env` 文件 | 是否存在 `/data/workspace/AIContentFlow/.env` |
| 环境变量 | `BRAVE_API_KEY` / `NOTION_TOKEN` / `NOTION_PARENT_PAGE_ID` / `NOTION_DRAFTS_PAGE_ID` / `WECHAT_APPID` / `WECHAT_APPSECRET` |
| Python 包 | `python-dotenv` / `requests` / `notion-client` |
| 关键脚本 | `monitor.py` / `search.py` / `notion_publisher.py` / `wechat_publisher.py` |

**触发时机**：
- 用户首次使用 AIContentFlow 时
- 脚本执行报错（ImportError / KeyError / FileNotFoundError）时
- 用户说"检查依赖"、"环境检查"、"为什么跑不起来"时

**缺失时的处理**：将检查脚本输出的错误列表直接展示给用户，并 `notify` 推送提醒，**等待用户确认修复完成后**再继续工作流。

---

## ⚠️ 铁律（必须遵守）

1. **每个关键节点必须用 `notify` 工具推送通知**（监控完成、阶段完成、出错、任务完成）
2. **每个阶段结束后必须等待用户明确确认**，不得跳步自动继续
3. **所有数据必须有来源**，不确定的数据实时用 `curl` 查询，不猜测
4. **每个阶段输出必须保存到 `.draft/` 目录**，防止进度丢失
5. **密钥只通过 `.env` 环境变量读取**，代码中禁止硬编码

---

## 工作流1：热点监控

**触发**：用户说"执行AIContentFlow热点监控任务" 或 定时任务  

```bash
# Step 0: 依赖检查（首次或出错时执行）
bash /data/workspace/AIContentFlow/scripts/check_deps.sh
# 若 exit_code != 0，停止执行，展示错误列表，notify 提醒用户修复

# Step 1: 执行监控脚本
cd /data/workspace/AIContentFlow/monitor && python3 aicontentflow_monitor.py

# Step 2: 读取报告（注意：报告在 monitor/ 目录下）
read_file: /data/workspace/AIContentFlow/monitor/topic_monitor_report.md
```

提取 `📋 今日推荐选题 (Top 5)` 部分，格式化输出后：

```
notify(
  title="📊 热点监控完成 - 请选择创作主题",
  message="[Top 5 选题详情]\n\n请回复编号1-5开始创作，或回复'等明天'跳过"
)
```

**然后等待用户回复**，不要自动继续。

---

## 工作流2：十段式内容创作

**触发**：用户选择选题编号（1-5）或提供创作主题

详细步骤见：`references/writing-workflow.md`

**快速概览**：

| 阶段 | 名称 | 等待确认 |
|------|------|---------|
| 阶段1 | 确认选题和创作目标 | 等待"确认" |
| 阶段2 | 深度调研（≥15信息源） | 等待"继续" |
| 阶段3 | 内容创作（3000-10000字） | 等待"继续" |
| 阶段4 | 第一遍审校：事实核查 | 等待"继续" |
| 阶段5 | 第二遍审校：降AI味 | 等待"继续" |
| 阶段6 | 第三遍审校：排版润色 | 等待"继续" |
| 阶段7 | 标题创作（20个方案） | 等待用户选择编号 |
| 阶段8 | 最终审阅与暂存 | 等待"确认" |
| 阶段9 | 全方位质检（十维度评分） | 等待"继续" |
| 阶段10 | 发布推广计划 | notify 通知完成 |

字数要求：科普 3000-5000 / 工具 4000-6000 / 编程 6000-8000 / 创业 8000-10000

---

## 工作流3：发布

**触发**：用户说"上传"、"发布"、"上传到Notion"

**发布前必须确认文章路径**，按以下优先级查找：
1. 读取最新的 `context.json` 获取暂存日期：`/data/workspace/.draft/*/context.json`
2. 若找到，路径为 `/data/workspace/.draft/{context中的日期}/article_final.md`
3. 若未找到，列出 `.draft/` 下所有目录，让用户确认使用哪个

```bash
# 查找最新暂存目录
ls -td /data/workspace/.draft/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/ 2>/dev/null | head -1

# Notion 发布
cd /data/workspace/AIContentFlow && python3 publisher/notion_publisher.py --file [确认后的文章路径]

# 微信发布
cd /data/workspace/AIContentFlow && python3 publisher/wechat_publisher.py --file [确认后的文章路径]
```

发布后 notify 通知结果。

---

## 工作流4：归档

**触发**：用户说"归档"

归档步骤：
1. 确认文章已发布（检查 `metadata.json` 中 `status` 字段）
2. 将 `.draft/YYYY-MM-DD/` 内容移动到 `AI-Content-Archive/YYYY/MM/DD-文章标题/`
3. 更新归档目录中 `metadata.json` 的 `status` 字段为 `"published"`
4. 创建 `PUBLISH_LOG.md`，格式如下：
   ```markdown
   # 发布记录
   
   - **标题**：[文章标题]
   - **发布日期**：YYYY-MM-DD
   - **字数**：xxxx 字
   - **质检评分**：xx 分（X级）
   - **发布平台**：Notion / 微信公众号
   - **Notion链接**：[发布后的页面URL，如有]
   - **归档路径**：AI-Content-Archive/YYYY/MM/DD-标题/
   ```
5. notify 通知归档完成

---

## 暂存文件结构

每个创作阶段结束后保存到 `.draft/YYYY-MM-DD/`：

```
.draft/2026-03-10/
├── article_draft.md      # 初稿（阶段3后保存）
├── article_final.md      # 最终版（阶段8后保存）
├── titles.md             # 20个标题方案（阶段7后保存）
├── research_notes.md     # 调研资料（阶段2后保存）
├── quality_report.md     # 质检报告（阶段9后保存）
├── metadata.json         # 元数据
└── context.json          # 进度上下文（每阶段更新）
```

`context.json` 格式：
```json
{
  "topic": "选题标题",
  "selected_title": "用户最终选定的文章标题",
  "current_stage": 3,
  "completed_stages": [1, 2],
  "article_type": "工具",
  "target_words": "4000-6000",
  "last_updated": "2026-03-10T19:00:00"
}
```

---

## 常见场景

### 用户说"查看进度"
读取 `context.json`，展示已完成/进行中/待完成阶段，提示下一步操作。

### 脚本执行失败
1. 查看错误信息，检查 `.env` 中的 API Key
2. 最多重试 2 次
3. 仍失败则 `notify(title="❌ 执行失败", message="[错误详情]，请手动检查")`

### 用户中途改变主题
1. 保存当前进度到 `.draft/incomplete_YYYY-MM-DD/`
2. 询问用户确认放弃
3. 用户确认后开始新任务

---

## 参考文档

- 十段式写作工作流详细步骤：`references/writing-workflow.md`
- 质检评分标准：`references/quality-check.md`
- 风格规范（降AI味、排版、配图）：`references/style-guide.md`
