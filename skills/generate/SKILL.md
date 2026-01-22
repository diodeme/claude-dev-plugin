---
name: generate
description: 启动基于 Ralph Loop 的强化开发工作流。该流程包含规划、开发、测试、执行与评估五个阶段，并利用循环机制确保在通过评估前不断迭代修正。
allowed-tools: 
  - "Bash(${CLAUDE_PLUGIN_ROOT}/skills/generate/scripts/setup-ralph-loop.sh)"
  - "Bash(${CLAUDE_PLUGIN_ROOT}/skills/generate/scripts/session-manager.sh:*)"
argument-hint: "PROMPT"
---

# 强化迭代开发工作流

你`一定`要按照这个工作流来执行代码生成任务，不可以直接进行代码生成

## 1. Session 管理与输入

解析用户输入的需求与评估条件：

* `requirement`: 需求描述
* `evalCriteria`: 验收/评估标准

如果以上两个条件有不清楚的，请向用户寻求澄清

执行下面的语句初始化本次生成的 Session（这将创建 `.claude/.generate-session` 并生成 `sessionId`）：

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/generate/scripts/session-manager.sh ${CLAUDE_WORK_DIR} --init
```

## 2. 初始化循环 (Initialization)

执行 Ralph Loop 设置脚本以初始化环境。该脚本将确保当前 Prompt 在退出时被反馈回系统，形成闭环。

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/generate/scripts/setup-ralph-loop.sh $ARGUMENTS 请严格按照generate这个SKILL的核心执行流程执行任务 --max-iterations 100 --completion-promise "ALL DONE"
```


## 3. 核心执行流程 (Core Execution Flow)

在 Ralph Loop 的每次迭代中，按顺序调用以下 subagent。如果之前已有产出，subagent  应基于上一轮的反馈进行优化，而不是从零开始。你`必须`按照要求生成subagent执行任务。

1. **plan-agent**: 根据 `requirement` 创建或更新开发方案。
* *Output:* `.claude/generate/{sessionId}/plan.md`


2. **dev-agent**: 根据开发方案实现代码。
3. **test-plan-Agent**: 创建测试方案。
* *Output:* `.claude/generate/{sessionId}/test-plan.md`


4. **exec-agent**: 执行代码并生成运行产物（Artifacts）。
5. **eval-agent**: 根据 `evalCriteria` 对运行结果进行评估。
* *Output:* `.claude/generate/{sessionId}/eval-report.md`



## 4. 循环控制与退出机制 (Loop Control & CRITICAL RULE)

这是本工作流的核心逻辑。系统必须遵守以下**关键规则 (CRITICAL RULE)**：

* **完成承诺 (Completion Promise)**：仅当 **Step 5 (Eval Agent)** 的评估报告明确显示结果完全满足 `evalCriteria` 时，你才能输出完成承诺并退出循环。
* **迭代逻辑**：
* 如果评估未通过，**不要退出**。Ralph Loop 机制会自动将你带回起点。
* 在下一次迭代中，读取上一轮的 `eval-report.md` 和 `test-plan.md`，分析失败原因，并重新调度 Agent 进行修正。


* **禁止虚假承诺**：严禁为了逃避循环而输出虚假的成功状态。无论经过多少次迭代，必须直到代码真正通过评估标准为止。

## 产出物结构

所有文件将持续更新于 `.claude/generate/{sessionId}/`：

* `plan.md` (开发方案)
* `test-plan.md` (测试方案)
* `exec-result.md` (执行结果)
* `eval-report.md` (包含通过/失败状态的评估报告)