# C 版日历反汇编

本次用 MSVC x86 以 `/Od /Oy-` 编译，再用 DUMPBIN 读取目标文件。下表的地址是目标文件代码节偏移。`CALL` 操作数里的零由重定位记录指定链接目标。 [原始反汇编](C_RAW.TXT) · [重定位表](C_RELOC.TXT)

## 月天数和月初星期

参数按 x86 C 调用约定从右到左压栈。建立 EBP 栈帧后，`[EBP+8]` 是年，`[EBP+0Ch]` 是月。整数返回值在 EAX。

| 偏移 | 实际指令或指令组 | 源码含义 |
| --- | --- | --- |
| `0159h–0167h` | `and eax,80000003h`，随后判断并修正符号 | 按 C 的规则计算 `year % 4`，不能整除时走平年路径 |
| `0172h`、`0181h` | `idiv eax,ecx` | 分别取除以 100、400 的余数，余数在 EDX |
| `019Dh–01B2h` | 比较月份与 2、检查闰年标志 | 仅在闰年二月补一天 |
| `01BCh` | `mov ecx,dword ptr _month_days[eax*4+0FFFFFFFCh]` | C 的表项为 32 位整数，位置是 `4 × (month - 1)` |
| `01E0h–020Eh` | `sar eax,2`、两次 `idiv eax,esi`、`lea` | 计算已完成年度的闰年贡献，并结合基准年 |
| `022Dh–0248h` | 比较、`call _days_in_month`、累加与回跳 | 遍历本年中目标月份之前的各月 |

`_first_weekday` 的循环体和返回值对应如下。调用后清理 8 字节参数。本函数把最后一次除法的余数放回 EAX。

```asm
0000022D: cmp ecx,dword ptr [ebp+0Ch]
00000230: jge 0000024A
00000232: mov edx,dword ptr [ebp-4]
00000235: push edx
00000236: mov eax,dword ptr [ebp+8]
00000239: push eax
0000023A: call _days_in_month
0000023F: add esp,8
00000242: add eax,dword ptr [ebp-0Ch]
00000245: mov dword ptr [ebp-0Ch],eax
00000248: jmp 00000221
0000024A: mov eax,dword ptr [ebp-0Ch]
0000024D: cdq
0000024E: mov ecx,7
00000253: idiv eax,ecx
00000255: mov eax,edx
```

`cdq` 把 EAX 的符号扩展到 EDX，随后 `idiv` 对 EDX:EAX 做带符号除法。DOS 版的值已知非负，使用零扩展的 DX:AX 和 `DIV`。其中最终的星期余数在 DX。

## 输出布局

| 偏移 | 实际指令或指令组 | 源码含义 |
| --- | --- | --- |
| `026Eh–0289h` | 两次 `call` 和 `add esp,8` | 获得首日列号和当月末日，分别存入 `[EBP-8]`、`[EBP-10h]` |
| `02CAh–02E7h` | `cmp`、`jge`、`call _fputs` 和回跳 | 每缺一列输出三个空格 |
| `02FEh–0311h` | 检查日期上界并 `call _printf` | 每一天按两位宽度输出 |
| `0317h–032Ch` | 比较末日和列号 6，输出 `0Ah` | 到达末日或星期六就换行并清零列号 |
| `0335h–0348h` | 输出 `20h` 并递增列号 | 相邻日期之间加空格，然后回到日循环 |
