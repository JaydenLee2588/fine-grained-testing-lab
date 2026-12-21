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
