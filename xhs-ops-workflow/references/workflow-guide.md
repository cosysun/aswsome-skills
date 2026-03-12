# 小红书运营详细工作流指南

## Phase 1: 选题策划 (运营官 Agent)

### 输入
- 无（主动搜索）

### 输出
- 选题报告
- 发布计划

### 执行步骤

#### Step 1.1: 小红书内部热点搜索 (xhs-search)

**搜索策略**:
1. 搜索账号定位相关关键词
2. 按热度排序（最多点赞/收藏/评论）
3. 分析爆款笔记特征

**示例搜索**:
```bash
# AI 工具类
xhs-search "AI工具" --sort-by 最多收藏 --note-type 图文

# AI 搞钱类
xhs-search "AI搞钱" --sort-by 最多点赞

# 最新热点
xhs-search "AI" --sort-by 最新 --publish-time 一周内
```

**分析要点**:
- 爆款标题特征
- 内容结构
- 点赞/收藏比（收藏率高 = 干货多）
- 发布时间规律

#### Step 1.2: 外部热点验证 (Tavily)

**搜索策略**:
1. 行业趋势搜索
2. 竞品分析
3. 热点新闻

**示例搜索**:
```bash
tavily-search "2026 AI工具 小红书 热点"
tavily-search "AI工具 趋势" --topic news
```

#### Step 1.3: 数据整合分析

对比内外部数据：
- 小红书热度 vs 外部热度
- 竞争激烈程度
- 用户需求痛点
- 最佳切入点

#### Step 1.4: 输出选题报告
   - 选题方向
   - 预期效果
   - 发布时间

---

## Phase 2: 内容创作 (笔杆子 Agent)

### 输入
- 选题报告

### 输出
- 标题
- 正文
- 标签

### 执行步骤

1. **撰写标题**
   - 吸睛、有争议、有干货感
   - 参考爆款标题模板

2. **撰写正文**
   - 干货内容、结构清晰
   - 符合账号调性

3. **添加标签**
   - 5-10 个相关标签
   - 包含热门标签和垂直标签

---

## Phase 3: 内容审核 (运营官 Agent)

### 输入
- 文案内容

### 输出
- 通过 / 修改建议

### 审核标准

| 项目 | 标准 |
|------|------|
| 账号调性 | 是否符合定位 |
| 标题 | 是否吸睛 |
| 内容 | 是否有干货 |
| 标签 | 是否精准 |

### 结果处理
- **通过** → 进入 Phase 4
- **需修改** → 返回 Phase 2

---

## Phase 4: 图片生成 (baoyu-xhs-images)

### 输入
- 文案内容

### 输出
- 图片系列 (01-cover.png, 02-*.png...)

### 执行步骤

1. **分析内容** → `analysis.md`
   - 内容类型
   - 目标受众
   - 爆款潜力

2. **生成大纲** → `outline.md`
   - 图片数量
   - 每张内容
   - 布局规划

3. **风格选择** (自动)
   | 内容信号 | 风格 |
   |----------|------|
   | 美妆时尚 | cute |
   | 知识工具 | notion |
   | 警告重要 | bold |
   | 生活情感 | warm |
   | 教程学习 | chalkboard |

4. **生成 Prompt** → `prompts/*.md`
   - 封面 prompt
   - 内容 prompt
   - 结尾 prompt

5. **生成图片**
   - 后端: Google Gemini
   - 质量: normal (1K)
   - 输出图片文件

### 文件结构
```
xhs-images/{topic-slug}/
├── source.md
├── analysis.md
├── outline.md
├── prompts/
│   ├── 01-cover.md
│   └── 02-content.md
├── 01-cover.png
└── 02-content.png
```

---

## Phase 5: 用户确认

### 输入
- 图片 + 文案

### 输出
- 确认 / 修改

### 执行步骤

1. 展示预览
2. 用户确认
   - **确认** → 进入 Phase 6
   - **修改** → 返回 Phase 4

---

## Phase 6: 发布 (xiaohongshu MCP)

### 输入
- 图片 + 标题 + 正文 + 标签

### 输出
- 发布成功

