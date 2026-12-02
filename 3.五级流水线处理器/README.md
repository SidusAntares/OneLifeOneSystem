# RV32I 五级流水线处理器

在单周期处理器基础上实现 IF、ID、EX、MEM、WB 五级。段寄存器集中在顶层，控制包括数据前递、WB 到 ID 的同拍旁路、单拍 load-use 停顿，以及 EX 判跳后的 PC 重定向和冲刷。

## Vivado 验证

用 Vivado 2025.2 打开 [pipeline.xpr](pipeline.xpr)，选择 **Run Simulation → Run Behavioral Simulation**。

| 仿真集 | 顶层 | 验证结果 |
| --- | --- | --- |
| `sim_1`（默认） | `tb_pipeline_hazard` | 老师提供的冒险与冲刷专项，第 44 拍通过，load-use 停顿 1 拍。工程自动加载专项波形配置。 |
| `sim_rv32i` | `tb_pipeline_rv32i` | 复用单周期阶段的 37 个课程指令程序和 `simple`，全部通过（38/38）。 |

切换测试时，先关闭当前仿真，再在 **Simulation Sources** 将所需仿真集设为活动仿真集，然后重新启动行为仿真。两套仿真均自动运行至结果。基本指令测试在有效 `EBREAK` 到达 WB 时检查 `a0=0x00c0ffee`。实际输出见 [XSim 验证结果](evidence/xsim-results.txt)。

## 提交文件

- 本目录下的 7 个 `.v` 文件是流水线处理器 RTL。
- `tb/tb_pipeline_rv32i.sv` 是基本指令测试平台。`images/` 包含 38 对原课程指令和数据 HEX，`tools/bin_to_hex.py` 可从课程 BIN 重新生成。
- [冒险专项](tb/pipeline_hazard/README.md) 包含修订后的汇编 `hazard.s`、指令和数据 HEX、带断言的测试平台及波形配置。

以上结果为 Vivado 行为仿真。设计报告可用逐项结果和专项波形说明数据前递、load-use 停顿与跳转冲刷。
