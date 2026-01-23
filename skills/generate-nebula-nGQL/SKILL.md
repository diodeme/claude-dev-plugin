---
name: generate-nebula-nGQL
description: 整合了 **NebulaGraph nGQL** 核心概念、基础语法、以及 `MATCH` 和 `GET SUBGRAPH` 深度用法的完整skill，如果你想生成nGQL，请你务必参考该skill
---

# NebulaGraph nGQL 权威开发指南

## 1. 语言概览 (Overview)

* **定义**: nGQL 是 NebulaGraph 数据库使用的声明式图查询语言。
* **设计哲学**: 类 SQL (SQL-like)，并在查询层面兼容 openCypher。
* **核心特性**: **强 Schema (Strong Schema)**。与 Neo4j 等弱 Schema 数据库不同，nGQL 在插入数据前，**必须**先定义图空间 (Space)、点类型 (Tag) 和边类型 (Edge Type)。
* **操作分类**:
* **DQL (查询)**: 支持 `MATCH` (模式匹配), `GO` (原生遍历), `GET SUBGRAPH` (子图), `LOOKUP` (索引查找).
* **DML (操作)**: **不支持** Cypher 的 `CREATE/MERGE`。必须使用 `INSERT VERTEX`, `INSERT EDGE`, `UPDATE`, `DELETE`.
* **DDL (定义)**: `CREATE SPACE`, `CREATE TAG`, `CREATE EDGE`.



---

## 2. 核心语法规则 (Syntax Rules for AI)

**⚠️ AI 生成 nGQL 时必须严格遵守以下规则：**

| 规则维度 | 关键约束 | 示例/备注 |
| --- | --- | --- |
| **相等判断** | 必须使用 `==` | `WHERE v.age == 18` (禁止使用 `=`) |
| **Schema 引用** | 属性访问建议带上 Tag | `v.player.name` (优于 `v.name`，避免多 Tag 歧义) |
| **VID 类型** | 严格区分整数和字符串 | Space 定义为 `FIXED_STRING(32)` 时，ID 必须加引号 `"100"` |
| **空值处理** | 使用 `IS NULL` 或 `IS NOT NULL` | 不能使用 `== NULL` |
| **语句换行** | 字符串内换行需转义 | `\` + 换行符 |
| **索引依赖** | `MATCH` 查询通常依赖索引 | 若未建立索引，查询可能会报错或极慢 |

---

## 3. 数据定义与操作 (DDL & DML)

### 3.1 定义 Schema

在使用图之前，必须定义结构。

```ngql
-- 1. 创建空间 (指定 VID 类型为字符串)
CREATE SPACE IF NOT EXISTS my_graph (partition_num=10, replica_factor=1, vid_type=FIXED_STRING(32));
USE my_graph;

-- 2. 创建点类型 (Tag)
CREATE TAG IF NOT EXISTS player(name string, age int);

-- 3. 创建边类型 (Edge Type)
CREATE EDGE IF NOT EXISTS follow(degree int);

```

### 3.2 插入数据 (Insert)

**注意**: 不要使用 `CREATE (n:player...)`，那是 Cypher 语法。

```ngql
-- 插入点
INSERT VERTEX player(name, age) VALUES "player100": ("Tim", 28);

-- 插入边 (支持 Rank 用于区分多条同类边)
INSERT EDGE follow(degree) VALUES "player100" -> "player101" @1: (95);

```

---

## 4. 数据查询详解 (DQL)

### 4.1 MATCH：图模式匹配 (Pattern Matching)

**场景**: 查找特定的关系链路、多跳路径或复杂条件筛选。兼容 openCypher 风格。

#### 语法结构

```ngql
MATCH <pattern> 
[WHERE <condition>]
[RETURN <output>]

```

#### 常见用法

> 注意：新版 Nebula 规范要求在 WHERE 子句中对属性引用必须加上类型前缀 如：n.function.is_entry_point

* **基础匹配**:
```ngql
-- 查找名为 "Tim" 的 player 关注的人
MATCH (v:player{name: "Tim"}) -[e:follow]-> (v2)
RETURN v.player.name, v2.player.name;

