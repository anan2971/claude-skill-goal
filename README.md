# `goal` — a Claude Code skill for long-running agent campaigns

Turn a one-line goal into a **dispatchable, interruptible, verifiable, resumable** multi-agent job.

Every rule in this skill is lifted from a public, message-by-message transcript of a real
multi-agent campaign — Anthropic's [Riemann-zeta run](https://www.anthropic.com/research/riemann-zeta)
(60 subagents, 2,400 shell commands, 31M output tokens, 1.5 days, **30 of 60 agents failed by
design**). Sources and exact figures: [`references/provenance.md`](references/provenance.md).

It is not a collection of best-practice platitudes. It is what that transcript actually shows works.

---

## 为什么需要它

给一句话目标就开干，失败方式很固定：单线程推进、状态全在上下文里、一次压缩/崩溃就失忆、
失败分支不留记录（于是重复踩）、结果没有独立验证、最后交出一份**你自己也说不清该不该信**的东西。

这个 skill 不替你做事。它在**开工前**把目标补成一份能长时间无人值守跑下去的作业。

## 安装

```bash
git clone https://github.com/anan2971/claude-skill-goal ~/.claude/skills/goal
```

放进 `~/.claude/skills/`（个人全局）或项目的 `.claude/skills/`（随仓库走）都可以。

## 用法

```
/goal 把支付链路 p99 从 800ms 压到 300ms
/goal 这个课题你自己往下做,跑一晚上
```

或者不打斜杠——描述一个大目标 + 期望长时间推进，它会自己触发：
「帮我搞定 X」「把 X 推到 Y」「多开几个 agent 去做」「keep going until it's done」。

也可以用来**救一个已经跑偏的长任务**（没有失败记录、停止条件不清、结果没人敢信）。

**小任务不要用**：改一个 bug、写一个脚本、答一个有答案的问题 → 直接干。
skill 里第一步就是闸门，会自己劝退。

## 它做什么

| 步骤 | 内容 |
|---|---|
| 0 | **闸门**——三问判断值不值得上这套开销 |
| 1 | **目标量化**成"数字+动词"，写 `GOAL.md`（判决枚举 / 预算上限 / 明确不做） |
| 2 | **拆正交杠杆**，生成 N 个方向**只放行 M 个**，其余挂起等一句话 |
| 3 | **落盘协议**——`GOAL.md` / `LEDGER.md` / `REPORT.md`(骨架先行 + `Status:` 状态机) / `notes.md` / `launch.sh` |
| 4 | **brief 写成研究备忘录**，不是工单（READ FIRST + `[我猜的]` 标注 + 必选 RED-TEAM 项 + **授权反驳**） |
| 5 | **回传契约固定**：`Verdict: <TOKEN>` + 路径 + ≤4 条发现 + Top risk + "什么输入能达到" |
| 6 | **验证按成本从低到高**：双实现对比 → 先证伪再证明 → 已知答案负控制 → 盲审各攻一节 → 从零重推 → 自己逐行读 → 冷读 |
| 7 | **续跑与恢复**：GO 协议、长沉默不是卡死、`grep` 拿状态、**resume 原 agent 而非重开** |
| 8 | **收尾**：分层报置信度、说清结果"不是"什么、风险按爆炸半径排、留"禁重做"台账 |

## 三个最容易搞错的判断口径

- **撞到墙 ≠ 找到门。** 一堆一致的负面结果感觉像势头，其实不是。
- **空洞(vacuous) ≠ 错(wrong)。** 先问"是我的仪器太弱，还是假设被否定了"。原始案例里正是这个区分保下了整个结果（−0.927 → +0.502）。
- **量化的障碍是资产，不量化的障碍是噪音。** 失败分支必须带回把它判死的那个量。

## 目录

```
goal/
├── SKILL.md                          八步主流程 + 三个判断口径
├── scripts/init_campaign.sh          脚手架:建目录 + 骨架文件 + launch.sh(幂等,可在崩溃后重跑)
└── references/
    ├── brief-template.md             可抄的 brief 模板 + 盲审/从零重推变体 + 常见写坏对照表
    ├── verification-ladder.md        七层验证阶梯,每层带可抄的代码模式
    ├── failure-modes.md              真实发生过的坑(机器层面 + 判断层面)
    └── provenance.md                 出处、定量事实、人类输入全文、转述口径提醒
```

`scripts/init_campaign.sh` 可以独立使用，跟 Claude 无关：

```bash
bash scripts/init_campaign.sh ./my-campaign "把 p99 从 800ms 压到 300ms"
```

## 对写代码最直接有用的三条

即使你不做多 agent 编排，这三条也能立刻用在 code review 和测试上：

1. **双实现交叉校验，且把差值做成结果表里每行都带的常驻列**——不是偶尔跑的单测。
2. **已知答案的负控制**：在必定为假的输入上跑同一条流水线。**一个只会说 yes 的检查器等于没有检查器。**
3. **盲审时给每个 reviewer 指定一个不同的攻击面**（并发 / 边界 / 错误路径 / 接口契约 / 性能），互相不可见，其中一个要求"先自己独立实现一遍，再允许读原文"。派 3 个 agent"review 一下"只会拿回 3 份重叠的表层意见。

## 相关

Skills that pair well: `experiment-design`, `reviewer-critique`, `research-log`, `concise-style`.

## License

MIT
