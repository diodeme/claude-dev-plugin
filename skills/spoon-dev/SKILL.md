---
name: spoon-dev
description: 需要使用Spoon解析和分析Java源代码。用于代码分析、重构、自动转换、架构检查等场景。
---

# Spoon Java源代码解析开发指南

Spoon是一个强大的Java代码分析和转换框架,可以将Java源代码解析为抽象语法树(AST),并提供丰富的API进行代码查询、匹配和转换。

## 1. 快速开始

### Maven依赖

```xml
<dependency>
    <groupId>fr.inria.gforge.spoon</groupId>
    <artifactId>spoon-core</artifactId>
    <version>11.2.1</version>
</dependency>
```

### Gradle

```groovy
compile 'fr.inria.gforge.spoon:spoon-core:11.2.1'
```

---

## 2. 解析Java源代码

### 2.1 使用Launcher解析代码

**方式一: 解析代码片段**

```java
// 解析单个类
CtClass l = Launcher.parseClass(
    "class A { void m() { System.out.println(\"yeah\");} }"
);

// 解析方法
CtMethod<?> m = Launcher.parseMethod(
    "void test() { return 1; }"
);

// 解析代码块
CtBlock<?> b = Launcher.parseBody("{ int x = 1; }");
```

**方式二: 完整配置解析项目**

```java
Launcher launcher = new Launcher();
launcher.addInputResource("<path_to_source>");  // 目录或文件
launcher.getEnvironment().setComplianceLevel(17);  // Java版本
launcher.buildModel();
CtModel model = launcher.getModel();

// 获取解析结果
CtPackage rootPackage = model.getRootPackage();
```

### 2.2 Maven项目解析

```java
MavenLauncher launcher = new MavenLauncher(
    "<path_to_maven_project>",  // Maven项目路径
    MavenLauncher.SOURCE_TYPE.APP_SOURCE  // APP_SOURCE, TEST_SOURCE, ALL_SOURCE
);
launcher.buildModel();
CtModel model = launcher.getModel();
```

### 2.3 JAR文件解析

```java
JarLauncher launcher = new JarLauncher(
    "<path_to_jar>",
    "<path_to_output_src_dir>",  // 输出反编译源码目录
    "<path_to_pom>"              // pom文件路径
);
launcher.buildModel();
```

### 2.4 类路径配置

```java
launcher.getEnvironment().setSourceClasspath("<classpath>");

// 无类路径模式(用于独立代码分析)
launcher.getEnvironment().setNoClasspath(true);

// 自定义类加载器
launcher.getEnvironment().setInputClassloader(customClassloader);
```

---

## 3. 代码查询与过滤

### 3.1 使用Filter查找元素

**TypeFilter - 按类型查找**

```java
// 获取所有赋值语句
List<CtAssignment> assignments = methodBody.getElements(
    new TypeFilter(CtAssignment.class)
);

// 获取所有方法
List<CtMethod> methods = rootPackage.getElements(
    new TypeFilter(CtMethod.class)
);
```

**AnnotationFilter - 按注解查找**

```java
// 获取所有被Deprecated注解的类
List<CtType> deprecatedClasses = rootPackage.getElements(
    new AnnotationFilter(Deprecated.class)
);
```

**自定义Filter**

```java
// 使用AbstractFilter
List<CtField> publicFields = rootPackage.filterChildren(
    new AbstractFilter<CtField>(CtField.class) {
        @Override
        public boolean matches(CtField field) {
            return field.getModifiers().contains(ModifierKind.PUBLIC);
        }
    }
).list();

// Java 8 Lambda写法
List<CtField> publicFields = rootPackage.filterChildren(
    (CtField field) -> field.getModifiers().contains(ModifierKind.PUBLIC)
).list();
```

### 3.2 CtPath路径导航

类似XPath的路径语法,可精确定位AST元素。

**基本语法**

```java
// 从字符串创建路径
CtPath path = new CtPathStringBuilder()
    .fromString(".spoon.test.path.testclasses.Foo.foo#body#statement[index=0]");
List<CtElement> results = path.evaluateOn(root);

// 从元素获取路径
CtPath path = anElement.getPath();

// 链式构建路径
CtPath p = new CtPathBuilder()
    .recursiveWildcard()  // 匹配任意子项
    .name("toto")
    .role(CtPathRole.DEFAULT_VALUE)
    .build();
```

**路径语法元素**

