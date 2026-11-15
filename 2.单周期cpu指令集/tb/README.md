# CPU 功能测试

课程验收推荐使用[项目中的 Vivado 行为仿真](../README.md)，直接打开 `rv32i.xpr`。本页记录可选的 Questa 回归流程。

依赖已安装的 Questa（`vlib`、`vmap`、`vlog`、`vsim`）和 Python 3。镜像转换只使用 Python 标准库，不需要额外安装包。以下命令从仓库根目录的 PowerShell 执行。

## 老师提供的 ELF 程序

先运行最小程序：

```powershell
& '.\2.单周期cpu指令集\tb\run_teacher.ps1' -TestDirectory 'D:\All_Documents\documents\一生一系统\RISC-V指令测试文件' -Tests simple
```

再批量运行目录中的全部 ELF：

```powershell
& '.\2.单周期cpu指令集\tb\run_teacher.ps1' -TestDirectory 'D:\All_Documents\documents\一生一系统\RISC-V指令测试文件' -Tests all
```

更换机器时，将 `TestDirectory` 改为本地资料目录。也可以指定单个或多个名字，例如 `-Tests lw` 或 `-Tests @('addi','sw')`。默认每个程序最多执行 200000 个时钟周期，可通过 `-MaxCycles` 修改。

运行器在临时 ASCII 路径中工作，避开部分 Windows Questa 对中文工作库路径的限制；按顺序启动仿真，兼容单会话许可证。原始 ELF 和设计源文件均不会被脚本改写。

## 程序如何进入 CPU

`elf_to_hex.py` 校验 ELF32、小端、RISC-V 和入口地址，按 `PT_LOAD` 段的实际虚拟地址装载内容，零填充 BSS。输出的 HEX 每行一个 32 位字，按小端字节顺序转换，不是将二进制文件直接传给 `$readmemh`。

当前默认指令、数据数组各为 16384 个 32 位字，即各 64 KiB，映射到 `0x80000000`～`0x8000ffff`。程序入口保持 `0x80000000`。CPU 的 `ROM_WORDS`、`DATA_WORDS` 参数与镜像转换器、测试平台的范围约定需保持一致。此容量覆盖当前测试使用的约 `0x80009000` 栈地址，但不等于开发板实际内存容量。

- 指令镜像：可执行加载段，其他位置默认填 NOP。
- 数据镜像：所有加载段及其 BSS；包含代码的初始副本，允许通过 load 读取程序常量。
- CPU 的 `INST_HEX`、`DATA_HEX` 是 HDL 模块参数，默认读取 `simple_inst.hex`、`simple_data.hex`。Questa 的 ELF testbench 将这两个参数覆盖为 `inst.hex`、`data.hex`；运行器把生成的文件放在仿真工作目录。

这是指令、数据分离的教学存储模型，两个数组运行时不会自动保持一致，不支持将写入数据 RAM 的代码直接当作新指令执行。

## 如何判断通过

`tb_teacher.sv` 不注入寄存器值，也不跳过启动代码。从复位开始执行 ELF 程序，遇到 `32'h00100073`（EBREAK）时检查 x10/a0：当前测试约定 `0x00c0ffee` 为成功，其他值为失败。报告失败时同时输出 x3/gp（测试编号）、PC 和周期数。

EBREAK 的结束处理由测试平台完成，不表示 CPU 已实现完整异常机制。测试平台还检查超时、未知指令数据、取指范围和数据访问范围/自然对齐。尚未实现非对齐跨字访问、完整特权架构或板级验证。

脚本最后打印结果目录，其中包括：

- `results.csv`：每个程序的 PASS/FAIL。
- 每个程序子目录的 `transcript`：Questa 运行结果。
- `execution.log`：逐指令 PC、机器码、写回与内存地址信息。
- `inst.hex`、`data.hex`、`image.json`：镜像与源 ELF 加载段信息。

## 定向回归

```powershell
& '.\2.单周期cpu指令集\tb\run_rtype.ps1'
& '.\2.单周期cpu指令集\tb\run_rtype.ps1' -Testbench tb_branch
& '.\2.单周期cpu指令集\tb\run_rtype.ps1' -Testbench tb_jal
& '.\2.单周期cpu指令集\tb\run_rtype.ps1' -Testbench tb_jalr
& '.\2.单周期cpu指令集\tb\run_rtype.ps1' -Testbench tb_load
& '.\2.单周期cpu指令集\tb\run_rtype.ps1' -Testbench tb_store
python -m unittest discover -s '2.单周期cpu指令集/tb' -p test_elf_to_hex.py -v
```

定向自检部分使用明确标注的寄存器/内存预置来隔离功能；老师的 ELF 测试采用完整程序执行。两者互相补充。

## 已执行结果（2026-11-03）

Questa Altera Starter FPGA Edition 2025.2：老师提供的 38 个 ELF（`simple` 加 37 条指令测试）全部通过，各程序均运行至 EBREAK 并得到 `a0=0x00c0ffee`；全部运行日志无仿真错误或警告。原有 113 项定向检查全部通过，镜像转换器的 5 项单元测试通过。

以上为当前测试集的功能仿真结果，不等同于完整 ISA 合规认证、Vivado 时序收敛或 FPGA 上板验证。
