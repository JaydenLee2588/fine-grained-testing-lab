# Fine-Grained Testing Lab（精细化/精准测试工程实战）

本项目记录从零构建 Java 精细化测试体系的完整工程实践，涵盖动态字节码插桩、增量代码覆盖率门禁、AST 静态调用链分析、用例-代码精准映射（CIA）及微服务流量录制回放。

## 实战路线与进度

所有实验基于 Spring 官方 PetClinic 业务域（单体 → REST API → 微服务），聚焦测试技术本身而非业务切换：

| 阶段 | 核心主题 | 被测架构 | 关键技术栈 | 状态 |
| :--- | :--- | :--- | :--- | :--- |
| **Lab 01** | 动态插桩与实时覆盖率采集 | Spring Boot 单体 | JaCoCo Agent (`tcpserver`), CLI Dump | ✅ 已完成 |
| **Lab 02** | 增量代码覆盖率与质量门禁 | Spring Boot 单体 | Git Diff, `diff-cover`, GitHub Actions | 🚧 进行中 |
| **Lab 03** | 静态调用链分析（Call Graph） | Spring Boot 单体 | AST, JavaParser | ⏳ 待开始 |
| **Lab 04** | 用例级染色映射与精准推荐 | Pure REST API | Pytest/RestAssured, CaseID 染色, CIA | ⏳ 待开始 |
| **Lab 05** | 微服务跨链追踪与流量回放 | Spring Cloud 微服务 | Tracing, JVM-Sandbox-Repeater | ⏳ 待开始 |

## 环境与被测项目准备

本项目不包含被测系统源码，复现时请先在根目录克隆对应项目：
* 单体应用：`git clone https://github.com/spring-projects/spring-petclinic.git`
* REST 服务：`git clone https://github.com/spring-petclinic/spring-petclinic-rest.git`
* 微服务架构：`git clone https://github.com/spring-petclinic/spring-petclinic-microservices.git`

## 阶段成果速览

### Lab 01：无重启实时覆盖率采集
* **解决痛点**：打破黑盒测试盲区，在不重启测试环境服务的前提下，实时观测手工测试触达的代码行与分支。
* **实战效果**：对 `spring-petclinic` 挂载 JaCoCo Agent，手工操作查询流程后实时 Dump 报告。通过报告直观定位到 `OwnerController` 指令覆盖率 58%、分支覆盖率 35%，并精准识别出 `processFindForm` 中的未覆盖异常分支及未触达的表单提交逻辑。
* **详细记录**：见 [01-jacoco-realtime-coverage/README.md](./01-jacoco-realtime-coverage/README.md)



## 致谢
本实战项目是由Gemini辅助指导我完成，感谢Gemini。