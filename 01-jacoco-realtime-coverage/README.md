## 第一步：下载jacoco包
地址：https://github.com/jacoco/jacoco/releases
下载zip包后解压，我们需要用到lib目录的两个文件：
1. jacocoagent.jar: 挂载到被测服务上的字节码插桩探针
2. jacococli.jar: 用来远程拉取数据并生成报告的命令行工具

## 第二步：打包生成可执行 Jar 包
直接用 java -jar 启动比通过 Maven 传参更稳定，也更贴近测试环境的真实部署方式。在项目根目录执行：
```powershell
.\mvnw package -DskipTests
```
打包完成后，会在 target/ 目录下生成一个类似 spring-petclinic-x.x.x-SNAPSHOT.jar 的文件（同时 target/classes 里也准备好了生成报告所需的 .class 字节码）。

## 第三步：挂载 JaCoCo Agent 启动服务
```powershell
java -javaagent:\你的路径\jacocoagent.jar=includes=org.springframework.samples.petclinic.*,output=tcpserver,port=6300,address=127.0.0.1 -jar target\spring-petclinic-*.jar
```
这里有两个精细化测试的核心参数：
1. includes=org.springframework.samples.petclinic.*：按需插桩。只对业务代码插桩，排除 Spring 框架等三方库，大幅降低 CPU/内存开销。
2. output=tcpserver,port=6300：在本地 6300 端口开启 TCP 服务，允许外部随时在不重启应用的情况下拉取覆盖率数据。

## 第四步：在页面手工操作触发代码执行
浏览器打开 http://localhost:8080，只做极少量的精准操作，方便一会儿对照报告验证：
1. 点击顶部导航栏的 FIND OWNERS。
2. 不填内容，直接点击 Find Owner 按钮。
3. 在列表中随便点进一个宠物主人的详情页。
此时，你经过的每一行 Java 业务代码都已经被内存里的 JaCoCo 探针记录下来了。

## 不停机 Dump 数据并生成 HTML 报告
新开一个终端窗口，执行以下命令
1. 先从 6300 端口实时拉取探针数据，保存为二进制文件 jacoco.exec
```powershell
java -jar \你的路径\jacococli.jar dump --address 127.0.0.1 --port 6300 --destfile jacoco.exec
```
2. 结合编译后的字节码和源码，生成可视化 HTML 报告：
```powershell
java -jar /你的路径/jacococli.jar report jacoco.exec --classfiles target/classes --sourcefiles src/main/java --html jacoco-report
```

## 查看报告
用浏览器打开生成的 jacoco-report/index.html，点进 org.springframework.samples.petclinic.owner -> OwnerController。
在 OwnerController.java 的报告页面里，你会清晰看到代码行被涂上了三种颜色：
绿色：你刚才点击 "FIND OWNERS" 时实际执行到的代码行。
黄色：分支部分覆盖（比如一个 if 语句只走了 true，没走 false）。
红色：完全没执行到的代码（比如新增主人、编辑主人等还没点过的功能）。

如果在 dump 命令后面加上 --reset 参数，拉取完还会自动清空内存记录——这就是下一阶段实现“单条测试用例 ↔ 代码行映射”的底层机制。