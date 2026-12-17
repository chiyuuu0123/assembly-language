# C 版工资表反汇编

MSVC x86 使用 `/Od /Oy-` 编译，DUMPBIN 从 `WAGE_C.OBJ` 导出指令。下文偏移是目标文件内的代码节偏移。外部数据地址和 `CALL` 的零占位由链接器按重定位记录填入。 [原始反汇编](C_RAW.TXT) · [重定位表](C_RELOC.TXT)

| 偏移 | 实际指令或指令组 | 对应逻辑 |
| --- | --- | --- |
| `0098h–00ABh` | `cmp dword ptr [ebp-4],15h`，`shl ecx,4` | 处理 21 条记录，每条按 16 字节定位 |
| `00B1h–00BFh` | `movzx` 读 `_employees[edx*2]` 并检查零 | 雇员数为 16 位无符号值，除零前返回失败 |
| `00C7h–00DBh` | `movzx`、`mov`、`xor edx,edx`、`div eax,ecx` | 扩展雇员数，读 32 位收入，再用 `EDX:EAX` 除以 `ECX`。商在 EAX |
| `00E0h–00EBh` | `cmp dword ptr [ebp-10h],0FFFFh`，`jbe` | 仅当商不大于 65535 时继续 |
| `0181h`、`019Eh`、`01B3h` | 分别加 `5`、`0Ah`、`0Dh` | 指向收入、雇员数和人均收入字段 |
| `0185h`、`01A2h`、`01B7h` | `call _put_le` | 按低字节在前存放各字段。每次调用返回后清理三个参数 |

序列化过程中，每轮保存最低字节，逻辑右移 8 位后处理下一字节。C 版的 `uint32_t` 除法可用一个 32 位 `DIV`，DOS 版则用两个 16 位 `DIV` 组合完整的商。

```asm
0000001E: mov edx,dword ptr [ebp+8]
00000021: add edx,dword ptr [ebp-4]
00000024: mov al,byte ptr [ebp+0Ch]
00000027: mov byte ptr [edx],al
00000029: mov ecx,dword ptr [ebp+0Ch]
0000002C: shr ecx,8
0000002F: mov dword ptr [ebp+0Ch],ecx
00000032: jmp 0000000D
```