```


* **路径引用 (Path)**:
```ngql
-- 查找 1 到 3 跳的路径，并将整条路径赋值给 p
MATCH p = (v:player{name: "Tim"}) -[*1..3]-> (v2)
RETURN p;

```


* **多模式关联 (Comma Separated)**:
```ngql
-- 查找共同关注：v1 和 v3 都关注 v2
MATCH (v1:player) -[:follow]-> (v2), 
      (v3:player) -[:follow]-> (v2)
WHERE v1.player.name == "Tim"
RETURN v3.player.name;

```


* **OPTIONAL MATCH**:
类似于 SQL 的 Left Join，如果匹配不到不丢弃左侧数据，而是补 NULL。
```ngql
MATCH (v:player {name: "Tim"})
OPTIONAL MATCH (v) -[e:follow]-> (v2)
RETURN v.player.name, v2.player.name;

```



---

### 4.2 GET SUBGRAPH：获取连通子图

**场景**: 从某个点出发，获取其周围的拓扑结构（点和边）。通常用于可视化渲染或全量导出某节点邻域。

#### 语法结构

```ngql
GET SUBGRAPH [WITH PROP] <N> STEPS 
FROM <vid_list> 
[IN|OUT|BOTH <edge_types>] 
[WHERE <condition>]
YIELD VERTICES AS <alias>, EDGES AS <alias>

```

#### 关键参数

* **WITH PROP**: 如果不加此关键词，返回的点边只包含 ID，不包含属性（name, age 等）。
* **N STEPS**: 跳数（深度）。
* **YIELD**: 必须显式指定点和边的别名。

#### 常见用法

* **获取带属性的 2 跳子图**:
```ngql
GET SUBGRAPH WITH PROP 2 STEPS FROM "player100" 
YIELD VERTICES AS nodes, EDGES AS links;

```


* **按边类型和方向过滤**:
```ngql
-- 仅沿着 'follow' 边的出边方向游走
GET SUBGRAPH 1 STEPS FROM "player100" OUT follow
YIELD VERTICES AS nodes, EDGES AS relationships;

```



---

### 4.3 GO：原生遍历 (简要补充)

**场景**: 高性能的一跳或多跳遍历，只关心终点或特定属性，不关心完整路径。性能通常优于 MATCH。

```ngql
-- 从 player100 出发，沿着 follow 边走 2 步，返回终点的名字
GO 2 STEPS FROM "player100" OVER follow 
YIELD $$.player.name;

```

---

## 5. 决策矩阵：我该用哪个？

| 需求场景 | 推荐语句 | 理由 |
| --- | --- | --- |
| **"查找 A 和 B 之间的最短路径"** | `FIND SHORTEST PATH` | 专用算法，最高效。 |
| **"查找所有由于 A 导致 B，且属性满足 C 的链路"** | `MATCH` | 声明式语法描述复杂逻辑最清晰。 |
| **"给我展示节点 A 周围 3 层的所有关系网"** | `GET SUBGRAPH` | 直接返回去重后的点集和边集，适合前端渲染。 |
| **"统计节点 A 的粉丝数量 (1跳邻居)"** | `GO` | 遍历性能最高，语法简洁。 |
| **"根据属性 'name' 查找节点 ID"** | `LOOKUP` | 基于索引的查找 (必须先建索引)。 |

---

## 6. AI 生成注意事项 (Anti-Patterns)

**🚫 绝对禁止 (Hard Failures):**

1. **禁止使用** `CREATE (n:Person {name: "Jim"})` 插入数据。nGQL 不支持此 Cypher 语法。
2. **禁止使用** `=` 进行 `WHERE` 条件判断。必须转换为 `==`。
3. **禁止忽略 Schema**。不要假设属性可以直接读取，必须知道 Tag 名称（如 `v.Tag.prop`）。

**✅ 推荐模式 (Recommended):**

1. **生成前确认 Schema**: 总是假设 Prompt 中提供了 Space, Tag, Edge 的定义。
2. **默认使用 MATCH**: 对于非性能敏感的通用查询，`MATCH` 具有最好的语义可读性。
3. **大图数据导出**: 如果用户意图是“导出数据”或“可视化”，优先选择 `GET SUBGRAPH`。