# 光路维修站（Beam Relay）

一款用 8086 汇编实现的光路解谜游戏。旋转镜子，把青色发射器的光引到紫色接收器。八关从一次反射逐步增加到多次交叉，程序会计算每个局面至少还需旋转几次。

## 运行与操作

在 DOSBox 中运行 [BEAM.EXE](BEAM/BEAM.EXE)。进入标题页后按回车，第一关按一次空格就能接通。详细挂载和编译方法见[运行说明](运行说明.txt)。

| 按键 | 操作 |
| --- | --- |
| 左右方向键、Tab | 按编号循环选择镜子 |
| 空格 | 旋转黄框中的镜子 |
| H | 选中一面能让 MIN 减一的镜子，等待玩家旋转 |
| U、R | 撤销一步、重置本关 |
| 1 至 8 | 直接进入对应关卡 |
| 回车、Esc | 开始或确认、退出 |

## 项目展示

### 开场
![山间光路与操作入口](assets/cover.png)

### 第四关
同一束光两次穿过同一格，方向不同。格子的四个方向分别记录，所以交叉处两段都能显示。
![三步点亮接收器](assets/stage4.png)

### 全部接通
八个关卡标记全部亮起后，按回车查看结算，再按回车可以重新挑战。
![八站全部接通](assets/end.png)

## 源码导览

- [BEAM.ASM](BEAM/BEAM.ASM) 包含输入、撤销、光路跟踪和最少步数计算。可按 LoadLevel、Trace、Analyze 的顺序阅读。
- [MAPS.INC](BEAM/MAPS.INC) 存放八关初始朝向和棋盘。每关最多八面镜子，一个字节即可保存全部朝向。
- [VIDEO.INC](BEAM/VIDEO.INC) 绘制开场、棋盘、操作面板和结算画面，按帧复制到显存。
- [ART.INC](BEAM/ART.INC) 定义调色板、点阵字形、关卡名与提示文字。

[开发文档](项目开发文档.pdf)记录了算法、八关验证结果及关卡调整过程。图片取自提交程序的显存回放，按整数倍放大。

## 参考

课程知识点参照[本学期汇编作业](https://github.com/chiyuuu0123/assembly-language)。项目展示参考 [MinmusLin 的课程项目](https://github.com/MinmusLin/Assembly_Language_Course_Assignments/tree/main/Project_Space_Invaders)的开场、游戏、胜利三段组织方式。开发文档编排参考 [EggplantCasserole 的课程报告](https://github.com/EggplantCasserole/ASM/blob/master/%E6%9C%9F%E6%9C%AB%E9%A1%B9%E7%9B%AE/%E6%B1%87%E7%BC%96%E6%9C%9F%E6%9C%AB.pdf)。本项目的光路算法、地图和游戏画面为本次项目编写。