### ⚠️ Docker 路径问题（必读）

**问题**: xiaohongshu-mcp 以 Docker 容器运行时，无法访问宿主机文件路径。

**现象**: 日志显示 `图片文件不存在: /root/.openclaw/workspace/...`

**解决方案**:

#### 方案 A: 复制到挂载目录（推荐）

```bash
# 1. 确认挂载目录
docker inspect xiaohongshu-mcp --format='{{json .Mounts}}' | jq .
# 输出类似: /tmp/xhs_images -> /app/images

# 2. 复制图片到挂载目录
cp /root/.openclaw/workspace/xhs-images/{topic}/*.png /tmp/xhs_images/

# 3. 使用容器内路径发布
mcporter call --server xiaohongshu-mcp publish_content \
  images='["/app/images/01-cover.png","/app/images/02-content.png"]' \
  ...
```

#### 方案 B: 修改 Docker 挂载

```yaml
# docker-compose.yml
services:
  xiaohongshu-mcp:
    volumes:
      - /root/.openclaw/workspace/xhs-images:/app/images
      - /tmp/xhs_data:/app/data
```

然后重启容器：
```bash
docker compose down && docker compose up -d
```

### 执行步骤

1. **检查图片路径**
   - 如果是 Docker 部署，确认图片在挂载目录内
   - 使用容器内路径 `/app/images/xxx.png`

2. **发布笔记**
   ```bash
   mcporter call --server xiaohongshu-mcp publish_content \
     --timeout 300000 \
     title="标题" \
     content="正文内容" \
     images='["/app/images/01-cover.png","/app/images/02-content.png"]' \
     tags='["标签1","标签2"]'
   ```

3. **定时发布（可选）**
   ```bash
   # ISO8601 格式，支持 1 小时至 14 天内
   schedule_at="2026-03-11T09:00:00+08:00"
   ```

4. **验证发布结果**
   - 检查返回的 PostID
   - 在小红书 App 查看笔记

### 错误处理

| 错误 | 处理 |
|------|------|
| 超时 | 重试（最多 3 次） |
| 图片不存在 | 检查路径，复制到挂载目录 |
| 未登录 | 获取二维码，等待扫码 |
| 内容违规 | 修改内容后重试 |

---

## Phase 7: 数据复盘 (运营官 Agent)

### 输入
- 发布成功通知

### 输出
- 数据分析
- 优化建议
- 爆款模板更新

### 执行步骤

1. **获取笔记数据**
   ```bash
   # 通过 MCP 获取笔记详情
   mcporter call --server xiaohongshu-mcp get_feed_detail \
     feed_id="笔记ID" \
     xsec_token="token"
   ```

2. **计算关键指标**
   - 收藏率 = 收藏数 / 浏览数
   - 点赞率 = 点赞数 / 浏览数
   - 评论率 = 评论数 / 浏览数

3. **记录数据**
   - 更新 `memory/xhs-analytics.md`
   - 记录发布时间、数据表现、爆款因素

4. **更新爆款模板库**
   - 收藏率 >10% → 提取标题模板
   - 点赞率 >5% → 提取封面风格
   - 评论率 >1% → 提取互动话术

### 监控周期

| 周期 | 目的 |
|------|------|
| 24h | 初步数据 |
| 7d | 周期表现 |
| 30d | 长期效果 |

### 判断标准

| 指标 | 爆款 | 正常 | 需优化 |
|------|------|------|--------|
| 收藏率 | >10% | 5-10% | <5% |
| 点赞率 | >5% | 2-5% | <2% |
| 评论率 | >1% | 0.3-1% | <0.3% |

### 输出内容

1. **数据记录**
   ```markdown
   # xhs-analytics.md
   ## 2026-03-10 - 收藏率暴涨280%！6款小红书AI神器
   - 浏览: XXX
   - 点赞: XXX (X%)
   - 收藏: XXX (X%)
   - 评论: XXX (X%)
   - 爆款因素: 标题吸睛、干货密度高
   ```

2. **策略调整**
   - 反馈到 Phase 1 选题决策
   - 下一轮运营更精准
