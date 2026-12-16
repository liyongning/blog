# 思考级别开到最高，反而可能更差？一文看懂：大模型、Agent 与"思考级别"

**当学习成为了习惯，知识也就变成了常识。** 感谢各位的 **关注**、**点赞**、**收藏**和**评论**。

新视频和文章会第一时间在微信公众号发送，欢迎关注：[李永宁lyn](https://gitee.com/liyongning/typora-image-bed/raw/master/202202171742614.jpg)

文章已收录到 [github 仓库 liyongning/blog](https://github.com/liyongning/blog)，欢迎 Watch 和 Star。

**[更多精彩内容](https://github.com/liyongning/blog/blob/main/README.md)**

<hr />

> 资料截止：2026-11-21。模型更新很快，文中数据都标了出处，建议以后自己去榜单上看最新情况（第二部分教你怎么看）。

大家平时用 AI 工具，或者看一些 AI 信息的时候，可能会有些疑问：

1. 市面上这么多模型，它们分别有什么区别？
2. 经常听到的 Claude Code、Codex，它们差在哪？
3. 大家常说的思考级别，是越高越好吗？为什么调高了就感觉变慢了？

这篇文章用 10 分钟回答这些问题。

---

## 30 秒速查


| 你的情况                | 建议                                                    |
| ------------------- | ----------------------------------------------------- |
| 日常问答、翻译、总结          | 快速低价档模型（Haiku / Luna / Hydrogen / Flash 这一类），思考级别 low |
| 写代码、改项目             | 编程 Agent + 强档模型，思考级别 medium 到 high                    |
| 特别难的问题（复杂设计、疑难 bug） | 最强档模型，思考级别 high 起步                                    |
| 成本敏感、数据不能出内网        | 开放权重模型（DeepSeek、Qwen、Kimi、GLM），自己部署                   |
| 不知道选哪个              | 先看榜单缩小范围，再拿自己的 3 到 5 个真实任务试一遍                         |


---

## 一、认识模型和 Agent

### 1. 模型全景：谁家有什么


|        | 闭源（只能调用接口）                                                                                                                                        | 开放权重（可以下载自己部署）                                                           |
| ------ | ------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| **国外** | Anthropic：Claude（Fable / Opus / Sonnet / Haiku）<br>OpenAI：GPT-6（Astra / Sol / Luna）<br>Google：Gemini 4（Carbon / Neon / Hydrogen…）<br>xAI：Grok 4.7 | Meta：Llama 4<br>Google：Gemma<br>OpenAI：gpt-oss                           |
| **国内** | 字节：豆包 Seed                                                                                                                                        | DeepSeek V4、阿里 Qwen 3.8、月之暗面 Kimi K3、智谱 GLM-5.3、MiniMax、小米 MiMo、腾讯混元 Hy4 |


注意：

- **每家都分"大杯中杯小杯"。** 比如 Claude 从强到弱是 Fable → Opus → Sonnet → Haiku。越强越贵越慢，越弱越便宜越快。
- **"开放权重"不等于"开源"。** 权重能下载，不代表训练数据公开，也不代表随便商用。比如 Kimi 用的是自定义许可证，年收入超过 2000 万美元的模型服务商要另签协议。

### 2. 开源和闭源差多远

> 打个比方：开放权重模型是"晚几个月上市的同款"。

- 按 Epoch AI（第三方 AI 研究机构）的统计，最强开放权重模型平均落后闭源前沿**约 4 个月**。
- 但在题目不公开、没法针对性刷分的**私有基准**上，差距是 **8 到 10 个月**。
- Artificial Analysis（第三方评测机构）的综合榜上：闭源第一 65 分，已放出权重的开放模型最高 35 分。

**结论：** 追求最强能力选闭源；追求低成本、私有化部署选开放权重。最强的开放权重模型目前基本出自国内厂商。

### 3. 各家擅长什么


| 厂商     | 口碑强项                | 榜单佐证（详见第二部分）                 |
| ------ | ------------------- | ---------------------------- |
| Claude | 写代码、Agent 长任务、长文档   | 综合榜第 1（Fable 5.2）；Web 开发榜前两名 |
| GPT    | 产品生态好、推理和数学；同档更快更便宜 | 综合榜第 2（GPT-6.2 Astra）        |
| Gemini | 多模态、超长上下文、对话体验      | 对话盲测榜第 1（Gemini 4 Carbon）    |
| 国内模型   | 便宜、可私有化部署           | 开放权重榜前列                      |


### 4. Agent 是什么

> 比喻：模型是"大脑"，Agent 是"大脑 + 手脚 + 记事本"。

普通对话是你问一句、它答一句。Agent（智能体）是你给它一个目标，它自己决定下一步，调用工具去做，看结果，再决定下一步，直到完成。

```mermaid
flowchart LR
    A[你给任务] --> B[模型思考下一步该做什么]
    B --> C[调用工具<br>比如读文件 / 搜索 / 跑命令]
    C --> D[看执行结果]
    D -->|没完成或出错| B
    D -->|完成| E[交付结果]
```

一个靠谱的 Agent 要具备四样东西：**工具**（能动手）、**状态**（记得做到哪了）、**循环**（能连续做很多步）、**纠错**（出错了能发现并修正）。

常见的 Agent 产品：


| 类型   | 代表                                                                       |
| ---- | ------------------------------------------------------------------------ |
| 编程   | Claude Code、Codex、GitHub Copilot、Antigravity CLI（Google）、Grok Build（xAI） |
| 调研   | 各家的 Deep Research（深度研究）功能                                                |
| 操作电脑 | 各家的 Computer Use（电脑操作）功能                                                 |


---

## 二、怎么看评测，怎么搭配

### 1. 评测速查表：以后自己该去哪看


| 想了解       | 去看                                                                       | 它测什么            | 注意                |
| --------- | ------------------------------------------------------------------------ | --------------- | ----------------- |
| 模型综合能力    | [Artificial Analysis](https://artificialanalysis.ai/leaderboards/models) | 编程、科学、知识、办公四类难题 | 还有价格、速度数据         |
| 用起来顺不顺手   | [LMArena](https://lmarena.ai/leaderboard)                                | 真人盲测投票选更好的回答    | 反映偏好，不等于正确率       |
| 开源闭源差距    | [Epoch AI](https://epoch.ai/topics/open-models)                          | 长期趋势研究          | 更新频率较低            |
| 修真实代码 bug | [SWE-bench Pro](https://labs.scale.com/leaderboard/swe_bench_pro_public) | 在真实仓库里修 bug     | 官方榜还没测最新一代        |
| Agent 实战  | [Terminal-Bench](https://www.tbench.ai/leaderboard)                      | 在命令行里完成真实任务     | 按"Agent + 模型"组合排名 |


### 2. 读榜原则

1. **看误差范围。** 差 3 个百分点、误差 ±3%，等于"并列"。
2. **分清自报和官方。** 网传"Fable 5.2 在 SWE-bench Pro 上 93%"是厂商自己测的；官方榜上第一名只有 61.5%，测法不同，不能放一起比。
3. **看测试时间和版本。** 榜单几周就变，11 月初综合第一还是 Gemini。
4. **榜单 ≠ 体感。** 榜单只看"最后做没做对"，不看"过程好不好用"：理解意图、不乱改代码、沟通方式，这些都测不出来。而且榜单用最高思考级别，你日常用的是默认级别。

### 3. 案例：Agent 和模型怎么搭配

Terminal-Bench 4.1 官方榜（在命令行里完成真实任务）：


| Agent + 模型                         | 解决率       |
| ---------------------------------- | --------- |
| Claude Code + Opus 5.5 / Fable 5.2 | 65.8%     |
| Antigravity CLI + Gemini 4 Carbon  | 64.5%     |
| Codex + GPT-6.2 Astra              | 62.1%     |
| **Claude Code + Kimi K3.1 Pro**    | **59.7%** |
| Claude Code + GLM-5.3              | 41.2%     |
| Claude Code + DeepSeek V4.1 Flash  | 38.5%     |
| Claude Code + Kimi K3（上一代）         | 23.0%     |


能看出三件事：

- **原生组合最稳。** Claude Code 配 Claude、Codex 配 GPT，都是厂商自己调得最充分的组合。
- **Claude Code 可以换别家模型。** Kimi K3.1 Pro 放进去也有 59.7%，是非 Anthropic 模型里的第一。
- **版本影响巨大。** 同是 Kimi，K3 只有 23%，K3.1 Pro 是 59.7%。说某家模型"好不好用"，要具体到版本。

### 4. 最靠谱的方法：自己测

榜单只能帮你缩小范围。最后拿 3 到 5 个自己的真实任务，固定输入，换不同组合各跑一遍，记录四项：

**成功率 · 人工修改量 · 耗时 · 成本**

---

## 三、思考级别：为什么会影响质量和速度

### 1. 怎么调

> 比喻：思考级别就是"允许它打多长的草稿"。


| 任务           | 建议级别        | 收益      | 代价          |
| ------------ | ----------- | ------- | ----------- |
| 聊天、翻译、分类     | low         | 快、便宜    | 难题容易出错      |
| 日常写代码、多步工具调用 | medium      | 质量和速度平衡 | —           |
| 复杂设计、疑难问题    | high        | 明显更准    | 慢、贵         |
| 极少数不计成本的任务   | xhigh / max | 再挤一点上限  | 可能慢几倍，收益不稳定 |


两个要点：

- **同名级别不能跨家比较。** OpenAI 的 high 和 Gemini 的 high，实际花的算力完全不同；同一家不同模型之间也不一样。
- **默认值也不同。** 以 Claude 为例：Opus 5.5 和 Haiku 5.5 默认 medium，Sonnet 5.5 默认 high，Fable 5.2 的思考关不掉。

Anthropic 官方的建议：简单任务用 low；对质量要求高的至少用 high；**调高默认值之前，先拿真实任务测一下有没有收益**。想太多不一定更好，有研究专门讨论过模型在 "2+3=?" 这种题上"过度思考"的问题。

### 2. 为什么思考能提升质量

**模型的层数是固定的，一次能做的推理步数有上限。** 就像心算，题目都在眼前，但一口气只能算这么多步。

思考就是给它一张**草稿纸**：

```mermaid
flowchart LR
    Q[题目] --> S1[草稿第 1 步]
    S1 --> S2[草稿第 2 步]
    S2 --> S3[……]
    S3 --> A[最终答案]
    S1 -.写下的中间结果<br>后面随时可以引用.-> A
```

- 每多写一个草稿字，模型就多做一轮完整计算，相当于"把心算变成笔算"。
- 中间结论写在纸上，后面直接引用，不用重新算。
- 但草稿纸要**会用**才有效：现在的推理模型都是专门训练过"怎么打草稿"的。
- 小提醒：模型写出来的思考过程，不一定就是它真实的计算过程（Anthropic 2025 年有研究专门讨论过）。

### 3. 为什么调高就变慢，强模型为什么天生慢

[人人都能读懂的大模型推理全流程](https://mp.weixin.qq.com/s/SFw7x3ajJ1vvIaHVyWKvrQ)

模型是**一个字一个字往外吐**的。总耗时大致等于：

> **总耗时 ≈ 要吐多少字 × 每个字多慢 + 排队等待**

```mermaid
flowchart TD
    T[总耗时] --> N[要吐多少字]
    T --> P[每个字多慢]
    T --> W[排队等待]
    N --> N1[思考级别越高<br>草稿越长]
    N --> N2[回答本身的长度]
    P --> P1[模型规模<br>层数 / 宽度 / 激活参数]
    W --> W1[服务器有多忙<br>厂商给你分多少硬件]
```

**① 要吐多少字：思考级别的影响就在这里。** 级别越高，草稿越长。Artificial Analysis 的实测里，Opus 5.5 开到最高级别，第一个答案字出来前要等 357 秒，比更强的 Fable 5.2（247 秒）还久。**想多久，往往和模型多大一样重要。**

**② 每个字多慢：强模型天生慢就慢在这里。** 每吐一个字，模型所有参与计算的参数都要过一遍。DeepSeek 公开了数据，正好可以对比：


|          | V4-Flash（快档） | V4-Pro（强档） |
| -------- | ------------ | ---------- |
| 层数       | 43 层         | 61 层       |
| 每层宽度     | 4096         | 7168       |
| 每个字激活的参数 | 130 亿        | 490 亿      |


> 比喻：层数像流水线有几道工序，宽度和激活参数像每道工序要搬多少零件。Flash 工序少三成，零件只有四分之一，所以快。

Claude、GPT、Gemini 没公开这些数据，但道理相同。价格也能侧面看出差距：Haiku 5.5 的价格是 Fable 5.2 的八十分之一。

**③ 排队等待：硬件投入的影响。** 厂商为了省钱，会把很多人的请求拼在一起算，总量大了，每个人就慢了。Anthropic 的 Fast mode（快速模式）就是反过来：同一个模型，花 2 倍价格，最多换来 2.5 倍的速度。

---

## 写在最后

- 模型有强弱，**按任务选**，不用永远选最强的。
- Agent 是"大脑 + 手脚"，**原生组合最稳**，换模型要具体看版本。
- 思考级别是"草稿长度"，**难题才需要长草稿**。
- 榜单帮你缩小范围，**最终以自己的实测为准**。

---

## 附录：来源

- 人人都能读懂的大模型推理全流程：[https://mp.weixin.qq.com/s/SFw7x3ajJ1vvIaHVyWKvrQ](https://mp.weixin.qq.com/s/SFw7x3ajJ1vvIaHVyWKvrQ)

来源等级：【官方】厂商文档 / 【评测】评测机构官方页面 / 【第三方】媒体或社区转载

- 【评测】Artificial Analysis 榜单与指数说明：[https://artificialanalysis.ai/leaderboards/models](https://artificialanalysis.ai/leaderboards/models) ；[https://artificialanalysis.ai/articles/artificial-analysis-intelligence-index-v5](https://artificialanalysis.ai/articles/artificial-analysis-intelligence-index-v5)
- 【评测】Terminal-Bench 4.1：[https://www.tbench.ai/leaderboard](https://www.tbench.ai/leaderboard)
- 【评测】SWE-bench Pro（Scale AI）：[https://labs.scale.com/leaderboard/swe_bench_pro_public](https://labs.scale.com/leaderboard/swe_bench_pro_public)
- 【评测】Epoch AI：[https://epoch.ai/topics/open-models](https://epoch.ai/topics/open-models)
- 【第三方】LMArena 排名（官网 [https://lmarena.ai/leaderboard](https://lmarena.ai/leaderboard) 抓取被拒，排名取自 11 月第三方转载）
- 【官方】DeepSeek V4 技术报告：[https://arxiv.org/pdf/2606.19348](https://arxiv.org/pdf/2606.19348)
- 【官方】DeepSeek 接入 Claude Code / Codex：[https://api-docs.deepseek.com/quick_start/agent_integrations/claude_code/](https://api-docs.deepseek.com/quick_start/agent_integrations/claude_code/) ；[https://api-docs.deepseek.com/quick_start/agent_integrations/codex/](https://api-docs.deepseek.com/quick_start/agent_integrations/codex/)
- 【官方】Kimi K3：[https://github.com/MoonshotAI/Kimi-K3](https://github.com/MoonshotAI/Kimi-K3) ；Qwen3.8：[https://qwen.ai/blog?id=qwen3.8](https://qwen.ai/blog?id=qwen3.8) ；GLM-5.3：[https://x.com/Zai_org/status/2088132965922476159](https://x.com/Zai_org/status/2088132965922476159)
- 【官方】Gemini 4：[https://blog.google/innovation-and-ai/models-and-research/gemini-models/](https://blog.google/innovation-and-ai/models-and-research/gemini-models/) ；GPT-6：[https://openai.com/index/gpt-6-astra/](https://openai.com/index/gpt-6-astra/)
- 【官方】Claude 图片输入文档：[https://platform.claude.com/docs/en/build-with-claude/vision](https://platform.claude.com/docs/en/build-with-claude/vision)
- 论文：Wei 等 2022（思维链）；Merrill & Sabharwal 2023、Li 等 2024（思维链的理论表达能力）；Goyal 等 2023（pause tokens）；DeepSeek-R1 2025；Anthropic 2025《Reasoning Models Don't Always Say What They Think》

<hr />

**当学习成为了习惯，知识也就变成了常识。** 感谢各位的 **关注**、**点赞**、**收藏**和**评论**。

新视频和文章会第一时间在微信公众号发送，欢迎关注：[李永宁lyn](https://gitee.com/liyongning/typora-image-bed/raw/master/202202171742614.jpg)

文章已收录到 [github 仓库 liyongning/blog](https://github.com/liyongning/blog)，欢迎 Watch 和 Star。

**[更多精彩内容](https://github.com/liyongning/blog/blob/main/README.md)**
