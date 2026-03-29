---
name: writing-workflow
description: Blue 专属十段式写作工作流（自动流转版）。收到 Brief 后自动执行阶段 3-9，产出 draft.md + cover.jpg + self-review.json + metadata.json。当 Dazhao 下发 Brief 或收到"开始生产"指令时自动触发。HTML 转换由发布 Skill（baoyu-post-to-wechat）在发布时自动完成，Blue 不手写 HTML。
---

# 十段式写作工作流（Blue 自动流转版）

## 核心铁律

1. **自动流转** — 阶段 3-9 连续执行，完成后整体提交 Dazhao 终检
2. **所有数据必须有来源** — 不确定的数据对照 intel 素材验证，不猜测
3. **每个阶段输出保存到产出目录** — `project/topic-workspace/{topic}/blue/`，防止进度丢失
4. **自检 ≥ 85 分才提交** — 不通过自行修改（最多 2 次），仍不过则向 Dazhao 说明情况
5. **费用管控** — 单选题 10 元上限，封面图最多 3 次，接近 8 元停止生图

---

## 十阶段概览

| 阶段 | 名称 | 状态 |
|------|------|------|
| 1 | 确认选题和创作目标 | **跳过** — Brief 已由 Dazhao 下发 |
| 2 | 深度调研 | **跳过** — 素材已由 Alice 收集，读取 `{topic}/intel/` |
| 3 | 内容创作（3000-10000字） | 自动执行 |
| 4 | 第一遍审校：事实核查 | 自动执行 |
| 5 | 第二遍审校：降 AI 味 | 自动执行（humanize-chinese Skill + 禁用表达列表） |
| 6 | 第三遍审校：排版润色 | 自动执行 |
| 7 | 标题创作（20 个方案） | 自动选择最佳标题 |
| 8 | 最终审阅 | 自动执行，产出 draft.md + metadata.json |
| 9 | 十维度自检（≥ 85 分） | 自动执行，不通过自行修改 |
| 10 | 发布 | **跳过** — 发布由 Dazhao 终检后触发 |

**字数规范**：科普 3000-5000 / 工具 4000-6000 / 编程 6000-8000 / 创业 8000-10000

---

## 产出文件结构

```
project/topic-workspace/{topic}/blue/
├── draft.md            # Markdown 源（写作/审校/发布用）
├── cover.jpg           # 封面图（1024px，JPEG 格式）
├── self-review.json    # 自检报告（十维度评分）
├── metadata.json       # 文章元数据
└── context.json        # 进度上下文（每阶段更新）
```

> **HTML 转换**：`draft.md` → 微信富文本 HTML 由 `baoyu-post-to-wechat` 在发布时自动完成（内部调用 `md-to-wechat.ts`），Blue 不手写 HTML。

`context.json` 格式：
```json
{
  "topic": "选题标题",
  "selected_title": "Blue 选定的最佳标题",
  "current_stage": 3,
  "completed_stages": [3, 4, 5, 6, 7, 8, 9],
  "article_type": "工具",
  "target_words": "4000-6000",
  "self_review_score": 88,
  "last_updated": "2026-03-20T10:00:00"
}
```

---

## 详细参考文档

- **完整阶段步骤**：`references/writing-workflow.md` — 每个阶段的操作细节、文章结构模板
- **质检评分标准**：`references/quality-check.md` — 十维度权重、评分细则、自检报告模板
- **内容风格规范**：`references/style-guide.md` — 降 AI 味原则、排版规范、配图风格、数据引用规范

> 开始执行写作流程时，先读取 `references/writing-workflow.md` 获取每个阶段的详细操作步骤。

---

## 执行入口

收到 Dazhao 下发 Brief 后：

1. 读取 `{topic}/brief.json` 确认选题、文章类型、字数要求
2. 读取 `{topic}/intel/` 获取 Alice 收集的情报素材
3. 读取 `{topic}/taste-refs/` 获取品位参考（如有）
4. 读取 `project/style/` 获取品牌调性和微信平台风格配置
5. 依次执行阶段 3 → 9
6. 自检 ≥ 85 分 → `sessions_send` 通知 Dazhao 成品已提交

---

## 异常处理

### 自检不通过（< 85 分）
自行修改重试，最多 2 次。仍不过 → 提交 Dazhao 说明情况和当前分数。

### 素材不足
如 intel 素材不足以支撑文章深度，sessions_send 通知 Dazhao，请求补充素材。

### 费用接近上限
接近 8 元时停止图片生成，使用已有最佳版本，在提交时告知 Dazhao 费用情况。