| 语法 | 说明 |
|------|------|
| `.<name>` | 按名称访问子元素 |
| `#<role>` | 按角色访问所有子项 |
| `name=<somename>` | 按名称过滤 |
| `signature=<somesignature>` | 按方法/构造函数签名过滤 |
| `index=<idx>` | 列表索引(从0开始) |

---

## 4. 模式匹配

### 4.1 Pattern API

基于AST的模式匹配,支持参数化匹配。

```java
Factory spoonFactory = ...
Pattern pattern = PatternBuilder.create(
    mainClass.getMethodsByName("m1").get(0).getBody().clone()
).configurePatternParameters().build();

// 搜索所有匹配
pattern.forEachMatch(spoonFactory.getRootPackage(), (Match match) -> {
    Map<String, Object> parameters = match.getParametersAsMap();
    CtMethod<?> matchingMethod = match.getMatchingElement(CtMethod.class);
});
```

**配置模式参数**

```java
Pattern t = PatternBuilder.create(elem)
    .configureParameters(pb ->
        pb.parameter("firstParamName").bySimpleName("stmt")
          .parameter("lastParamName").byVariable("_x_")
    )
    .build();
```

**参数配置方法**

| 方法 | 说明 |
|------|------|
| `byType()` | 按类型匹配引用 |
| `byVariable()` | 按变量匹配读写引用 |
| `byInvocation()` | 按方法调用匹配 |
| `byFilter()` | 自定义过滤器 |
| `byString()` | 按字符串属性值匹配 |
| `byNamedElement()` | 按命名元素匹配 |

### 4.2 TemplateMatcher

声明式模板匹配。

```java
// 定义模板参数
public TemplateParameter<Collection<?>> _col_;

// 编写匹配方法
public void matcher1() {
    if (_col_.S().size() > 10)
        throw new IndexOutOfBoundsException();
}

// 应用匹配
CtClass<?> templateKlass = factory.Class().get(CheckBoundMatcher.class);
CtIf templateRoot = (CtIf) templateKlass.getElements(
    new NameFilter("matcher1")).get(0);
TemplateMatcher matcher = new TemplateMatcher(templateRoot);

// 查找匹配
for (CtElement elem : matcher.find(aPackage)) { ... }

// 或作为filter使用
aPackage.filterChildren(matcher).forEach(elem -> { ... });
```

---

## 5. 代码转换

### 5.1 使用Processor转换

**基本Processor结构**

```java
public class MyProcessor extends AbstractProcessor<CtClass<?>> {
    @Override
    public void process(CtClass<?> ctClass) {
        // 转换逻辑
    }
}

// 运行Processor
launcher.addProcessor(new MyProcessor());
launcher.buildModel();
```

**完整转换示例**

```java
public class AddFieldProcessor extends AbstractProcessor<CtClass<?>> {
    @Override
    public void process(CtClass<?> ctClass) {
        Factory factory = getFactory();

        // 创建字段类型引用
        CtTypeReference<List<Date>> listRef =
            factory.Code().createCtTypeReference(new TypeToken<List<Date>>(){});

        // 创建字段
        CtField<List<Date>> field = factory.Core().createField();
        field.setSimpleName("dates");
        field.setType(listRef);
        field.addModifier(ModifierKind.PRIVATE);

        // 添加到类
        ctClass.addField(field);
    }
}
```

### 5.2 使用工厂创建AST元素

```java
Factory factory = launcher.getFactory();

// 创建类
CtClass newClass = factory.Core().createClass();
newClass.setSimpleName("Tacos");

// 创建方法
CtMethod<?> method = factory.Core().createMethod();
method.setSimpleName("myMethod");

// 创建参数
CtParameter<String> param = factory.Core().createParameter();
param.setType(factory.Code().createCtTypeReference(String.class));
param.setSimpleName("arg");

// 创建语句
CtCodeSnippetStatement statement =
    factory.Code().createCodeSnippetStatement("System.out.println(\"test\")");
```

### 5.3 注解处理器

```java
class NotNullProcessor extends AbstractAnnotationProcessor<NotNull, CtParameter> {
    @Override
    public void process(NotNull anno, CtParameter param) {
        CtMethod<?> method = param.getParent(CtMethod.class);
        CtBlock<?> body = method.getBlock();

        // 插入null检查
        CtAssert<?> assertion = constructAssertion(param.getSimpleName());
        body.insertBegin(assertion);
    }

    @Override
    public String getProcessedAnnotationTypes() {
        return NotNull.class.getName();
    }
}
```

