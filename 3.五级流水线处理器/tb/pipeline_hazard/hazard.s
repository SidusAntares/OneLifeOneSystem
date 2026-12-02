# RV32I 五级流水线冒险专项测试
# 测试点清单：
# 1. EX/MEM RAW 转发
# 2. MEM/WB RAW 转发
# 3. Load-use 冒险（lw紧跟add，必须stall 1拍，无法转发！五级流水线核心坑）
# 4. 双源转发（rs1、rs2分别来自不同流水线阶段）
# 5. 分支控制冒险 beq 冲刷
# 6. jal 跳转冲刷
# 7. x0 转发保护（x0永远为0，禁止转发改写）
# 自校验：最后全部正确则跳到 ok，错误死循环
# 寄存器使用：
# t0/t1/t2/t3/t4/t5 临时值；s0 错误标记
.section .text
.global _start
_start:
    li      s0, 0        # s0 = 0，代表无错误

# --------------------------
# Case1: EX/MEM 转发 RAW
# add t0, x1, x2 紧跟 add t1, t0, x3  → t0 在EX阶段，EX/MEM转发给下一条
# --------------------------
    li      x1, 1
    li      x2, 2
    add     t0, x1, x2   # t0 = 3
    li      x3, 4
    add     t1, t0, x3   # t1 = 3+4=7
    li      t4, 7
    bne     t1, t4, error

# --------------------------
# Case2: MEM/WB 转发 RAW
# 相隔一条指令依赖，只能 MEM/WB 转发
# --------------------------
    li      x5, 10
    add     t0, x5, x1   # t0 = 10+1=11
    nop
    add     t2, t0, x2   # t2 =11+2=13
    li      t4, 13
    bne     t2, t4, error

# --------------------------
# Case3: Load-use 冒险！重点！lw后面紧跟使用其结果，五级流水线必须stall 1周期
# lw t0, 0(x6) → add t1, t0, x7
# 这里不能转发，必须stall！
# --------------------------
    lui     x6, 0x80000  # Data RAM base
    li      x7, 1
    lw      t0, 0(x6)    # mem[x6] = 99
    add     t1, t0, x7   # t1 = 100
    li      t4, 100
    bne     t1, t4, error

# --------------------------
# Case4: 双源分别转发
# rs1 from MEM/WB; rs2 from EX/MEM
# --------------------------
    li      t3, 20
    li      x9, 30
    add     t0, t3, x1   # t0=21
    add     t1, x9, x2   # t1=32
    add     t2, t0, t1   # t2=53
    li      t4, 53
    bne     t2, t4, error

# --------------------------
# Case5: beq 控制冒险，分支冲刷
# --------------------------
    li      t0, 1
    beq     t0, t0, branch_ok
    li      s0, 0xaa     # 不该执行，冲刷掉；如果跑进来就是冲刷失败
branch_ok:

# --------------------------
# Case6: jal 跳转冲刷
# --------------------------
    jal     t0, jal_ok
    li      s0, 0xbb     # 不该执行
jal_ok:

# --------------------------
# Case7: x0 保护，x0 永远是0，不能被转发修改
# --------------------------
    li      x0, 0xffff   # 规范：写x0无效
    add     t0, x0, x0
    bne     t0, x0, error

# --------------------------
# 全部测试通过
# --------------------------
ok:
    j ok

# --------------------------
# 出错死循环，仿真看到停在这里代表冒险逻辑bug
# --------------------------
error:
    li      s0, 0xff
    j error

# hazard_data.hex initializes the first data RAM word to 99.
