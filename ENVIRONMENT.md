# 环境配置

## DOS 汇编环境

采用 DOSBox 0.74、MASM 5.00 和 LINK 3.60。需要单步或内存记录的作业使用 FreeDOS DEBUG，作业1还使用 MASM 的 CREF 工具。

切换到作业分支后，将已有课程工具放到以下位置：

```text
仓库根目录/
  tools/
    DOSBox/
      DOSBox.exe
      SDL.dll
      SDL_net.dll
  HW1/                     # homework-01 分支
    MASM.EXE
    LINK.EXE
    CREF.EXE
    DEBUG.COM
  HW2/                     # homework-02 分支
    MASM.EXE
    LINK.EXE
  HW3/                     # homework-03 分支
    MASM.EXE
    LINK.EXE
  HW4/                     # homework-04 分支
    MASM.EXE
    LINK.EXE
  HW5/                     # homework-05 分支
    MASM.EXE
    LINK.EXE
    DEBUG.COM
  HW6/                     # homework-06 分支
    MASM.EXE
    LINK.EXE
    DEBUG.COM
  HW7/                     # homework-07 分支
    MASM.EXE
    LINK.EXE
    DEBUG.COM
  HW8/                     # homework-08 分支
    MASM.EXE
    LINK.EXE
    DEBUG.COM
  HW9/                     # homework-09 分支
    MASM.EXE
    LINK.EXE
    DEBUG.COM
```

`tools/DOSBox` 可直接使用本地 DOSBox 的完整安装目录。MASM、LINK 和 CREF 使用课程提供的文件。DEBUG 可使用 [FreeDOS 软件仓库中的 DEBUG](https://www.ibiblio.org/pub/micro/pc-stuff/freedos/files/repositories/latest/html/en/base/debug/20250316.0/index.html)。上述工具文件均在 Git 忽略范围内。

配置完成后，双击分支中的运行脚本。脚本将作业目录映射为 DOSBox 的 `C:`；也可先将 DOSBox 的当前工作目录设为对应的 `HW1`～`HW9` 目录，再输入：

```text
mount c .
c:
BUILD.BAT
```

作业1和作业2在 DOSBox 内输入 `VERIFY.BAT` 会重新编译、运行并生成验证记录，完成后自动关闭 DOSBox。作业3先在 Windows 中执行 `python HW3/CHECK.py prepare` 准备输入数据，再运行其 `VERIFY.BAT`；最后执行 `python HW3/CHECK.py check` 检查输出。

作业4在 DOSBox 内运行 `VERIFY.BAT` 会重新构建并执行乘法表及寄存器保护检查，完成后关闭 DOSBox；在 Windows 中构建 C 版本后运行 `python HW4/CHECK.py` 检查实际输出。

作业5在 Windows 中执行 `python HW5/CHECK.py prepare` 后，在 DOSBox 内运行 `VERIFY.BAT`，生成实际输出和 DEBUG 跟踪记录。构建 C 版本后运行 `python HW5/CHECK.py check` 验证结果。

作业6先在 Windows 运行 `python HW6/CHECK.py prepare`，再在 DOSBox 运行 `VERIFY.BAT`。构建 C 版后，用 `python HW6/CHECK.py check` 核对全部月历与汇编编码。

作业7先在 Windows 运行 `python HW7/CHECK.py prepare`，在 DOSBox 运行 `VERIFY.BAT`，再构建 C 版并执行 `python HW7/CHECK.py check`。脚本核对月历、近远调用与栈日志。

作业8在 DOSBox 运行 `VERIFY.BAT`，再构建 C 版并执行 `python HW8/CHECK.py`。脚本核对四列输出、表段的 336 字节和除法边界。

## 作业2～8的 C 环境

安装含“使用 C++ 的桌面开发”组件的 Visual Studio 2022 或其生成工具，使用 x86 MSVC 编译器。

各作业目录中的 `BUILD_C.cmd` 会查找本地 Visual Studio 环境，也支持通过环境变量 `VCVARS32` 指定 `vcvars32.bat` 的完整路径。运行脚本后生成 Windows 可执行程序和反汇编记录。

```text
cd HW2
BUILD_C.cmd
```

作业3～8使用同样的方式运行其 `BUILD_C.cmd`。编译关闭优化并保留栈帧，以便对照 C 源码阅读。`C_RAW.TXT` 是对实际 C 目标文件执行 DUMPBIN 后的输出；`C_反汇编注释.md` 解释本次结果。修改源码或更换编译器后，需要同步核对反汇编注释。

## 作业9的 16 位 C 环境

使用 Open Watcom C/16。本地课程目录已解包 Windows x64 主机工具到 `tools/Watcom`。新克隆的仓库可将 Open Watcom 安装根目录放在 `tools/Watcom`，也可设置 `WATCOM` 环境变量指向安装目录。脚本查找 `binnt64` 或 `binnt` 下的 `wcl.exe`、`wdis.exe`，并使用 `h` 和 `lib286/dos`。 [验证使用的 Open Watcom 发布包](https://github.com/open-watcom/open-watcom-v2/releases/tag/2026-11-01-Build)

在 Windows 执行 `HW9/BUILD_C.cmd`，生成 16 位 `OVERFLOW.EXE` 和 WDIS 反汇编。再在 DOSBox 内运行 `VERIFY.BAT`，最后用 `python HW9/CHECK.py` 核对输出、向量恢复和 DEBUG 中断栈。双击根目录的 `运行作业9.cmd` 可直接构建并演示。
