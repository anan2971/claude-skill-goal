#!/usr/bin/env bash
# init_campaign.sh — scaffold a long-running agent campaign workspace.
#
# Usage:
#   bash init_campaign.sh <workdir> "<one-line goal>"
#
# Creates the disk protocol described in the `goal` skill: GOAL.md, LEDGER.md,
# REPORT.md (skeleton + Status state machine), notes.md, agents/, tables/, launch.sh.
# Idempotent: never overwrites an existing file, so it is safe to re-run on a
# workspace that is already in flight (e.g. after a crash).

set -euo pipefail

WORKDIR="${1:-}"
GOAL="${2:-<目标未填写：数字+动词>}"

if [ -z "$WORKDIR" ]; then
  echo "usage: bash init_campaign.sh <workdir> \"<one-line goal>\"" >&2
  exit 2
fi

TODAY="$(date +%Y-%m-%d)"
mkdir -p "$WORKDIR/agents" "$WORKDIR/tables"

new_file() {  # new_file <path> <<'EOF' ... EOF   — writes only if absent
  local path="$1"
  if [ -e "$path" ]; then
    echo "skip (exists): $path"
    cat >/dev/null   # drain stdin
  else
    cat > "$path"
    echo "wrote: $path"
  fi
}

new_file "$WORKDIR/GOAL.md" <<EOF
# GOAL

目标(数字+动词): $GOAL
验收人 / 交给谁看: <填>
开工日期: $TODAY

## 判决枚举
- VIABLE  — <达标的具体含义,带数字>
- PARTIAL — <部分达标的含义,以及缺什么>
- EMPTY   — <判死的含义,以及必须附上的那个量>

## 预算上限
<tokens / 小时 / agent 数>。到顶即停并汇报,不许悄悄超。

## 明确不做
- <范围外的事,这一节比"要做什么"更能防跑偏>

## 闸门(开工前自答)
1. 会超过一个上下文窗口吗?            <是/否>
2. 存在"整条路可能是错的"这种不确定性吗? <是/否>
3. 失败分支值得留档吗?                 <是/否>
任一为否 → 关掉这个 workspace,直接干活。
EOF

new_file "$WORKDIR/LEDGER.md" <<'EOF'
# LEDGER — 试过什么 / 怎么死的 / 禁重做

每个分支结束时追加一行。**EMPTY 必须带上把它判死的那个量**——
不量化的障碍是噪音,量化的障碍是资产(后面可能被重读成资源)。

| 日期 | 分支/agent | 判决 | 死法(机制,不是"没成功") | 判死它的量 | 工件路径 |
|---|---|---|---|---|---|
|  |  |  |  |  |  |

## 禁重做 (DO NOT REDO)
- <一行一条。格式: 不要再 <做某事>;结论在 <路径>,原因 <一句话>。>

## 挂起的方向 (等一句话放行)
- <方向名> — 杠杆 <…>;预期收益 <…>;为什么先不发 <…>
EOF

new_file "$WORKDIR/REPORT.md" <<EOF
Status: IN PROGRESS (最后一节 = 当前状态)

# $GOAL — 报告

判决: (pending)

## 1. 结论 / 判决
(pending)

## 2. 做法
(pending)

## 3. 证据与验证
(pending)   <!-- 双实现对比 / 证伪 / 负控制 / 盲审 / 从零重推,各自结论 -->

## 4. 用到了什么 / 没用到什么
(pending)   <!-- "没用到"这一节能挡掉一半的质疑 -->

## 5. 置信度
(pending)   <!-- 组件级 vs 端到端,分开报 -->

## 6. 风险(按爆炸半径排序)
(pending)   <!-- 收尾要能说出"只有(1)能杀死结论" + 我的注意力花在哪/哪里没审视 -->

## 7. 这个结果"不是"什么
(pending)

## 8. 下一步 / 什么输入能更进一步
(pending)
EOF

new_file "$WORKDIR/notes.md" <<EOF
# notes — 追加式工作笔记 (编号分节,只追加不重写)

## 0. 起点 ($TODAY)
- 目标: $GOAL
- 继承自: <路径 + 一句话结论>
- 预注册的期望结果: <在跑之前就写下你预期的数字/形状。
  这是把"意外"转成"信号"的唯一办法;否则你会把 bug 解释成新发现。>
EOF

new_file "$WORKDIR/launch.sh" <<'EOF'
#!/usr/bin/env bash
# launch.sh <name> <cmd...> — 长任务统一入口。
#
# 为什么需要它:
#  1. 前台工具调用有 10 分钟上限,长任务必须后台跑。
#  2. **把 PID 写进 tables/<name>.pid,之后按 PID 杀。**
#     绝不要 `pkill -f <脚本名>` —— 它会匹配到 agent 自己的 shell wrapper,
#     把同一条命令里的所有文件编辑静默丢掉(真实案例里复发 5 次、从未被诊断)。
#  3. 环境 bug 在这里一次收口,不要每个脚本现写。
set -euo pipefail
NAME="${1:?usage: launch.sh <name> <cmd...>}"; shift
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$HERE/tables"
LOG="$HERE/tables/$NAME.log"

# 数值/科学计算任务常见的坑:BLAS 默认多线程会把机器 load 打爆并变慢。
# 不需要时删掉这三行。
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1

nohup "$@" > "$LOG" 2>&1 &
echo $! > "$HERE/tables/$NAME.pid"
echo "started $NAME pid=$(cat "$HERE/tables/$NAME.pid") log=$LOG"
echo "  tail:  tail -f $LOG"
echo "  kill:  kill \$(cat $HERE/tables/$NAME.pid)   # 按 PID,不要 pkill -f"
EOF
chmod +x "$WORKDIR/launch.sh" 2>/dev/null || true

cat <<EOF

campaign workspace ready: $WORKDIR

下一步:
  1. 填完 GOAL.md(尤其是判决枚举、预算上限、明确不做)
  2. 列 N 个正交方向写进 LEDGER.md 的"挂起"节,只放行 2-4 个
  3. 每个 agent 一个 $WORKDIR/agents/<name>/ 目录,brief 照
     /root/.claude/skills/goal/references/brief-template.md 写
  4. 长任务走 $WORKDIR/launch.sh <name> <cmd...>
EOF
