# RV32I 单周期处理器

已通过课程提供的 37 项指令测试与 `simple`，共 38 个程序。参见 [Vivado 行为仿真日志](evidence/simulate.log)。

## 直接在 Vivado 验证

1. 用 Vivado 2025.2 打开本目录的 `rv32i.xpr`。若从 GitHub 下载，先完整解压并保留目录结构；无需运行启动脚本，也不需要安装 Python。
2. 点击 **Run Simulation → Run Behavioral Simulation**。仿真顶层已设为 `tb_rv32i`，默认自动执行 38 个程序并结束；如果暂停在中途，点 **Run All**。
3. 在 Tcl Console 查看逐项 `[PASS]` 和最终 `RV32I SUMMARY: 38/38 PASS`。在 Wave 窗口用 **Zoom Fit** 查看完整波形；观察 `test_index`、`test_done`、`test_pass`、`a0`、`pc`、`inst`、`alu_result`、`writeback`。`test_index` 从 0 起，对应 testbench 中的 `TESTS` 顺序；`gp` 是 x3，可辅助定位程序内部测试编号。

要单独演示一项，把 `tb/tb_rv32i.sv` 的 `TEST_NAME = "all"` 改成 `"lw"`、`"jalr"` 等，保存后关闭并重新启动行为仿真。单项通过显示 `1/1 PASS`。此处验证的是 RTL 功能，不需要点 Run Synthesis，也不需要连接板卡。

## 目录与文件

- `rv32i.xpr`：已配置 RTL、SystemVerilog 文件类型、仿真顶层和 HEX，源文件路径相对工程目录。
- 本目录的 `*.v`：7 个 CPU 设计文件。文件保留 `.v` 扩展名，工程按 SystemVerilog 读取。
- `tb/tb_rv32i.sv`：时钟、复位、逐程序加载和自动判定。看到 EBREAK 时检查 `a0=0x00c0ffee`；EBREAK 由 testbench 识别，CPU 未实现其异常处理。
- `images/`：由老师提供的 38 个 BIN 转出的 76 个 HEX（每项指令镜像和数据镜像各一份）。
- `tools/bin_to_hex.py`：可提交的 BIN→HEX 工具，仅使用 Python 标准库。
- `evidence/`：Vivado 2025.2 行为仿真的实际输出。38 项是 37 个课程指令测试和 1 个 `simple` 冒烟测试，不代表完整 RV32I 合规认证或板级验证。
- [Questa 回归](tb/README.md)：开发阶段保留的单元和程序测试，可独立运行，不是 Vivado 验收所需步骤。

## 镜像格式

老师的 BIN 是从 `0x80000000` 装载的平坦小端镜像。每 4 个字节合成一个 32 位 HEX 字，例如 `13 04 00 00` → `00000413`。指令、数据内存各 64 KiB；镜像覆盖全部 16384 个字，程序以外的 ROM 填 NOP，RAM 填 0。RAM 也加载原始镜像中的常量，并保留零初始化空间供栈使用。

CPU 顶层用 `$readmemh` 加载默认 `simple_inst.hex`，并将默认 `simple_data.hex` 参数传给数据存储器。在默认全测模式中，testbench 在每次复位期间加载该项的两份 HEX，避免上一项修改的 RAM 影响下一项。工程已把全部 HEX 登记为仿真内存初始化文件；Vivado 会复制到仿真目录。

只有需要重新生成镜像时，才在本项目目录运行（把 `<老师BIN目录>` 换成真实路径）：

```powershell
python tools/bin_to_hex.py '<老师BIN目录>' images
```

设计报告单独提交。报告中的验证章节可引用 `evidence/simulate.log` 的通过汇总，另附一张或数张有标注的波形图；如老师另有截图或命名要求，按课程要求执行。
