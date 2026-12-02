# 五级流水线冒险验收

根据老师的 `hardzard.s` 重建测试程序。沿用 CPU 的 ROM、RAM 基址 `0x80000000`，数据首字仍是老师提供的 `99`。修订版使 `LW` 与使用加载值的 `ADD` 紧邻，安排两条相邻生产者验证双路前递，并保留 `x8/s0` 作为测试状态寄存器。

打开 [pipeline.xpr](../../pipeline.xpr)，使用默认的 `sim_1`，点击 **Run Simulation → Run Behavioral Simulation**。工程会选择 `tb_pipeline_hazard`，自动加载两个 HEX 和波形配置，并运行到 `TEST PASS`。波形窗口已加入各级 PC、有效位、前递选择、停顿、冲刷和写回信号，可用 **Zoom Fit** 查看全程。

测试平台按实际 EX 阶段检查前递选择和跳转。它核对一拍 load-use 停顿、两路前递和 x0 保护，并在时钟沿之后检查 PC 和有效位的保持或清空。只有到达有效的 `ok`、较早指令完成写回、`s0=0` 且各检查点确实走到，才会报通过。

如需修改汇编，用 LLVM 按 RV32I 重新生成 `.text`，基址设为 `0x80000000`。从 `llvm-nm -n` 取得新 ELF 的 `ok` 和 `error`，同步更新测试平台的 `OK_PC` 和 `ERROR_PC`。当前符号分别是 `0x80000090` 和 `0x80000094`。
