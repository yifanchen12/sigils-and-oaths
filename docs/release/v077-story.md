# 外台的两端 · 剧情难度

这一关的关键在第四轮。弓手和法师先走到平台旁边，再把两张部队牌直接打到驻点上。两名新兵当轮不能移动，照样能守住平台。左边的法师还可以出手，先解决近在眼前的威胁。

## 战前

第七章走西边低桥，送蒋釉去北街学堂。第八章选择「夺取外台两端，隔离新支线」。下面的手牌和落点来自 0.77 剧情难度的学堂路线。

战前军需沿用原定军势，在战役军备里按顺序装备「澄弦·沐绮」「浅滩冷箭·瑟雅」「八响破阵弦」。只换走起手的「返灯·米芮」，换到「暴雨压城」。两名伊瑟都留下。

## 第一至三轮

1. 弓手希弥放 G1。借她的位置，把洛恩派到 G2。
2. 第一名伊瑟放 G3，希弥从 G1 到 H2，洛恩从 G2 到 F3。
3. 第二名伊瑟放 G4。希弥到 H4，洛恩到 F4，第一名伊瑟到 E3。选中 F4 的洛恩，按 Q 发动「誓约坚守」。

![第四轮开始，希弥已站在右台下方](v077-platform-01-approach.png)

## 第四轮

右边借 H4 的希弥派芙蕾上 H5。左边先把 E3 的伊瑟移到 E5，紧接着把沐绮派到 E6。此时两座平台都有友军，但还没有经历敌方回合，驻守显示 0/2。

![两边都已部署，E7 还有敌方弓手](v077-platform-02-two-platforms.png)

用刚走到 E5 的伊瑟攻击 E7，解决敌方弓手。让第二名伊瑟从 G4 退到 G3，再让洛恩从 F4 到 F6，希弥从 H4 到 F4。打出「暴雨压城」，结束回合。对方的骑兵会冲击洛恩，天气也会转为浓雾。等对方走完，看顶栏的驻守进度。

![第五轮开始，驻守第一次达标](v077-platform-03-first-hold.png)

## 第五轮

选 F6 的洛恩攻击 G6。把 E5 的伊瑟移到 G5，对 F6 打出「抬过最后一道火」，让受伤的洛恩撤回 F5。希弥从 F4 到 G4，第二名伊瑟从 G3 到 H3。沐绮和芙蕾原地守住，结束回合。第六轮开始，驻守达到 2/2，剧情继续。

![驻点保持不动，洛恩已撤回 F5](v077-platform-04-stand-fast.png)

起手或敌方走法不同时，优先保住 H4 和 E5 两个增援位置。靠近平台后再派新兵。谁先站上去可以变，下一次己方回合开始时两边都得有人。

## 从头走完三条剧情难度路线

在同一份 0.77 Windows 资源包中用三个独立新档，从序章开始逐步选择和战斗。三条路线都走完了十八章，各打赢十六场。两条学堂路线在本关各失败六次，从各自败局存档更换上述三件军备后打赢。过程中没有跳关或写入胜利。这里记录整套配置的实际效果，单张牌的贡献没有分离测试。

| 走法 | 对局含重试 | 胜 | 败 | 双方行动 |
|---|---:|---:|---:|---:|
| 河路、种粮、窑场 | 17 | 16 | 1 | 2,719 |
| 陆路、救济、学堂 | 24 | 16 | 8 | 3,622 |
| 河路、救济、学堂 | 23 | 16 | 7 | 3,422 |

严格重放 64 场，逐步核对 9,763 次行动和 64 次中途快照恢复。其中四场在第七个行动回合就结束，未达到原计划的第八个行动回合，另在重放第 13 步补做恢复。三条路线共享部分战斗，不能据此估算真人胜率。

另从陆路学堂路线的战前存档进入原生 Windows 窗口，用模拟鼠标和 Q 键打完本关。双方 49 步，443 项检查通过。每步比对战局状态、日志和随机数状态，排除剩余秒数。[三条路线记录](v077-story.json) · [窗口操作与截图摘要](v077-platform.json)

这是打包后追加的测试。原发行包里的 139 场兼容性重放和上述三份新档分开统计。

## English summary

Three new automated Story difficulty saves reached the three endings in the Windows 0.77 package. Each school route lost six times in the same Chapter 8 mission before a loadout change. Both resumed from their own defeat saves. All 64 battles, including retries, were replayed with a mid-battle restore. A separate Windows run used simulated mouse and keyboard input to win the illustrated encounter from its briefing. The routes share battles and do not estimate player win rates.
