# Lab 01：JaCoCo 实时覆盖率采集

本实验使用 JaCoCo Agent 的 TCP 服务模式，在不重启应用的情况下实时采集业务代码的行覆盖率和分支覆盖率，并生成可视化 HTML 报告。

## 操作步骤

### 1. 下载 JaCoCo

从 [JaCoCo Releases](https://github.com/jacoco/jacoco/releases) 下载 ZIP 压缩包并解压。后续主要使用 `lib` 目录中的两个文件：

| 文件 | 用途 |
| :--- | :--- |
| `jacocoagent.jar` | 挂载到被测服务上的字节码插桩探针 |
| `jacococli.jar` | 拉取覆盖率数据并生成报告的命令行工具 |

### 2. 打包生成可执行 JAR

直接使用 `java -jar` 启动应用，比通过 Maven 传参启动更稳定，也更贴近测试环境的真实部署方式。

在项目根目录执行：

```powershell
.\mvnw package -DskipTests
```

打包完成后：

- 可执行 JAR 位于 `target/` 目录中，文件名类似 `spring-petclinic-x.x.x-SNAPSHOT.jar`
- `target/classes/` 中保存了生成报告所需的 `.class` 字节码

### 3. 挂载 JaCoCo Agent 并启动服务

```powershell
java -javaagent:C:\你的路径\jacocoagent.jar=includes=org.springframework.samples.petclinic.*,output=tcpserver,port=6300,address=127.0.0.1 -jar target\spring-petclinic-*.jar
```

核心参数说明：

| 参数 | 说明 |
| :--- | :--- |
| `includes=org.springframework.samples.petclinic.*` | 只插桩业务代码，排除 Spring 框架及第三方库，降低 CPU 和内存开销 |
| `output=tcpserver,port=6300` | 在本机 `6300` 端口开启 TCP 服务，支持在不重启应用的情况下拉取覆盖率数据 |

### 4. 手工触发目标代码

浏览器打开 <http://localhost:8080>，执行少量精准操作，便于后续对照报告验证：

1. 点击顶部导航栏的 **FIND OWNERS**。
2. 不填写搜索条件，直接点击 **Find Owner**。
3. 在结果列表中点击任意宠物主人的详情页。

此时，经过的 Java 业务代码已由内存中的 JaCoCo 探针记录。

### 5. Dump 数据并生成 HTML 报告

另开一个终端窗口，在项目根目录执行以下命令。

**拉取实时覆盖率数据：**

```powershell
java -jar C:\你的路径\jacococli.jar dump --address 127.0.0.1 --port 6300 --destfile jacoco.exec
```

该命令会从端口 `6300` 拉取探针数据，并保存为二进制文件 `jacoco.exec`。

**生成可视化 HTML 报告：**

```powershell
java -jar C:\你的路径\jacococli.jar report jacoco.exec --classfiles target/classes --sourcefiles src/main/java --html jacoco-report
```

该命令会结合 `.exec` 数据、编译后的字节码和源码，生成 `jacoco-report/` 报告目录。

## 查看报告

使用浏览器打开 `jacoco-report/index.html`，依次进入：

```text
org.springframework.samples.petclinic.owner
  - OwnerController
```

在 `OwnerController.java` 的报告页面中，代码行按覆盖状态显示为三种颜色：

| 颜色 | 含义 |
| :--- | :--- |
| 绿色 | 已执行，例如已触发的 `FIND OWNERS` 查询逻辑 |
| 黄色 | 分支部分覆盖，例如 `if` 分支只走了 `true`，未走 `false` |
| 红色 | 未执行，例如新增主人、编辑主人等尚未触发的功能 |

## 清空已采集的覆盖率

在 `dump` 命令中增加 `--reset` 参数：

```powershell
java -jar C:\你的路径\jacococli.jar dump --address 127.0.0.1 --port 6300 --destfile jacoco.exec --reset
```

拉取数据后，Agent 会自动清空内存中的记录。这为下一阶段实现“单条测试用例 ↔ 代码行映射”提供了基础。

# 需要了解的概念

这一章需要了解的概念

## 动态字节码插桩

我们没有修改一行代码，Jacoco却知道点了哪些按钮，走了哪些if分支，这背后的核心技术就是Java agent + 字节码插桩。

### 底层原理

启动命令里 -javaagent:jacocoagent.jar 利用了JVM的instrumentation机制。当jvm加载class文件到内存时，Jacoco会拦截字节码，在每个逻辑块插入探针。本质上就是就是在类里添加了boolean[]数组，代码执行到哪里，对应的数组位置就被标记为true

#### 两种插桩模式对比

| 模式 | 含义场景 |
| :--- | :--- |
| on-the-fly（运行时插桩，本步使用） | 在类加载时动态修改内存中的字节码，对磁盘的jar零侵入，最适合测试环境 |
| Offline（离线插桩） | 在打包编译期直接修改 .class 文件。适用于无法挂载 -javaagent 的特殊场景（如 Android 应用或某些受限容器） |

## 按需插桩和性能开销控制

启动命令中我们特意加了 includes=org.springframework.samples.petclinic.*，这在工程落地中非常关键。

### 为什么不能全量插桩

一个 Spring Boot 应用启动时会加载成千上万个类（Spring 框架、Tomcat、Hibernate、JDK 自身类等）。如果不限制范围，所有类都被插上探针，会导致应用启动极慢、内存占用飙升、接口 RT（响应时间）变长。

### 工程底线

精准测试工具必须做到“低侵入、低开销”（通常要求 CPU/内存额外开销控制在 5%~10% 以内），因此只对业务包路径插桩是基本规范。

## 不停机实时采集模式（tcpserver 与 --reset）

JaCoCo 默认的输出模式是 output=file，它要求 JVM 进程正常退出（Shutdown） 时才会把内存里的探针数据写入磁盘。但在真实的测试环境里，后端服务是常驻运行的，不可能每测完一个功能就重启一次服务。

### output=tcpserver 模式

探针数据一直保存在应用内存中，同时在指定端口（如 6300）开启一个 TCP 监听。测试人员或自动化平台随时可以通过 jacococli dump 远程拉取快照，实现零重启、实时采集。

### --reset 参数的战略意义

在 dump 时加上 --reset，会在拉取数据后瞬间把内存里的 boolean[] 数组全部清零。这就是后续 Lab 04 实现“单条测试用例 ↔ 触发的代码行”精准染色映射的底层开关。

## 覆盖率报告还原的“三要素”与强一致性约束

生成报告时，命令同时传入了三个路径：jacoco.exec、--classfiles target/classes、--sourcefiles src/main/java。理解它们各自的分工，能帮你避开未来 90% 的覆盖率排查坑：

| 文件/目录	| 作用	| 缺少它的后果 |
| :--- | :--- | :--- |
| jacoco.exec	| 存储极简的二进制探针命中记录（类 ID + boolean[] 数组） |	没有运行时执行数据，无法生成报告 |
| --classfiles	| 提供编译后的 .class 字节码，用来把探针还原成具体的指令、分支和方法	| 直接报错无法解析 |
| --sourcefiles	| 提供 .java 源码，仅用于 HTML 报告里的代码行红绿高亮渲染	| 仍能算出覆盖率百分比，但点进方法看不到源码 |

### 高频踩坑点（ClassId 校验）

JaCoCo 通过对 .class 文件计算 CRC64 哈希值（ClassId） 来匹配 .exec 中的记录。如果你运行的是旧 Jar 包，却在本地改了代码重新编译了 target/classes，两者的 ClassId 对不上，JaCoCo 会直接忽略该类的覆盖数据，导致报告里该类覆盖率莫名其妙变成 0%。

## 覆盖率报告核心指标解读

结合刚才跑出来的 OwnerController 报告数据（指令覆盖率 58%、分支覆盖率 35%，以及 processFindForm 的分支覆盖率 41%），需要分清报告里 4 个最核心的指标

### Instructions（字节码指令覆盖率）

最细粒度。它不依赖代码书写格式（即使研发把 5 句代码挤在同一行，也能准确衡量），是 JaCoCo 最核心的客观指标。

## Branches（分支覆盖率）

衡量 if/else、switch、三元运算符的真/假路径是否都走到了。在精细化测试中，分支覆盖率比行覆盖率更有价值——比如 processFindForm 指令走了 53%，但分支只走了 41%，直接暴露了“查无此人”或“精确命中唯一结果”等异常/边界分支漏测。

## Lines（行覆盖率）

最符合人类直觉，但在视觉上有三种颜色：全执行（绿）、部分指令执行（黄，常见于一行里包含三元表达式或短路逻辑 &&）、未执行（红）。

## Cxty（圈复杂度，Cyclomatic Complexity）

衡量一个方法内部独立执行路径的数量。它直接告诉你：想要把这个方法的所有分支测全，理论上至少需要设计几条测试用例。圈复杂度越高的方法（比如报告里的 processFindForm 圈复杂度为 7），代码越容易藏 Bug，也是精细化测试最需要重点盯防的高风险区域。