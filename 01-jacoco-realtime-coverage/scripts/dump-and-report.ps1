# 拉取实时覆盖率数据：
java -jar C:\github\Fine-Grained-Testing\Tools\jacoco-0.8.16\lib\jacococli.jar dump --address 127.0.0.1 --port 6300 --destfile jacoco.exec

# 生成可视化 HTML 报告：
java -jar C:\github\Fine-Grained-Testing\Tools\jacoco-0.8.16\lib\jacococli.jar report jacoco.exec --classfiles target\classes --sourcefiles src\main\java --html jacoco-report