# k-container-volumes

K0971 · 卷生命周期管理 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

管理可信稳定根目录下的本地卷，生成 OCI bind 挂载数组。临时卷独占，只释放同一根目录中的空目录，持久卷须预先存在并允许只读共享。检查实例、目标重叠、读写冲突、重复绑定与清理失败后重试。上限 128 个绑定，调用方维护同一张表并串行执行。未执行系统挂载、容器启动、递归删除、持久化元数据或并发目录替换防护。

## 使用与验证

在消费项目运行 `k add kense-labs/k-container-volumes` 和 `k lock`，然后在源码中使用 `import container_volumes;`。

[实现](container_volumes.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

两个实例、三个卷、七种目标、两个访问模式、两类生命周期及已有卷的两种模式。检查真实临时目录、幂等、冲突后的原表与清理。另测非空目录、跨根误操作、启动失败回滚及挂载 JSON。未验证内核命名空间和运行时隔离。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
