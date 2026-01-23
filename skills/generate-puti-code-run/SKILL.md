---
name: generate-puti-code-run
description: puti-code项目运行相关skill，如果你想在puti-code项目中运行某些能力，请务必参考该skill
---

## 1.code-graph-app下应用运行方式

在puti-code目录下执行：
```
./gradlew :code-graph-app:run -PmyMain=""
```
- `-PmyMain` 参数指定具体的java类全限定名

### 常用运行类

| 类名 | 说明 |
|------|------|
| `com.puti.code.app.ProjectHandler` | 图谱处理主入口 |
| `com.puti.code.app.query.SimpleNebulaQueryRunner` | nGQL查询工具类，可执行任意查询 |

### SimpleNebulaQueryRunner - nGQL查询工具

支持通过命令行参数传递nGQL查询语句执行，或从文件读取查询语句。

#### 方式1：从文件读取nGQL（推荐）

将查询语句写入文件，直接传入文件路径，避免引号转义问题。

```bash
# 创建查询文件（单行）
echo 'SHOW TAGS' > /tmp/query.ngql

# 执行查询
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner" --args="/tmp/query.ngql"
```

**多行查询示例：**

```bash
# 创建多行查询文件
cat > /tmp/subgraph.ngql << 'EOF'
GET SUBGRAPH WITH PROP 3 STEPS FROM "02c595bef8b791ddc1cd2c90cac505"
OUT calls YIELD VERTICES AS nodes, EDGES AS links
EOF

# 执行查询
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner" --args="/tmp/subgraph.ngql"
```

#### 方式2：直接传入nGQL语句

通过命令行参数传递查询语句（注意引号转义）。

```bash
# 查看所有Tag
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner" --args="\"SHOW TAGS\""

# 查看所有Edge
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner" --args="\"SHOW EDGES\""

# 统计entry_point节点数量
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner" --args="\"MATCH (n:function) WHERE n.function.is_entry_point == true RETURN count(n) AS entry_count\""
```

#### 不传参数 - 显示帮助

```bash
./gradlew :code-graph-app:run -PmyMain="com.puti.code.app.query.SimpleNebulaQueryRunner"
```

#### 引号转义说明（仅方式2需要）

通过命令行传递参数时，由于 Shell 和 Gradle 的多层转义，需要注意：
- 最外层用双引号包围整个命令
- nGQL 语句内的引号需要用 `\"` 转义
- nGQL 语句内嵌套的引号需要用 `\\\"` 转义
- **推荐使用方式1（文件模式）避免复杂的引号转义问题**