# 有限域契约验证

- 实现提交 `5210a57b61e9230ac5b601d5b98703cbaadd83d7`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为管理可信稳定根目录下的本地卷，生成 OCI bind 挂载数组。临时卷独占，只释放同一根目录中的空目录，持久卷须预先存在并允许只读共享。检查实例、目标重叠、读写冲突、重复绑定与清理失败后重试。上限 128 个绑定，调用方维护同一张表并串行执行。未执行系统挂载、容器启动、递归删除、持久化元数据或并发目录替换防护。
- [独立判据及枚举](model.k) 生成 336 个观察值，期望为真的有 56 个，为假的有 280 个。
- 输入边界为两个实例、三个卷、七种目标、两个访问模式、两类生命周期及已有卷的两种模式。检查真实临时目录、幂等、冲突后的原表与清理。另测非空目录、跨根误操作、启动失败回滚及挂载 JSON。未验证内核命名空间和运行时隔离。
- 契约文件 SHA-256 为 `7beb6d55827355fa0a52ed6d72a25dad22b2ee5bbe9ce82f411c5d796c7ff6ce`。

## 结果

```text
states: 671 generated, 336 distinct, 0 left on queue, depth 2
actions (times enabled): Done=335 Evaluate=335
VERDICT: PASS
states: 673 generated, 337 distinct, 0 left on queue, depth 2
actions (times enabled): Done=336 Evaluate=336
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `changed = false; return 0;` 改为 `changed = true; return 0;` 后，第 0 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
