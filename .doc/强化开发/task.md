下面是一个claude code插件的设计
agent挂载的skill你可以先不关注，我后续补充
注意claude-dev-plugin中已经有一些现成的command，请不要关注他们，这次的生成是完全独立的

1. skill入口
新建generate skill

输入：需求、评估条件

核心控制 ：

接收输入。

更新文件 (.session)：每次启动 generate skill，在 session 中更新一个 ID，并表示为 latest。

调度下方 5 个 Agent。

2. 智能体 (Agent) 工作流

Plan Agent (规划)

动作：挂载规范 skill，根据需求输出方案。

产出文件：{sessionId}/plan.md

Dev Agent (开发)

动作：挂载规范 skill，实现代码，读取 eval 结果获取反馈。

Test-Plan Agent (测试规划)

动作 A (图谱 skill)：根据图谱仓库特点，和评估条件生成测试方案（主要是根据选择多个节点）。

动作 B (说明书 skill)：根据需求生成测试方案。

产出文件：{sessionId}/test-plan.md

Exec Agent (执行)

动作 A (图谱 skill)：如何运行代码，生成一个图谱。

动作 B (说明书 skill)：如何运行代码，生成某流程说明书。

Eval Agent (评估)

动作 A (图谱 skill)：根据方案和评估条件进行评估。

动作 B (说明书 skill)：根据方案和评估条件进行评估。

产出文件：${sessionId}/eval-report.md