---

## 6. 模板系统

### 6.1 定义模板

```java
public class CheckBoundTemplate extends StatementTemplate {
    TemplateParameter<Collection<?>> _col_;

    @Override
    public CtStatement statement() {
        if (_col_.S().size() > 10)
            throw new OutOfBoundException();
        return null;
    }
}
```

### 6.2 使用@Parameter注解

```java
public class MyTemplate extends ExpressionTemplate {
    @Parameter
    CtInvocation invocation;

    @Parameter
    String methodName;

    @Override
    public CtExpression<?> expression() {
        return invocation;
    }
}
```

### 6.3 应用模板

```java
Template t = new CheckBoundTemplate();
t._col_ = createVariableAccess(method.getParameters().get(0));
CtStatement injectedCode = t.apply();
method.getBody().insertBegin(injectedCode);
```

### 6.4 模板类型

| 模板类型 | 返回类型 | 方法名 |
|---------|---------|--------|
| StatementTemplate | CtStatement | `statement()` |
| BlockTemplate | CtBlock | `block()` |
| ExpressionTemplate | CtExpression | `expression()` |
| ExtensionTemplate | 完整类 | 注入方法和字段 |

---

## 7. 语义修补(SmPL)

用于声明式的代码转换。

```bash
# 安装
git clone -b smpl https://github.com/INRIA/spoon.git
cd spoon/spoon-smpl && mvn package
```

**SmPL补丁示例**

```
@@
type T;
identifier ret;
constant C;
@@
- T ret = C;
... when != ret
- return ret;
+ return C;
```

**应用补丁**

```bash
./tools/smplcli.sh --smpl-file patch.smpl --java-file Program.java
```

**元变量类型**

| 元变量 | 绑定类型 | 声明 |
|--------|---------|------|
| Constant | CtLiteral | `@@ constant C; @@` |
| Expression | CtExpression | `@@ expression E; @@` |
| Identifier | CtVariableReference | `@@ identifier x; @@` |
| Type | CtTypeReference | `@@ type T; @@` |

---

## 8. 测试转换

### 8.1 使用Assert断言

```java
// 文件断言
Assert.assertThat(new File("actual.java"))
    .isEqualTo(new File("expected.java"));

// 带Processor的断言
assertThat('Foo.java')
    .withProcessor(new AProcessor())
    .isEqualTo('FooTransformed.java');
```

### 8.2 完整测试示例

```java
class RenameFieldProcessor extends AbstractProcessor<CtField<?>> {
    @Override
    public void process(CtField<?> element) {
        element.setSimpleName("j");
    }
}

final SpoonAPI spoon = new Launcher();
spoon.addInputResource("path/of/my/file/Foo.java");
spoon.run();

final CtType<Foo> type = spoon.getFactory().Type().get(Foo.class);
assertThat(type.getField("i"))
    .withProcessor(new RenameFieldProcessor())
    .isEqualTo("public int j;");
```

---

## 9. 常用API速查

### 9.1 获取元素

```java
// 按名称获取
CtMethod<?> method = type.getMethod("methodName");
CtField<?> field = type.getField("fieldName");
CtParameter<?> param = method.getParameter("paramName");

// 获取所有方法/字段
List<CtMethod<?>> methods = type.getMethods();
List<CtField<?>> fields = type.getAllFields();

// 获取父元素
CtClass<?> parent = element.getParent(CtClass.class);
```

### 9.2 遍历元素

```java
// 深度优先遍历
element.filterChildren(new TypeFilter<>(CtMethod.class))
    .forEach(m -> { ... });

// 广度优先遍历
new CtBFSIterator<>(element).forEach(e -> { ... });
```

### 9.3 修改元素

```java
// 重命名
element.setSimpleName("newName");

// 修改类型
element.setType(factory.Code().createCtTypeReference(Integer.class));

// 添加修饰符
element.addModifier(ModifierKind.FINAL);

// 添加注解
element.addAnnotation(factory.Core().createAnnotation());
```

---

## 10. 最佳实践

1. **使用Processor进行批量转换** - 比直接操作AST更安全
2. **优先使用Filter而非手动遍历** - 性能更好,代码更简洁
3. **使用Pattern进行复杂匹配** - 支持参数化和复用
4. **编写测试验证转换** - 使用Assert类确保转换正确
5. **注意类路径配置** - 正确的类路径对类型解析至关重要
6. **使用NoClasspath模式处理隔离代码** - 当不需要依赖分析时
