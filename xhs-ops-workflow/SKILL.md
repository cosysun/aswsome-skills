---
name: xhs-ops-workflow
description: 小红书运营完整工作流。从选题策划到数据复盘的全流程自动化。支持多账号运营，Agent 分工协作。触发词：小红书运营、发小红书、XHS运营、笔记发布、小红书笔记。
dependencies:
  - name: baoyu-xhs-images
    purpose: 图片生成
    source: clawhub
  - name: tavily-search
    purpose: 热点搜索
    source: clawhub
  - name: xiaohongshu-mcp-skills
    purpose: MCP 技能（发布、登录、搜索等）
    source: clawhub
  - name: baoyu-image-gen
    purpose: 图片生成后端
    source: clawhub
---

# 小红书运营工作流

通用的小红书运营工作流框架，支持多账号、多定位。

## 🚀 快速开始

```
用户: 发一篇小红书，主题是 AI 工具推荐
Agent: 
  1. 自动检查依赖（环境变量、依赖 skill、MCP 服务）
  2. 搜索热点选题
  3. 创作内容 + 生成图片
  4. 展示预览，等待确认
  5. 发布到小红书
```

---

## Step 0: 依赖检查（自动执行）

**触发本 skill 时，首先自动执行依赖检查：**

```bash
bash /root/.openclaw/workspace/skills/xhs-ops-workflow/scripts/check-and-install-mcp.sh
```

### 检查项

| 检查项 | 自动处理 |
|--------|----------|
| 依赖 skill | 缺失 → 自动安装 |
| 环境变量 `~/.openclaw/.env` | 缺失 → 展示配置引导 |
| xiaohongshu MCP 服务 | 未安装 → 自动安装 |
| MCP 服务运行状态 | 未运行 → 自动启动 |
| 登录状态 | 未登录 → 获取二维码 |
| Docker 挂载目录 | 检测并记录路径 |

### 配置引导（仅在缺失时展示）

<details>
<summary>📋 环境变量配置</summary>

```bash
# 创建配置文件
touch ~/.openclaw/.env && chmod 600 ~/.openclaw/.env

# 必需变量
GOOGLE_API_KEY=your_google_api_key    # 图片生成
TAVILY_API_KEY=your_tavily_api_key    # 热点搜索
```

</details>

<details>
<summary>🎨 图片生成配置</summary>

配置文件: `~/.baoyu-skills/baoyu-image-gen/EXTEND.md`

```yaml
default_provider: google
default_quality: normal
default_image_size: 1K
default_model:
  google: gemini-3.1-flash-image-preview  # ⚠️ 注意后缀 -preview
```

</details>

<details>
<summary>📦 Docker 路径问题</summary>

⚠️ Docker 容器无法访问宿主机文件路径！

```bash
# 发布前复制图片到挂载目录
cp /root/.openclaw/workspace/xhs-images/{topic}/*.png /tmp/xhs_images/

# 使用容器内路径发布
images='["/app/images/01-cover.png",...]'
```

详见 [references/workflow-guide.md](references/workflow-guide.md) Phase 6

</details>

---

## 工作流程

```
Phase 1: 选题策划 (运营官)
  ↓ 搜索热点、竞品分析、内容矩阵规划
Phase 2: 内容创作 (笔杆子)
  ↓ 撰写标题+正文+标签
Phase 3: 内容审核 (运营官)
  ↓ 审核质量、检查调性
Phase 4: 图片生成 (baoyu-xhs-images)
  ↓ 分析→大纲→prompt→生成
Phase 5: 用户确认
  ↓ 预览、修改
Phase 6: 发布 (xiaohongshu MCP)
  ↓ 复制图片→使用容器路径→发布
Phase 7: 数据复盘 (运营官)
  → 监控数据、更新模板、优化策略
```

详细流程见 [references/workflow-guide.md](references/workflow-guide.md)

---

## Agent 分工

| Agent | 职责 | 参与阶段 |
|-------|------|----------|
| **运营官** | 选题策划、内容审核、数据复盘 | Phase 1, 3, 7 |
| **笔杆子** | 内容创作、标题优化、正文撰写 | Phase 2 |

---

## 账号配置

配置位置: `MEMORY.md`

```yaml
# 示例
账号名称: AI搞钱研究所
Slogan: 不吹不黑，只讲能用的AI干货
内容矩阵:
  AI工具: 40%
  AI搞钱: 30%
  AI科普: 20%
  AI编程: 10%
```

详见 [references/content-matrix.md](references/content-matrix.md)

---

## 数据分析标准

| 指标 | 爆款 | 正常 | 需优化 |
|------|------|------|--------|
| 收藏率 | >10% | 5-10% | <5% |
| 点赞率 | >5% | 2-5% | <2% |
| 评论率 | >1% | 0.3-1% | <0.3% |

详见 [references/analytics.md](references/analytics.md)

---

## 触发词

- 小红书运营
- 发小红书
- XHS 运营
- 笔记发布
- 小红书笔记

## 执行方式

1. **新选题**: 从 Phase 1 开始完整执行
2. **已有文案**: 从 Phase 4 开始生成图片
3. **已有图片**: 从 Phase 6 开始发布
4. **复盘**: 执行 Phase 7
