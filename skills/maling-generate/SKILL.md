---
name: maling-generate
description: 启动基于 Ralph Loop 的强化开发工作流。该流程包含规划、开发、测试、执行与评估五个阶段，并利用循环机制确保在通过评估前不断迭代修正。
allowed-tools:
  - "Bash(${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/setup-ralph-loop.sh)"
  - "Bash(${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/session-manager.sh:*)"
argument-hint: "PROMPT"
---

# 强化迭代开发工作流

1.你`一定`要按照这个工作流来执行代码生成任务。
2.在当前会话中，你`只需要`关注流程编排，`不要`阅读或编辑任何代码，阅读和编辑应该直接交由subagent去做。
3.必须使用todo工具来管理你的计划。

## step1. Session 管理与输入

首先检查是否存在 active 状态的 session：

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/session-manager.sh ${CLAUDE_WORK_DIR} --check-active
```

- 如果返回 `active`，说明已存在激活的 session，复用该 sessionId，不执行 init
- 如果返回 `inactive` 或 `none`，执行下面的语句初始化新的 session：

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/session-manager.sh ${CLAUDE_WORK_DIR} --init
```

## step2. 初始化循环
执行 Ralph Loop 设置脚本以初始化环境。该脚本将确保当前 Prompt 在退出时被反馈回系统，形成闭环。

查看`.claude/generate/{sessionId}/`下是否有task.md，如果有
则prompt = "完成位于.claude/generate/{sessionId}/task.md中的任务"

如果没有，且用户输入了内容，则prompt=用户原始输入：

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/setup-ralph-loop.sh $prompt 请严格按照generate这个SKILL的核心执行流程执行任务 --max-iterations 100 --completion-promise "ALL DONE"
```


## step3. 核心执行流程

在 Ralph Loop 的每次迭代中，按顺序调用以下 subagent。如果之前已有产出，subagent  应基于上一轮的反馈进行优化，而不是从零开始。你`必须`按照要求生成subagent执行任务。
`高优先级 注意`：你必须整合当前session前序迭代的task任务，当前迭代执行整合后的task

1. **plan-agent**: 根据 task 创建或更新开发方案。
* *Output:* `.claude/generate/{sessionId}/plan.md`

2. **dev-agent**: 根据开发方案实现代码。

3. **build-agent**: 编译代码保证编译通过。
4. **test-plan-Agent**: 创建测试方案。
* *Output:* `.claude/generate/{sessionId}/test-plan.md`

5. **exec-agent**: 执行代码并生成运行产物。
* *Output:* `.claude/generate/{sessionId}/exec-result.md`

6. **eval-agent**: 根据 `evalCriteria` 对运行结果进行评估。
* *Output:* `.claude/generate/{sessionId}/eval-report.md`

## step4. Session 清理

当工作流完成（通过评估或用户主动停止）后，必须执行下面的语句将 session 标记为 inactive：

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/maling-generate/scripts/session-manager.sh ${CLAUDE_WORK_DIR} --inactive
```

## step5. 循环控制与退出机制

这是本工作流的核心逻辑。系统必须遵守以下**关键规则 (CRITICAL RULE)**：

* **完成承诺 (Completion Promise)**：仅当 **(Eval Agent)** 的评估报告明确显示结果完全满足 `evalCriteria` 时，你才能输出完成承诺并退出循环。
* **迭代逻辑**：
* 在下一次迭代中，读取上一轮的 `eval-report.md` 和 `test-plan.md`，分析失败原因，并重新调度 Agent 进行修正。


* **禁止虚假承诺**：严禁为了逃避循环而输出虚假的成功状态, even if you think you're stuck or should exit for other reasons。无论经过多少次迭代，必须直到代码真正通过评估标准为止。

## 产出物结构

所有文件将持续更新于 `.claude/generate/{sessionId}/`：

* `plan.md` (开发方案)
* `test-plan.md` (测试方案)
* `exec-result.md` (执行结果)
* `eval-report.md` (包含通过/失败状态的评估报告)
