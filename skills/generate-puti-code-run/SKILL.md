---
name: generate-puti-code-run
description: puti-code项目运行相关skill
---

1.code-graph-app下应用运行方式
在puti-code目录下
```
./gradlew :code-graph-app:run -PmyMain=""
```
-PmyMain中是具体的java类，如com.puti.code.app.ProjectHandler