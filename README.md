<p align="center"><strong>北邮 AI 学生个人实践项目</strong> · 欢迎 Follow 关注项目更新与共建进展</p>
<p align="center"><a href="README.md">简体中文</a> · <a href="README_EN.md">English</a></p>

<h1 align="center">纹章与誓约 · Sigils &amp; Oaths</h1>

<p align="center"><strong>把卡牌打进战场，让每一次部署都改变阵线。</strong></p>
<p align="center">用 Godot 制作的原创单机卡牌战棋：在友军身旁召唤部队，以站位、兵种克制、地形与天气争夺优势。</p>
<p align="center"><img alt="Godot 4.7.2" src="https://img.shields.io/badge/Godot-4.7.2-478CBF"> <img alt="Version 0.78.0-dev" src="https://img.shields.io/badge/version-0.78.0--dev-blue"> <img alt="Tested on Windows" src="https://img.shields.io/badge/tested-Windows-0078D4"> <img alt="License MIT" src="https://img.shields.io/badge/License-MIT-yellow"></p>

如果你也喜欢卡牌构筑与棋盘上的阵线博弈，欢迎点亮 ⭐ Star，也欢迎 Follow 关注后续更新。仓库暂不展示星数。

卡牌决定你手里有什么，棋盘决定它们能做什么。新部队可以部署在任意友军的上下左右相邻格，包括刚召唤的部队。你可以沿着阵线连续增援，抢桥、占领高地，也要防止突进过深，让对手找到反击的空隙。

玩法设计参考《炉石传说》的费用曲线与卡牌节奏、《决斗链接》的伏设与反制思路，以及《梦幻模拟战》的地形、兵种和指挥官博弈。角色、卡牌效果、图片和地图均为本项目制作。Windows 版提供十八章单人战役、三个结局、248 种可构筑牌、二十三套预组和六张立体建模的平面战场。牌库保留 249 张已命名卡牌及部队完整立绘浏览。

**0.78.0-dev · 临阵军议** · [42 秒战役实机](docs/release/v078-field-council.mp4) · [Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.78.0-dev) · [费用预览与军备试配](docs/release/v078.md) · [打包版检查](docs/release/qa-v078.json) · [216 局对战记录](docs/release/v078-matchups.json)

手里有 5 点法力，派医师上桥要花 3 点。选中「返灯·米芮」，看顶部金色晶石和手牌旁的「5 → 2」。指向敌军时，右侧可以切换到射程侦察。第八章剧情难度的学堂路线失利后，还可以在军备页试配两名弓手与一张法术。

![临阵军议 · 演练第七课预览增援费用](docs/release/v078-reinforce.png)

**0.77.0-dev · 双桥换防** · [第七课图解](docs/release/v077.md) · [25 秒实机演示](docs/release/v077-relief.mp4) · [第八章攻略与剧情难度通关](docs/release/v077-story.md) · [实机及读档检查](docs/release/qa-v077.json) · [Windows 发行页](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.77.0-dev)

东桥的骑兵只剩 1 点生命。西桥还在，下一轮开始时两边都要有人。你可以先让她撤到南岸，借她身旁的空格，把手里的医师派上桥头。主界面打开「实战教程」，直接选第七课试试。练习不限时，退出后可以接着玩原来的战斗。

![返灯·米芮准备接防东桥](docs/release/v077-reinforce.png)

**0.76.0-dev · 月下归队** · [Windows 试玩](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.76.0-dev) · [更新与实测](docs/release/v076.md) · [双桥换防图解](docs/release/v076-guide.md) · [同条件对局](docs/release/v076-matchups.json)

赛菈只剩 3 点生命，下一次空抽将造成 7 点伤害。打开「月华回响」，先看谁能被救回来。这局是折锋·芙蕾。她回到手里，还得留够法力把她派上前线。另一边，艾琳可以把治疗和护盾同时给一名友军。施放前能看到实际收益。

第二章也有个容易错过的机会。两座桥都要守，桥上的人却可以换。看[五轮零阵亡的实际走法](docs/release/v076-guide.md)，或直接下载试玩，自己找一条更快的路。想边玩边查，可以解压[试玩记录包](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.76.0-dev/SigilsAndOaths-0.76.0-dev-Playtests.zip)，双击其中的 `Field-Guide.html`。

![双桥河谷，月华回响施放前的治疗与归队预览](docs/release/v076-renewal.png)

**0.75.0-dev · 一只船的空位** · [Windows 试玩](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.75.0-dev) · [人物篇与画面](docs/release/v075.md) · [分支验证](docs/release/qa-v075.json)

「米大夫，你肯不肯替我晕一趟船？」

伊瑟的父亲第一次来碧潮港，把儿子买的船票塞给了米芮。天黑以前，三个人得先想法子演完一出破了鼓皮的灯影戏。通关并保存任一主线结局后，打开「共誓档案」或「人物记忆」，选择顶栏的米芮。她和洛恩各有自己的进度，可以交替读。

![灯塔下的蓝潮](docs/release/v075-tide.png)

**0.74.0-dev · 南桥换防** · [Windows 试玩](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.74.0-dev) · [玩法与实机画面](docs/release/v074.md) · [第四章对照数据](docs/release/qa-v074.json)

第四章《返潮靠岸》多了一条救人路线。把前队送上南桥 G3，在 H3 落兵，再从 H3 把下一支部队送到东岸 I3。守住两头，等船工下船。下一战《低坞夜班》由飞旗·朵蓝先行探路。牌库见底时，抽牌预览会算出护盾和生命损失，致命的主动抽牌可以在结算前撤回。

![南桥和东岸的驻守指引](docs/release/v074-dock.png)

**0.73.2-dev · 守住战线** · [Windows 试玩](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.2-dev) · [更新与实机画面](docs/release/v0732.md) · [三线实测](docs/release/qa-v0732.json)

桥头战开场会数出低费部队。驻守即将断线时按 **T**，看清本轮必须拿下的格子。轮次不够时，点敌将头像可定位另一条取胜路线。本版拦截旧窗口写入同一存档。请先关闭旧版本再继续。

![守住日陨遗城的最后机会](docs/release/v0732-last-stand.png)

**0.73.1-dev · 旧事可寻** · [Windows 试玩](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.1-dev) · [本版说明](docs/release/v0731.md) · [三条路线的回看验证](docs/release/qa-v0731.json)

想找一段对白，从「已读回看」按 **Ctrl+F**。可以直接跳到读过的章节，或按回车逐个查找人名。回看保留学堂送来的「红灯担架」，奖励选项仍使用当前卡名。[实机画面](docs/release/v0731-school-history.png)

**0.73.0-dev · 战地指引** · [Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.0-dev) · [本版说明](docs/release/v073.md) · [验证记录](docs/release/qa-v073.json)

第八章，洛恩站在 H4。把他往北移一格能守住 H5。花 1 点法力从手里再部署一名盾兵，也能留下洛恩守在原地。按 **T**，就能在地图旁看到两种走法。选中后回到棋盘，由你点下最后一步。

![第八章在移动与部署之间选择](docs/release/v073-field-guide.png)

第十七章要依次接应三站，完成的站点可以撤离。战场上方的坐标可以直接定位，超时后还能回看具体断在哪一站。主线的 17 位敌将有了各自的战场头像。[三灯撤离道实机](docs/release/v073-field-relay.png) · [护送担架队](docs/release/v073-field-escort.png)

**0.72.0-dev · 六军成册** · [Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.72.0-dev) · [本版说明](docs/release/v072.md) · [验证记录](docs/release/qa-v072.json) · [实战与剧情复核](docs/release/v072-followup.md)

从晨港进入「军势整备」，给第一套牌取个名字。试试在右侧清单点掉一张高费牌，换成一名能抢桥的步兵，再点「另存新册」。原来的套牌还在，下一局可以直接切换，比较两种起手。

![六册套牌的出战选择](docs/release/v072-deck-shelf.png)

「我的套牌」最多保存六套 30 张构筑。封面从本册部队中选择角色，附上均费和牌型。旧版套牌会出现在第一册。首次成功写入后请继续用当前或更新版本编辑。自由对战可直接选择任意一册，对手预组另选，战役保留剧情编制。

**[军令招募](docs/release/v0711.md)**

首页选择「军令招募」，拆完初始三封就能自选一张卡。每封有五张牌和一枚印记，超出四份的同种卡还会额外转为印记。在第三封揭晓后点「收下并去自选」，可按名称、效果或技能查找想要的卡，确认后才扣三枚印记。

主线每章首通获得三枚招募令，自由对战每胜一场再得一枚。未翻完的牌下次可以接着看。[晨港集结版](docs/release/v071.md)的旧收藏按已拆封数补发印记，写入后需使用新版打开。

两种组牌方式共用六册。「收藏组牌」只能带上已经招来的牌，保存不消耗收藏。想先试完整构筑，直接点「军势整备」即可使用全部 248 种可组牌。F10 可设置帧率上限、后台静音、阅读字号和简化动画。

![晨港首页](docs/release/v071-home.png)

![一枚招募令带来的五张牌](docs/release/v0711-reveal.png)

**0.70.0-dev** 加入首个可实际游玩的洛恩人物篇《屋檐下的球门》。回港修货棚的承诺，变成两次选择：高顶与新房押金如何取舍，留下休整还是提前回营。新增4835字独立正文与专用货棚场景，主线结局、港口住户和既有陪伴关系会进入对白与收尾。 [本版说明](docs/release/v070.md) · [0.70 Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.70.0-dev)

完成并保存主线终章后，从「人物档案」或「人物记忆」选择洛恩进入。人物篇独立保存，支持中途退出续读；结尾回看与确认重读分开。源码完成存档、跨进程与原生界面验证，主线和原章节重走保持独立。其余人物篇、外部审读及长期平衡仍待完成。 [验证与已知边界](docs/release/qa-v070.json)

![0.70 洛恩人物篇：修棚的选择](docs/release/v070-choice.png)

<details>
<summary>0.69 · 誓书营地</summary>

**0.69.0-dev** 重做首页的构图与视觉层次：夕照营地与完整指挥官占据左侧，右侧浅色军令突出当前主线，人物记忆、牌库、军势和自由对战使用各自的插画入口。主线卡由旧版60%屏高缩到30%，标题使用随包思源宋体，按钮各状态统一酒灰与暖金。 [本版说明](docs/release/v069.md) · [0.69 Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.69.0-dev)

真实存档仍决定开始、继续和回看结局；长目标可滚动，主行动固定。新增最小1008×672、超宽、三位角色、真实Tab导航、减少动态、起手准备往返大厅的验收。上一版起手筹划保留；人物特色章节和战外免费招募尚待开发。 [布局参考与制作依据](docs/release/home-design-v069.md) · [源码验证](docs/release/qa-v069.json)

![0.69 誓书营地：人物舞台、浅色主线军令与插画入口](docs/release/v069-home.png)

</details>

<details>
<summary>0.68 · 起手筹划</summary>

**0.68.0-dev** 增加出征前的起手筹划：查看实际手牌，点选更换或全部保留，双方各免费确认一次。剧情增援固定保留，战役军备继续按约定抽位到达。确认后的发牌可跳过，准备与动效都不消耗90秒行动时间。 [本版说明](docs/release/v068.md) · [0.68 Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.68.0-dev)

战役保存起手与随机状态，支持准备中、单方确认后和开战后续战；写入失败可重试，不重新抽牌。旧战局直接恢复，教程维持原手牌。保留上一版的绘景营地大厅与人物记忆入口；人物特色章节、战外免费招募和独立试玩仍待完成。 [持续开发指令](docs/development-directive.md) · [内容披露](docs/release/steam/content-disclosure.md)

![0.68 起手筹划：逐张选择、卡牌规则与确认开战](docs/release/v068-opening.png)

</details>

<details>
<summary>0.67 · 河谷营地大厅</summary>

**0.67.0-dev** 重做营地大厅：全幅河谷城堡露台、成年指挥官立绘与章节行动卡组成主画面，人物记忆、军团牌库、军势整备和自由对战沿底部展开。四个入口使用独立纹章和切角边框；教程、设置与战中返回移到顶栏。主线卡继续读取真实存档，人物切换同步显示对应名字与立绘。 [本版说明](docs/release/v067.md) · [0.67 Windows 下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.67.0-dev)

新场景在开发期间通过原生图片生成工具制作；人物沿用本项目已有原创立绘，文字、纹章、按钮、悬停和键盘焦点由 Godot 实时绘制。首页视觉参考主流游戏的场所感与入口层次，商业游戏图片未加入资源。卡牌规则、AI、剧情正文与存档格式保持原样；起手换牌、人物特色章节和战外招募仍待开发。 [持续开发指令](docs/development-directive.md) · [内容披露](docs/release/steam/content-disclosure.md)

![0.67 营地大厅：河谷露台、指挥官与战役入口](docs/release/v067-home.png)

</details>

<details>
<summary>0.66 · 战役首页与人物记忆记录</summary>

**0.66.0-dev** 把主界面整理为战役首页和自由对战：根据真实主线存档显示当前章节、任务与下一步行动，整备和人物故事有独立入口。“同行者的记忆”可按九位主要人物回看已经读过的登场场景、原话和同场人物；首页改用成年完整立绘。 [本版说明](docs/release/v066.md) · [历史版本下载](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.66.0-dev)

这是主界面与人物故事导航的第一轮改进。人物特色章节、起手换牌与战外招募仍在后续开发中，不把已有正文的索引算作新增章节。[持续开发指令](docs/development-directive.md)记录后续优先级与验收标准；[源码检查](docs/release/qa-v066.json)分别说明自动验证和实际体验的边界。

![战役首页](docs/release/v066-home.png)

</details>

<details>
<summary>0.65 · 牌库检索与战役修订记录</summary>

**0.65.0-dev** 可以按牌名、效果、兵种和继承的主动技能搜索卡牌；输入多个词时同时匹配，也可叠加来源和费用筛选。牌库搜索全部 249 张牌，组牌搜索其中 248 种可编入牌，新增「仅看已编入」、清除筛选和命中数量。战役显示当前关卡的实际目标，十八章已读回看保留章名、说话人和当前牌名。电脑也会优先执行有把握的短连招，避免把本可取胜的法力花在小额治疗上。 [本版改动与验证边界](docs/release/v065.md) · [Windows 下载与发行附件](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.65.0-dev)

比如搜索「枪兵 援护」查找能替相邻友军承受普攻的部队，在组牌时勾选「仅看已编入」检查当前军势，再按「清除筛选」回到全部牌。回看仅整理已经读到的内容，不会解锁尚未选择的故事分支。

本轮源码与原生界面完成 **3,618 项检查执行，0 失败**。三条标准难度路线也从新战役按当前 AI 重新运行，分别到达三个结局：85 场战斗、21,739 次合法行动，全部37次败局与重试保留。实际到达的对白和章末页跨路线去重后为107,558个汉字；这些是源码自动策略运行记录。 [源码检查](docs/release/qa-v065.json) · [三条当前路线](docs/campaign-routes-v065.json)

发行包原生复验与实际资源来源分别见 Release 附件 `release-verification-v065.json`、`packed-sources-v065.json`，下载文件可用 `SHA256SUMS.txt` 核对。本项目仍为开发预览，未宣称二十三套预组已平衡或已通过 Steam 审核。

</details>

<details>
<summary>0.64 · 立绘修正、抽牌演出与界面记录</summary>

**0.64.0-dev** 修正两张完整立绘与一个 Q 版人物的多余手臂，加入起手与对局抽牌的飞出、翻面和落牌演出，并统一战场、牌库与卡面的深蓝、纸白和金色界面。81 张部队牌逐张调整人物取景，让紧凑手牌也能看见脸；八张手牌和已打开的牌库窗口在缩小窗口时会重新排布。 [历史改动与源码验收](docs/release/v064.md) · [0.64 下载与发行附件](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.64.0-dev)

![正常战前菜单开局后的起手抽牌演出，42 帧实际渲染画面](docs/release/draw-v064.gif)

己方卡牌从牌库飞出，翻面展示后落入对应手牌位置；满手牌时飞向弃牌堆，敌方抽牌始终只显示卡背。演出期间可以直接选牌或出牌，设置中的减弱动态会改为短暂静态提示。

![0.64 肢体修正前后：两张成年立绘与一个 Q 版棋子](docs/release/anatomy-v064.webp)

本版逐张目视检查 84 张成年立绘和 84 个对应的 Q 版人物。其余 82 张完整立绘的可见画面保持一致，仅清理完全透明区域的残留颜色。 [全部 84 组角色](docs/release/cast-v064.webp) · [81 张紧凑卡面取景](docs/release/card-framing-v064.webp) · [源码检查记录](docs/release/qa-v064.json)

源工程检查与发行包检查分别记录。Windows 发行包的原生复验和实际资源来源见 Release 附件 `release-verification-v064.json` 与 `packed-sources-v064.json`；下载文件可用 `SHA256SUMS.txt` 核对。

</details>

## 实机画面

以下为 0.65 的原生界面画面，展示牌名检索、组牌筛选控件与已读回看。本轮界面图不计作新增的 Steam 商店 1920×1080 截图。

![0.65 在牌库搜索绯璃，命中花烬·绯璃](docs/release/v065-library.png)

![0.65 组牌显示全部248种可编入牌，提供检索、仅看已编入和清除筛选控件](docs/release/v065-deck.png)

![0.65 首章已读回看，小窗口130%字号显示艾琳、旁白和随队信使署名](docs/release/v065-history.png)

<details>
<summary>0.64 实机：战场、卡面与起手抽牌</summary>

以下是 0.64 的实际渲染画面。战场图来自按规则推进 65 次合法行动的对局，牌库图展示当时的卡面与筛选界面。

![0.64 战场界面：65 次合法行动后的阵线与手牌](docs/release/steam/gameplay/32-battle-ui.png)

![0.64 牌库界面：人物取景、费用与来源筛选](docs/release/steam/gameplay/33-card-library-ui.png)

![0.64 起手卡牌翻面展示与真实手牌位置](docs/release/steam/gameplay/34-opening-draw.png)

</details>

<details>
<summary>0.63 实机：完整立绘浏览与角色对应</summary>

![White-feather medic deployed on E1](docs/release/steam/gameplay/27-white-feather-medic.png)

![Crimson-parasol mage deployed on E1](docs/release/steam/gameplay/28-crimson-parasol-mage.png)

![新牌名与新版部队肖像](docs/release/steam/gameplay/29-renamed-card-library.png)

![完整立绘浏览](docs/release/steam/gameplay/30-parasol-full-art.png)

</details>

<details>
<summary>历史版本画面：角色与卡名已在本版更新</summary>

![撑渡枪夫在双桥河谷 G1 援护，左侧为同一张卡的原画](docs/release/steam/gameplay/24-ferry-pikeman.png)

![首章桥头实战，第九个行动回合查看 H3 游侠面临的骑兵威胁](docs/release/steam/gameplay/23-rivergate-threat.png)

![绊索将铁骑拦在 G6，河闸吊锤落下](docs/release/steam/gameplay/21-hollow-hammer.png)

![古堡棋庭打出环境牌「诸营守夜」](docs/release/steam/gameplay/17-lantern-weather.png)

![断脊隘口实战，星火箭命中敌军](docs/release/steam/gameplay/12-cast-impact.png)

![1008×700 窗口和 130% 字号下的剧情难度简报](docs/screenshots/v052-story-briefing-small.png)

![剧情难度的双桥河谷，西桥 D6 和 D5 是本关驻守目标](docs/screenshots/v052-story-battle-small.png)

![图鉴筛选石岭行军系列，可查看新增的部队、法术、手牌陷阱和环境](docs/screenshots/v051-pilgrim-library.png)

![本回合先用过另一张手牌，落花信号亮起连携并预估恢复移动](docs/screenshots/v051-pilgrim-combo.png)

![第八章的小窗口军备界面预览三张随军卡牌](docs/screenshots/v050-campaign-armory-small.png)

![第二次普通抽牌后，战役玩家把雁回游线从手牌伏设到棋盘](docs/screenshots/v050-campaign-armory-trap.png)

![图鉴筛出三张十费回澜契令牌](docs/screenshots/v049-moorings-ten-mana.png)

![八费铜梭八响的横列范围与破盾预估](docs/screenshots/v049-moorings-row-preview.png)

![第六章棋庭战前在 130% 字号下预览十费军令](docs/screenshots/v048-requisition-selected-small.png)

![实机图鉴显示堤灯军令的两张十费新牌](docs/screenshots/v047-levee-ten-mana.png)

![破晓启洪闸部署后在棋盘上预告覆盖范围](docs/screenshots/v047-levee-marked-order.png)

盐布巷的金框标记担架队，青色方框标出窑场撤离出口。

![盐布巷双桥战场、担架队移动范围与窑场出口](docs/screenshots/v046-saltlane-battle.png)

![1008×700 窗口中的盐布巷染坊场景](docs/screenshots/v046-saltlane-story-small.png)

![扼道立栅的工事范围和友军护盾预估](docs/screenshots/v045-tidegate-fortification.png)

![潮门后备的四张十费牌](docs/screenshots/v045-tidegate-ten-mana.png)

![第四节实战教程标出十费法术溅射和游侠的撤离格](docs/screenshots/v044-counterplay-drill.png)

![余烬回声新卡与系列和费用筛选](docs/screenshots/v043-afterglow-library.png)

![实战教程选中回誓屏障并标出被保护枪卫](docs/release/steam/gameplay/04-guard-drill.png)

![牌库筛选前线新卡与天炉坠火规则](docs/screenshots/v041-warfront-library.png)

![实战预估十费天炉坠火的十三格范围](docs/screenshots/v041-warfront-cast.png)

![三灯撤离道与三处接应点](docs/screenshots/v041-lamplanding.png)

![封池一季的结局页面](docs/screenshots/v041-hold-ending-small.png)

![第十六章原创东桥双桥战场](docs/screenshots/v040-eastbridge-map.png)

![第十六章城东桶车剧情小窗口](docs/screenshots/v040-bridge-queue-small.png)

![第十五章磨坊次晨与剧情界面](docs/screenshots/v039-mill-morning-small.png)

![第十五章塔内阀厅与剧情界面](docs/screenshots/v039-tower-valve-small.png)

![第十四章原创暗渠分水闸战场](docs/screenshots/v038-spillway-map.png)

![临桥木架从南岸架到河中](docs/screenshots/v038-spillway-bridge.png)

![第十三章北岸磨坊与剧情界面](docs/screenshots/v037-northbank-mill-small.png)

![第十二章原创北岸备件库战场](docs/screenshots/v036-northbank-map.png)

![第十一章北岸旧渡头](docs/screenshots/v035-c11-riverbank-01.png)

![第十章原创双桥塔门地图](docs/screenshots/v034-towergate-map.png)

[锁舱与救援后的港口、夜间诊室、小窗口选择及回看](docs/narrative-art-v020.md)。

![暮林边境实机，弓手身后的中央高地与局部施法范围](docs/release/steam/gameplay/01-local-spell.png)

![碧潮港湾实机，南桥上的医师正在瞄准东岸枪卫](docs/release/steam/gameplay/08-harbor-crossing.png)

<details>
<summary>查看战前部署与更多地图</summary>

![战前部署：指挥官、地图与套牌选择](docs/screenshots/war-council.png)
![日陨遗城](docs/screenshots/painted-sunspire.png)
![断脊隘口](docs/screenshots/painted-ridgepass.png)
![古堡棋庭](docs/screenshots/painted-citadel.png)

</details>

</details>

## 你可以怎么玩

| 战场上的选择 | 当前实现 |
| --- | --- |
| 用卡牌向前增援 | 248 种可组牌、1 种对局生成牌、二十三套 30 张预组和本地自定义牌组。友军身旁部署，新兵也能延伸阵线 |
| 组织连携和换子 | 先打另一张手牌开启连携。用夹击法术击破返还法力，也能让枪兵吸引敌方近战并在阵亡时反击 |
| 用手牌伏设与反制 | 地格缚足、地雷、受击补给和术击护印。支付法力伏设，每方最多 2 张，敌方只见数量。可用「灯照暗处」等探查牌拆除 |
| 让兵种互相掩护 | 步兵克枪兵、枪兵克骑兵、骑兵克步兵；弓手、法师、医师各有射程与功能 |
| 发动部队主动技能 | 六兵种各有1费主动：护盾、援护、再机动、精准射击、星火、急救；每单位每回合一次 |
| 抢到有价值的位置 | 六张可选12×10地图、14×12塔门和五张16×12战役地图。可逐格架临桥，或借森林、高地和工事获得防御 |
| 打通撤离路线 | 第十七章依次接应灯棚、石桥和高街。回合开始确认一处，已接应的格子可以离开 |
| 选一个指挥官带队 | 艾琳保护阵线，维洛强化火焰，赛菈治疗与林地恢复；各有主动技能和被动能力 |
| 改变下一轮战局 | 暴雨、浓雾、烈日、寒潮、疾风和灯夜影响双方。可替换或驱散天气，也可铺路、筑垒、击退、定身与换位 |
| 在有限时间内决策 | 每个行动回合90秒；定向法术限定在友军3格内、法师4格内，天气影响全场 |
| 熟悉操作和调整体验 | 七节不限时实战教程。F10 调整全屏、剧情字号、战斗动效、音乐和音效 |

## 0.61 · 桥头射界

指向地格可看攻击来源和攻击位置，指向一名敌军可单看它的射程。双桥河谷的演练有两种落点。C4 的医师保有满生命，D5 的医师只剩三点，下一支援军却能接到 D6。 [版本说明与逐关实测](docs/release/v061.md) · [医师增援实机](docs/release/steam/gameplay/22-bridge-reinforcement.png)

## 0.60 · 河门晚曲

F10 可以分别调节音乐和音效，也能查看两首配乐的作者与许可。「空锤待落」标在 G5，剩下两费伏设绊索。在 F6 截住铁骑，它还剩 8 生命、1 护盾。在 G6 截住它，锤击会打掉最后的护盾，剩 3 生命。 [进入练习与本版说明](docs/release/v060.md) · [音乐署名](assets/audio/MUSIC-CREDITS.txt)

## 0.59 · 灯夜与落锤

打出「诸营守夜」，纸灯升起，牌名旁写明灯夜还剩几个行动回合。「晴空号令」会驱散当时的天气。铺路亮出改建格，截索在骑兵踏过那一格时响起。 [十三段实机](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.59.0-dev/SigilsAndOaths-0.59.0-dev-Weather-and-Orders.mp4) · [军令落锤](docs/release/steam/gameplay/18-hammer-order.png) · [章节抉择](docs/release/steam/gameplay/19-chapter-chronicle.png) · [更新说明](docs/release/v059.md)

## 0.58 · 蹄痕、弦鸣与冰缚

骑兵再机动时，蹄痕沿走过的格子转弯。弓手的金箭会射向实际挡枪的人，星火箭从施法友军飞向落点，医师让药叶从伤员脚下升起。打开「简化战斗动效」可用静止标记辨认效果。 [七段有声实机](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.58.0-dev/SigilsAndOaths-0.58.0-dev-Field-Arts.mp4) · [碧潮港湾的冰缚](docs/release/steam/gameplay/15-field-frost.png)

出征前点「查看战场」可以检查地形、指挥官、据点与起手。战败后点「战局复盘」，可看到末段战报，并逐格对照上次终局和本次开局。 [暗渠终局](docs/release/steam/gameplay/16-channel-review.png) · [本版说明](docs/release/v058.md)

## 0.57 · 指挥官施法与桥头援护

艾琳向友军举起三面闸盾，维洛的火线落在敌军脚下，赛菈的柳光顺着阵线分到友军身上。三位指挥官各有一段音效。守桥老枪入场时，长枪与盾牌会亮在新兵脚下，连线指向他能援护的人。手牌陷阱分为地格绳套和受击护印，踩中、反制和被探明都有对应反馈。设置里的「简化战斗动效」保留静态标记。 [实战演示](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.57.0-dev/SigilsAndOaths-0.57.0-dev-River-Signatures.mp4) · [烈焰裁决实机](docs/release/steam/gameplay/14-river-signatures.png)

「断阵重术」带上三费守桥老枪和七费断浪卫长。前者从手牌部署时就能援护相邻友军，后者能为身边部队补盾。面对双潮军令，电脑会判断这一排或这一列能否被同一张牌打中，也会区分可选空地和必须选部队的法术。六张地图的配对复测中，断阵对双潮从 3/36 胜提高到 17/36 胜。 [河谷桥头实机](docs/release/steam/gameplay/13-frost-front.png) · [版本说明与逐局记录](docs/release/v057.md)

## 0.56 · 平面战场与施法演出

六张自由对战地图都由 Blender 整图建模、固定视角渲染成平面棋盘。在断脊隘口能沿山脊找通路，在日陨遗城可借残殿工事掩护，在古堡棋庭可围绕风玫瑰前推。缩放、拖动和点选仍按方格操作。

枪卫展开援护时，盾光会连向身边能保护的友军。治疗、冰缚和火焰各有出手与命中画面；兵种技能、指挥官技能和七费以上的公开手牌会亮出名字和原画。简化动效可在设置中开启。双潮军令预组以「锚索伏阵」和「坚冰锁链」替换两张「星火箭」。 [实机短片](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.56.0-dev/SigilsAndOaths-0.56.0-dev-Casts.mp4) · [地图、规则与验收](docs/release/v056.md)

## 0.55 · 暮林边境与碧潮港湾

暮林的军道沿林缘伸向中央高地，弓手登高后可以多射一格。碧潮港湾的北石桥和南吊桥连接两岸，港边的泊船、吊机和货摊可随地图放大查看。两张战场都由完整的 Blender 模型渲染为平面底图。临桥木架能在泊位开辟第三条路线，桥下可见原处的水面。 [实机验证与可编辑模型](docs/release/v055.md)

## 0.54 · 双桥河谷与 Windows 安装版

双击简体中文 MSI 可安装到当前 Windows 账户，并从开始菜单打开游戏。也可选 ZIP，解压后双击 EXE。两种方式读取同一份本地战役存档、自定义牌组和显示、音量设置。卸载会移除程序与开始菜单入口，并保留游戏数据。 [安装、升级与验证](docs/release/v054.md)

双桥河谷用 Blender 建模整张地形，再将两座木桥、树林、浅滩和山坡的光影渲染成 2160×1800 底图。游戏仍在原有 12×10 平面棋盘上操作。 [双桥河谷实机画面](docs/release/steam/gameplay/07-glassroad-dual-order.png)

## 0.53 · 镜道兵书

1–8 费各有五张新牌，9–10 费各有四张。**两用军令**在选友军和敌军时使用不同效果，双方落点都可预览。**牌库征召**从自己的牌库将合适的部队部署到选定空格及其周围，受部队位和空地限制。部分低费牌达到指定法力上限后会强化，费用保持原样。

自由对战可从「镜道先骑」「盐路援军」「伏钟守桥」「双潮军令」四套 30 张牌组开打。战役中可按费用从陆续解锁的军备中装备新牌。[牌表与验证记录](docs/release/v053.md)

![镜道兵书牌库征召的三处落点预览](docs/screenshots/v053-glassroad-muster.png)

## 0.52 · 战役难度

出征简报底部可选择「标准」或「剧情」。剧情难度开局多 2 点法力和 2 护盾，原有限时关卡多 3 轮。部分战斗提供新的驻守位置。选择随进度保存，败退后可在简报中切换。每个行动回合为 90 秒。 [规则、实机与完整路线对照](docs/release/v052.md)

## 0.51 · 石岭行军

「粉径先遣」用低费部队、定向补给与恢复移动接连抢位。「界碑守望」用枪兵援护、手牌陷阱和阵亡反击做交换。「钟炉军列」靠夹击回费、筑垒及横列军令找高费窗口。全套新牌也可通过战役军备携带。 [36 张牌的费用、效果和实机记录](docs/release/v051.md)

## 0.50 · 战役军备

完成第二、第四和第七章分别开放 1–3 费、4–6 费和 7–10 费的军备位。出征前每位可选一张，随进度保存。军备换入 30 张牌库，按普通牌序在起手后第 2、5、8 张出现。已有起手军需和剧情援助可一并带进战斗。 [规则、实机画面与对局记录](docs/release/v050.md)

## 0.49 · 回澜契令与章节重走

「横潮截线」靠低费斥候接上前线，用横射和纵列法术迫使对手散阵。「续阵军备」用枪卫援护、手牌伏设和弃牌回收把战线延续到高费回合。十费「沉闸断流」公开预告一个十字形区域，敌军有一回合撤出。十费「余烬重列」能取回已经打过的法术、环境和陷阱。

在战前总览或终章结局打开「章节重走」，从已完成章的开头尝试另一条路。分支继承该章之前的选择，使用独立存档。 [全部 24 张牌、实机截图与对局记录](docs/release/v049.md)

## 0.48 · 战前军需

战役从第四章起有 20 份可配置的战前简报。保留原定军势，或从三种选项里选一张，直接换到开局手牌。棋庭可以携带「破晓启洪闸」或「堤灯主刀官」，盐布巷和三盏灯有护送与先遣选项。选择会保存在当前进度里，重试时也可以重新配牌。 [完整规则与对照](docs/release/v048.md)

## 0.47 · 堤灯军令

十费「破晓启洪闸」打出后公开标出最多 13 格，给对方留下一个完整回合调整站位。「堤灯主刀官」进场群疗、加护盾并解除定身。中低费牌可按类别与费用从牌库调兵，也能伏设割索、抢占军道和高地。两套预组「决水军列」「护堤轮班」可在自由对战直接选用。 [完整规则和对局记录](docs/release/v047.md)

## 0.46 · 盐布巷护送

第七章清晨可以接受沈芦的求援，护送会移动和急救的担架队离开染坊。走低桥到学堂可获得第八章的「红灯担架」，走高桥去窑场可让第八章指挥官开场获得 3 护盾。战败后可以重试或撤回主线。

两条支线分别跑通 16 场战斗。跳过支线的主线跑通 15 场，三条均到达「共掌一灯」。 [新关卡、旧档与验证记录](docs/release/v046.md)

## 0.45 · 潮门后备

新增 36 张带专属卡图的牌，包括 12 张部队、12 张法术、8 张手牌陷阱和 4 张天气牌。1 到 10 费每档至少 3 张，其中 13 张为 7 到 10 费。二费「双岸夹签」看包夹站位，四费「红灯担架」把伤兵牵回己方指挥官方向，九费「雾岸集结」把阵亡部队带回前线。

「折潮快旗」用先遣部队抢位，再让夹击法术吃到站位加成。「回港后备军」用殿后、手牌伏设和阵亡部队返场维持阵线。战前可选任意一套为己方或对手，也可在组牌界面查看「潮门后备」。 [完整规则与验证](docs/release/v045.md)

## 0.44 · 散阵与反制

第四节练习让你先伏设「湿帷潜护」，再选一条路线把游侠撤出溅射范围。守军打出十费「天炉坠火」后，可以用「折回哨令」收回受伤枪卫并重部署。战前菜单可直接选练习，也可从任一课退出回到原进度。

断阵重术的八费和十费法术仍是后期选择，铺桥与探路提供新的施法阵地。灯曜守队以临桥和灯夜组合轮换受伤部队，调整了重复治疗张数。0.43 战中存档按原牌序恢复。 [对局记录与变化](docs/balance-v044.json)

264 场自动对照共结算 66,421 次合法行动。断阵重术在同条件下由 56/72 胜变为 32/72 胜，新牌表仍施放八费澜潮和十费坠火合计 114 次。灯曜守队在样本中拿到 35/60 胜，对回灯前哨仍占优。 [逐场种子与结果](docs/balance-v044.json)

## 0.43 · 余烬回声

新增 12 张部队、10 张法术、4 张手牌陷阱、2 张环境牌。1–10 费每档至少有两张新牌。低费可回收部队、拆陷阱或截走敌人本轮剩余法力。中费可利用阵亡支援、护盾条件与军道封锁。后期「层台换哨」为局部阵线恢复行动，「再鸣铜钟」在同一范围内为友军加盾并定身存活的普通敌军。

「回灯前哨」靠侦察、轮换和再部署抢位置，「余火公议」靠阵亡补给、反制和群疗维持阵线。自由对战可分别选择己方和对手预组。点击图鉴或编辑军势，按系列和费用查卡。

72 场三地图、先后手互换的 AI 对局共结算 20,115 次合法行动，28 张新牌均从正常手牌打出，两张十费新牌共打出 67 次。对均衡军势，回灯前哨 7 胜 5 负，余火公议 5 胜 7 负。灯曜守队和断阵重术仍明显占优。 [逐场结果](docs/afterglow-playtest-v043.json)

[实机玩法短片](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.43.0-dev/SigilsAndOaths-0.43.0-dev-Gameplay.mp4) · [十费铜钟的施法预估](docs/screenshots/v043-afterglow-bell.png)

## 0.42 · 战前操练

战前菜单的「实战教程」共三节，覆盖邻接部署、移动克制、援护与手牌伏设、局部施法与溅射。可以重练任一节，退出后返回原来的对局。设置能在战前、战斗或剧情中打开，支持 100%、115%、130% 剧情字号和简化战斗动效。游戏有两首原创音乐与九个事件音效，背景音乐和战斗音效分别可调。

原生 Windows 完成三课、全屏切换、音效播放与设置读回。练习前后的对局快照和战役存档一致。商店候选包包含四张商店图、四张库图、两个图标、五张 1920×1080 游戏截图和中英文说明。断阵重术的人类对战验收与 Steam 提审仍待完成。[Steam 素材与披露底稿](docs/release/steam/README.md)

Windows x64 预览包为 235,484,635 字节，来自源码提交 `390b1e7`。已经从独立目录用解压后的 EXE 原生启动。公开下载与本机构建一致，SHA-256 为 `210c093859f73294ed7cc22a11c6cf99d2e4b8bd1a0102a54cf2514dbbb6d592`。 [下载 0.42 Windows 开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.42.0-dev)

## 0.41 · 前线扩牌与三盏灯

前线卡池新增 8 张部队、10 张法术、3 张手牌陷阱和 3 张环境牌，覆盖 1–10 费。低费可以进场抽牌、设索或解缚，中费可以群体破盾、恢复生命、铺设军道。7 费「换班再击」恢复局部队伍的攻击机会，9 费「铜门誓卫」部署即援护，10 费「天炉坠火」最多覆盖 13 个格子，指挥官承受较低伤害。定向法术先检查施法中心是否在友军施法范围内。

在自由对战的战前菜单可选「逐岸先锋」「断阵重术」「灯曜守队」。点图鉴里的「仅看前线新卡」可浏览所有新增牌，也能在「编成军势」复制新预组后自行编辑。战场悬停能查看范围、伤害及护盾变化。[费用曲线实机截图](docs/screenshots/v041-warfront-curve.png)

三张地图、先后手互换的 36 场 AI 对局共完成 7,705 次合法行动，24 张新牌均实际打出，10 费牌打出 19 次。逐岸先锋和灯曜守队对均衡军势各 3 胜 3 负，断阵重术对四种对手共 22 胜 2 负。断阵重术的优势需继续实测，真人平衡仍待验证。[逐场记录](docs/warfront-matchups-v041.json)

日陨居民受困雨夜。选择疾行军令或回誓屏障加入起手，在 16 轮内依次接应 E4 灯棚、I6 石桥和 L8 高街。战后由玩家推动共同轮值、分段旁路或封池一季，居民返家、工班就业和实际供水各有结果。第十七章与终章合计新增 163 个正文页面，并为接力战和结局绘制了两张原创插画。

两种起手均通过合法行动获胜，已验证超时重试、战中恢复和三种结局重开。主线加分支及档案共 **113,485** 个去重可达正文汉字。完整路线为 **85,599–86,721** 个正文汉字，另有 5,558 字档案。实走的「共掌一灯」路线为 **85,866** 字。[测试、篇幅与截图](docs/narrative/finale-review.md)

Windows x64 预览包为 234,471,935 字节，来自源码提交 `1aeed08`。已核对 ZIP CRC、316 项包内资源及打包程序独立启动，公开下载与本机构建的 SHA-256 一致。解压后将 EXE 与 PCK 留在同一目录，双击 EXE 启动。SHA-256 为 `84c212841eedca0d860514527ca8f37c25a5a639efe36ae0ac9767c8dcf03722`。[下载 0.41 Windows 开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.41.0-dev)

## 0.40：桥上空桶

第十六章承接重铸与短套两种修阀决定。城东水车和北岸替件在东桥遭旧护运合同阻拦，新增原创16×12双桥战场与护车战斗。获胜只解除封路；战后可让护运队暂离桥上接受调查，或让一名自愿卸武装的护卫按搬桶车次领新工钱。拔销、射轮和旧欠饷继续分别调查。两路都继续送桶，塔未通过高压验收。

两份此前实际赢下暗渠战的第十五章结局存档，各以472次合法行动打赢东桥战，并在战中读档后到达不同终页；共1038项检查零失败。剧情继承576项、原生正文页面474项、地图呈现7项检查零失败。[第十六章编辑与验收](docs/narrative/chapter-16-review.md) · [两局结果](docs/chapter16-earned-results.json)。十六章加档案合计**102,769个去重可达正文汉字**；逐章最短路线相加约78,098字，单路线十万字和完整结局仍未完成。

[下载0.40 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.40.0-dev)。匿名公开下载224,590,114字节，SHA-256 `048ab98369bf5ea839a7b5fdd90c28ff74dd649bbb8fedcf91b8170cf54762cf`，与源码提交`f048460`的本机构建一致；ZIP CRC、304项PCK资源与独立程序启动已核对。解压后将EXE与PCK留在同一目录，双击EXE启动。本机也保留完整目录供验收。

## 0.39：阀下水痕

第十五章承接封漏或按刻度送水的次晨，磨坊、东街与塔门仍在争同一份水。旧轴借出或留在北岸、三种治理方案也会改变工班前的说话与行动。新坯截面有空穴，当众记废；旧内阀二次升压渗水后，工人沿预留撤路离开。玩家选择拆阀重铸两天，或做可拆短套、次日低压复试但推迟北岸替件一夜。两路今夜仍送桶，塔未通过高压验收。

两张新场景绘景沿用项目原创磨坊与工坊画面由原生图像生成工具编辑。十二条结构续章与两份此前实际赢下暗渠战的结局存档共3242项检查零失败；104个正文页面在 Godot 原生界面1005项检查零失败。[第十五章编辑与验收](docs/narrative/chapter-15-review.md)。十五章与档案合计 **100,313 个去重正文汉字**；这是所有可达分支合计，单条路线远未到十万，完整结局和真人平衡仍未完成。

[下载0.39 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.39.0-dev)。匿名公开下载223,264,389字节，SHA-256为`9ba02bea78371d5f0cc1678180a8338361bd77278b522b8db44c98810000f6a4`，与源码提交`0c1d6b5`的本地构建一致；ZIP CRC、301项PCK资源与独立程序启动已核对。解压后将EXE与PCK留在同一目录，双击EXE启动。

## 0.38：暗渠分水

第十四章承接夜巡的两条发现，战前分别给一张临桥木架或回流护印。原创16×12暗渠地图只有东西两座现成石桥，中央河面能用手牌临桥逐格开新路；护印伏设在友军身上，抵挡第一次敌方伤害法术或技能，不会被普通攻击耗掉。战斗要同时保护南岸量槽、跨河占住北岸闸位，连续守住两个己方回合开始。战后选择封石缝保磨坊，或按刻度送水入城并补偿三村；两种结果都进入存档。

两份第十三章实际续章存档分别进入新战斗，使用合法行动和生产敌军AI在第37、33回合获胜，战中读档一致；58段正文页面在原生Godot界面通过597项检查。固定开局有胜解，真人难度、更多种子和整条十四章连胜仍待验证。[第十四章编辑与验收](docs/narrative/chapter-14-review.md) · [两局合法胜利记录](docs/chapter14-earned-results.json)。

十四章与档案合计**93,428个去重正文汉字**，距十万字总量还差6,572字；单条路线更短。

[下载0.38 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.38.0-dev)。匿名公开下载218,960,277字节，SHA-256为`311111ca3740d95ed96afef9a5613b2ee9390050d5ad45783d8ccf6334050913`，与源码提交`2c1c9e5`的本地构建一致；ZIP CRC、296项PCK资源与独立程序启动已核对。

## 0.37：试转之夜

第十三章兑现北岸备件的去向：借轴会让磨坊停轮，城里必须补粮、交付替件并归还原轴；留轴让三村继续磨粮，城里则要等新铸轴退火与试压。两条路都只做低压试转，塔门尚未修好。夜间再选查上游或守塔，分别找到漏向废渠的石缝或渗入旧暗槽的铆钉，未查的一处留待后续。原创磨坊绘景与此前的工坊、东街、塔门画面已接入游戏。本章是战后承接，没有新增战斗。

三份此前真实打赢北岸战的存档各走两种夜间分派，六条续章990项检查零失败；95段对白、两种终页及选择在原生Godot界面通过916项检查，小窗口截图已目视核看。[第十三章编辑与验收](docs/narrative/chapter-13-review.md)。

十三章与档案合计**90,046个去重正文汉字**，距离十万字总量还差9,954字；单条路线更短。

[下载0.37 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.37.0-dev)。匿名公开下载212,509,505字节，SHA-256为`3c4599d4c46882d9be6305dc81cf74ca43a67804f79f99223e070aa85417c169`，与源码提交`18245e0`的本地构建一致；ZIP CRC、289项PCK资源与独立程序启动已核对。

## 0.36：一根轴的归属

第十二章在原创16×12北岸备件库地图上争夺F9测量位与K9装车口。两处同时连续驻守两个己方回合开始，或击退敌指挥官，才让工班开箱；复量确认备件仍需配衬套并试压。战后可借轴入城、承担北岸磨坊补给与归还义务，也可让轴留在北岸、带尺寸回城另铸。三种治理方案使用不同指挥官、套牌和期限，敌方伏设从手牌支付法力。

十二章与档案共 **85,371个去重正文汉字**，尚未达到十万。第十二章68段正文在 Godot 原生界面全部渲染，840项检查通过；模型48条继承路线29,881项通过。三份此前真实胜利存档各打赢一次新增战斗，战斗中重载并读到分支终页，624项检查通过。这证明三种指定开局有合法胜解，不代表单条从头十二连胜、真人难度或所有分支胜率。[第十二章编辑与验收](docs/narrative/chapter-12-review.md) · [实际胜局摘要](docs/chapter12-earned-results.json)。

[下载0.36 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.36.0-dev)。包来自源码提交`0138600`；匿名公开下载210,297,517字节，与本地构建一致，SHA-256为`2c2b287adca83d2596cadd397973b5c1190955c581548c030b78a3ae85e82088`。ZIP CRC、286项PCK资源与独立程序启动均已核对。

## 0.35：北岸有回信

新增第十一章正文与红瓦屋、旧渡头两张原创场景。罗明与孟绫分别讲出十七年前守桥官最后一次救援的亲见事实；艾琳确认父亲身故与安葬处，把是否读退信、何时补刻名字留给家人。塔门内阀的裂纹同时延长，北岸备件还需下一章实际核实与取得。第七章同行关系和第九章三种治理方案在本章各有条件对白。

十一章与档案共 **81,355个去重正文汉字**；第十一章119段正文在原生 Godot 页面全部渲染，1,361项检查零失败。三种治理方案从此前真实胜利存档进入本章，各读过112段并在独立进程恢复终页；模型测试24条继承路线、12,627项检查通过。固定模型路线十一战2,500次合法操作，读过1,110段对白、16次选择、60,044个汉字。它证明指定路线可达，尚不能说明真人难度或其他战斗分支胜率。[第十一章编辑与验收](docs/narrative/chapter-11-review.md) · [连续战役摘要](docs/continuous-v035.json)。

[下载0.35 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.35.0-dev)。包来自源码提交`c9e1d75`；匿名公开下载207,515,562字节，与本地构建一致，SHA-256为`ac8067c69dabdc6a90958a58880134258909ca563c96e6c49f6f276efdc32563`。ZIP CRC、283项PCK资源与独立程序启动均已核对。

## 0.34：双桥塔门战

第九章签下的共同轮值、分段旁路、封池一季，在第十章自动变成不同的指挥官、预组和期限。原创14×12塔门地图有两座石桥；在北岸 D9、K9 同时驻守两个己方回合开始的检查，或击败值守长，即可接管外阀。旧章的隔压/缓压、船坞材料所有权、林社授权方式会改变本章对白。胜利只取得外阀与桥头，内阀裂纹、供水费用与艾琳父亲的转运线索仍待后续章节查明。

十章和档案共 **74,422个去重正文汉字**；第十章88段正文全部在 Godot 原生界面渲染，1,050项检查通过。三份真实十胜存档分别接入新增战斗，原生操作213、98、165次均获胜，独立进程读回章末；合计1,516项检查零失败。固定模型路线从新战役走到第十章末，十一战2500次合法操作、998段对白、16次选择，当前路线读到53,561个汉字。它证明这些指定开局有合法胜解，不代表真人难度或其他分支胜率。[第十章设计与验证](docs/narrative/chapter-10-review.md) · [十一战摘要](docs/continuous-v034.json)。

[下载0.34 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.34.0-dev)。包来自源码提交`bd53bd3`；匿名公开下载202,462,792字节，与本地构建一致，SHA-256为`05bdd696cf3de7b652078117abca123618d93bef4999af9ece915e75e09dbf12`。

![共同轮值路线的塔门战胜利](docs/screenshots/v034-joint-gate-victory.png)

## 0.33：第九章的三种治理方案

第八夜之后，日陨居民先核算住处、工钱和水尺，远方代表随后到场。玩家在**三方与本地共同轮值、分段独立旁路、封存主池一季**之间选择；每种方案都写明供水、工期与谁承担代价。旧章的隔离或缓压、维洛的债务、赛菈的授权方式会改变对白。新增一张原创日陨外台背景。在0.33版本，第九章结束于塔门控制权冲突，尚未接入下一场战斗。

九章与档案合计 **69,452个去重正文汉字**；第九章158段正文的所有条件页面在 Godot 原生界面逐页显示，1442项检查通过。用此前实际十连胜的存档分别进入三种方案，三条路线均到达第九章末页并在独立进程读回。当前固定十战模型路线共924段对白、16次选择、2287次合法战斗行动，走到第九章现有终页；该路线实际阅读约49,401个汉字。三关由公开信息测试打法操控，其余己方及全部敌军使用生产AI；尚无真人完整试玩或其他战斗分支胜率证明。[第九章设计与验证](docs/narrative/chapter-09-review.md)。

[下载0.33 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.33.0-dev)。包来自源码提交`f0a18ea`；匿名公开下载199,831,800字节，与本地构建一致，SHA-256为`414a0c7c5d6aad51a2ea0081ce34e1af5aa8485f7adc4ce59b2bc8caf0c0cd06`。

![第九章小窗口下的三种治理方案](docs/screenshots/v033-governance-small.png)

## 0.32：从新战役连续走到当时的第八章终页

军道、救济、日陨隔离的一条固定选择路线，连续打完八章十战。原生 Godot 窗口实际点击799段不同对白、15次选项和2287次战斗行动，十战全胜；独立新进程继续战役后恢复同一终页，两进程5548项检查通过。泵房、苗圃、棋庭的己方使用只读取公开战场信息的集中目标测试打法，其余己方与全部敌方使用生产AI。这证明这条路线有合法胜解，不能推出真人玩家的难度或其他分支的胜率。

日陨隔离关保留12轮双点驻守目标，敌军从壁垒改为均衡；旧版已经开始的战斗仍可读档，失败重试采用当前编队。该路线实际读到约42,598个汉字，第八章终页仍为后续蓄能池冲突留了入口，第九、十章尚未写成。[十战逐场记录、操作策略与截图](docs/continuous-campaign.md)。

[下载0.32 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.32.0-dev)。发行包来自提交`35ac83a`；匿名公开下载197615362字节，与本地构建一致，SHA-256为`3fe558c27013be1cff4b665c7211f47139c80524011e76e11d04c6a136c5589d`。

![第八章终页：新的蓄能池议题](docs/screenshots/v032-continuous-ending.png)

## 0.31：两条第二章路线进入第四章

救济双桥关改用均衡守军，保留12轮和双点连续驻守；押运队关改用壁垒己方军势。旧战斗继续沿用原编队，失败重试采用新版。两处改动都有固定开局的胜败对照和存档兼容检查。

从「新战役」开始的救济路线已在原生窗口真实读过262段不同对白、9次选择并操作七战1858次：前六战获胜，第七战第四章泵房失败。两个独立进程共4517项检查通过，包括失败存档恢复与重试。「先送种子」路线也在模型诊断中六胜后于泵房失败，尚无对应七战原生验收。泵房另有从正常初始资源出发的单关测试打法获胜，不能视作连续战役通关。[连续流程与逐战证据](docs/continuous-campaign.md)。

[下载0.31 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.31.0-dev)。发行包来自提交`1c38a28`，匿名公开下载的197614678字节与本地构建一致，SHA-256为`595efbc09432f3afc9b7ac52a2ef94f45abb090f6013bea4322fe9e222b725e3`。

![救济双桥实际驻守胜利](docs/screenshots/v031-continuous-c02_relief_bridge-victory.png)

## 0.30：首章两战连通到第二章

桥头关的固定敌军配置由壁垒改为均衡，并加入单桥集结、医师与弓手威胁的战前提示。原来的壁垒配置下，两种公开信息测试打法都失败；新配置下两种都获胜，但常打到第25–31轮，仍需真人试玩和节奏调整。已经开始的旧桥头战可继续旧军势，失败重试才采用新配置。

从「新战役」第一句开始的实际原生窗口，连续点击82段不同对白、4次选择及三场总计755次战斗行动：首章军道、桥头获胜并进入第二章，救济双桥战在期限时失败。两个独立原生进程1801项检查通过，失败存档可重开且不重复发放前两战结果。「先送种子」分支的模型诊断走到第二章第四战才失败，尚无四战原生连续验收。[完整流程与失败记录](docs/continuous-campaign.md)。

[下载0.30 Windows x64开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.30.0-dev)。发行包来自提交`17b0aa3`，公开下载的SHA-256与本地构建一致。

![新战役连续流程的首章桥头关胜利](docs/screenshots/v030-continuous-c01_bridge-victory.png)

## 0.29：从手牌伏设，围绕前线反制

新增 **4张法术、1张地形环境牌、3张陷阱**。锚索伏阵能在敌军主动经过时中断移动，余烬地雷造成受天气影响的火焰伤害，回誓屏障在受保护友军实际承受普攻前展开护盾。陷阱从手牌支付费用后进入伏设区，触发、被拆除或失效后弃置；遵守友军3格、法师4格的施法范围，公开前对手看不到具体牌名和位置。

破阵谕火破盾后造成伤害，同行祷雨提供十字范围群疗，净途符解除定身，寻痕灯探查并拆除伏设，林息落种把局部地格改成森林。0.29 版可在遭遇战选用 **「誓痕伏阵」** 预组，或将新牌加入自定义套牌。新卡面由原生 image_gen 生成并保留来源记录。

125项扩展规则检查通过，21个不同开局的自动对局没有非法行动，也没有触及行动上限；其中18场新旧预组对战为新预组5胜13负，另3场为镜像对局。它们验证结算与运行，整体数值仍需调整和真人试玩。正文仍为60,703字，完整连续战役未完成。[新卡、触发顺序与验证范围](docs/card-expansion.md) · [0.29 Windows开发预览版](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.29.0-dev)。

原生界面夹具55项检查通过；从未经修改的30张预组开局，实机点击完成173次行动、27个半回合（界面第14轮）的遭遇战，458项检查通过。下图分别为真实组牌窗口与该场实际终局。

![陷阱分类与三张手牌伏设卡](docs/screenshots/v029-trap-deck-editor.png)
![新预组对旧预组的一场实机遭遇战终局](docs/screenshots/v029-expansion-match-result.png)

此前防御决策修正与北坞原生续战记录见[0.28历史验证](docs/defensive-decisions.md)。

## 历史0.26：两条日陨路线可通关

隔离路线完成两点驻守，缓压路线击败守机管事；两关都在正式资源下验证了原生退出、重开与战后衔接。战前页现在先显示目标，小窗口也能直接读到建议和出征按钮。

两场共374合法行动，1080项原生续战检查通过；旧四场败局完整保留。它们证明这两关存在合法获胜路线，整体平衡和十战连续通关仍待验证。[实机与验证记录](docs/sunspire-playthrough.md)。

![日陨两点驻守实际获胜](docs/screenshots/v026-c08_isolate-victory.png)

## 第八章：长昼的第八夜

掉进水里的灯让工班停下脚步。伊瑟发现他们正在用自己签过的总图，维洛则在旧炉坊见到了认识师父的人。玩家要在拆掉新管、让井泵轮班，与牺牲旧模、用冷却池缓压之间选择；两种损失都会留在战后。

新增 **8,079正文汉字**、两张原创场景与两种战斗路线。八章连档案已写 **60,703字**，1,031段章节正文已逐页原生渲染；累计49,152条选择路线，每条十战。0.25的四场败局已保留，0.26另验证两条集中推进的原生获胜路线；整体难度仍在评估。完整连续战役、外部阅读与十万字全文尚未完成。[第八章编辑、美术与验证](docs/narrative/chapter-08-review.md)。

![两种供水方案的实际选择](docs/screenshots/v025-pressure-small.png)

上一章的居民回访、三条营地关系与昼夜场景见[第七章](docs/narrative/chapter-07-review.md)。

## 0.23：移动后的站位

AI现在会考虑部队让出的格子和新堵住的路口。13关固定种子诊断保留全部胜败，927项相关回归和15,189项独立重放通过；新版种粮守桥在两个真实进程中完成88行动、保存退出、读档获胜与战后衔接，268项原生检查通过。仍有长局和约0.52秒决策峰值，完整战役与真人平衡尚待验。[修改与实机证据](docs/ai-occupancy.md)。

## 历史版本的据点争夺与续战

AI会抢点、留守，并用击退、法术和援护争夺驻守进度；现在也会衡量新兵部署风险，让有价值的治疗优先于微量攻击。第二章救济与种粮两条守桥路线已在真实窗口从初始资源获胜，途中退出、新进程读档后敌军继续行动，胜利后进入对应剧情并保存。

![第二章救济路线的实际驻守胜利](docs/screenshots/v018-c02_relief_bridge-victory.png)

首章桥关现也有一条集中走左桥的获胜路线：敌军、资源和牌序保持原样，260个合法行动后击败守备官，并完成两个独立原生进程的退出续战。这个测试用玩家策略不作为游戏内自动战斗。此前章节仍用叙事夹具跳过，不能当作连续战役通关；旧失败局面全部保留，普通战斗仍有长局。[首章桥关证据](docs/bridge-playthrough.md) · [第二章守桥与历史诊断](docs/tactical-survival.md)。

## 第六章：棋庭旧印

艾琳终于见到老师和父亲停职令的原本。罗瑟解释当年的选择，却必须先回答这一次扩大取水命令的责任。玩家决定当晚公开有害条款，或让代表监督限时质证；原件留馆，结果都真正送到庭外的人手里。父亲的家书另有一个私人选择：独自读，或者请同伴留下。

![艾琳读家书：新的对白姿态](docs/screenshots/v022-family-letter.png)

0.22里程碑本章新增 **7,109正文汉字**，当时六章连档案已写 **42,481字**；8,192条累计选择路径，每条九战。原生检查已覆盖623段章节正文，完整普通难度连续可达仍待验。本轮83,576项相关模型和6,562项原生检查通过；棋庭正常资源诊断败局完整保留，420项独立重放通过。[第六章编辑、美术与验证记录](docs/narrative/chapter-06-review.md)。

0.22.0-dev的第五章清渠路线已完成正常资源下的原生胜利、退出重开与战后衔接，两个独立进程421项检查通过。[清渠路线实机证据](docs/channel-playthrough.md)。

## 第五章：水从哪里来

赛菈赶回林社，发现自己的代行旗已被撤下。先保高坡苗床，就要替下游多运一夜水；先清支渠，就须割弃部分缺水苗。母亲不会替她承担表决，打赢渠口也不会自动换来授权。水路处理后，她可以接受本地共签的有限续任，或留下代行印，以见证者继续同行。

![第五章分水选择：1008×700实机](docs/screenshots/v021-water-small.png)

本章新增 **7,290个正文汉字**，单路线5,784–5,839字，两项选择与一场分支战斗。0.21里程碑五章累计2,048条选择路径，每条八战；连档案已写 **35,372字**。493段章节正文已完成原生页面检查；正常难度连续可达仍待验，保守已交付统计保持5,558字。21,730项关联模型检查和4,716项原生检查通过。新关卡固定种子诊断一胜一败，252个行动均保留并独立重放，不能据此称已平衡。[第五章编辑与验证](docs/narrative/chapter-05-review.md)。

## 部队技能与战斗动画

选中己方普通部队，点击地图上方技能按钮或按 **Q**；需要选目标的技能会显示高亮，右键/Esc可取消。六技能均消耗1法力，每单位每回合一次，新兵不能使用。

| 部队 | 主动技能 |
| --- | --- |
| 誓约步兵 | 誓约坚守：自身护盾至少变为3，不叠加 |
| 铁壁枪卫 | 铁壁援护：至下次己方回合，替上下左右相邻友军承受普通攻击，包含指挥官 |
| 逐风骑士 | 疾风再动：已移动、未攻击时再走最多2点地形费用，保留攻击机会 |
| 暮林游侠 | 精准射击：普通攻击伤害+1，遵守射程、浓雾、援护与反击 |
| 星火术士 | 星火迸发：自身2格内单体3点火焰伤害，受天气影响，无视防御但不穿护盾 |
| 晨光医师 | 战地急救：治疗自身2格内一名受伤友军3生命，不能超过上限 |

除骑兵再机动外，技能会结束该单位的移动与攻击。定身阻止再机动和枪兵接应。援护不拦截法术或反击；多个守卫由较早部署者接应，不连锁。守卫使用自己脚下的防御地形，反击按原位射程判断，阵亡时不向被保护者溢出伤害。

攻击预估会指出实际承伤的守卫。战斗表现包含近战突进与斩击、箭矢和法术飞行、援护拦截、命中、克制提示及反击；规则只结算一次，动画不改棋子真实位置或重复扣血。六兵种与三指挥官共九角色，各有准备、出手、收招三张原创姿态。援护与防护技能先举盾，反击按独立时间线播放；法术牌由合法范围内的友军呈现施法，天气由指挥官呈现。当前尚无完整行走循环或独立全屏战斗过场。

![三兵种九帧动作与棋盘尺寸对照](docs/screenshots/melee-pose-gallery.png)

[查看近战姿态、左右出手与援护实机演示](docs/screenshots/melee-poses.mp4)

![枪兵援护与精准射击的实际伤害预估](docs/screenshots/spear-guard-forecast.png)

[查看实机技能与战斗动画演示](docs/screenshots/unit-skills-combat.mp4)

选择法师、医师或目标型数值法术时，悬停高亮目标可查看结算后的生命与护盾。治疗量按上限计算，并在生命条上显示绿色预估段；范围法术按坐标列出实际受影响的敌军。天气、指挥官火焰牌加成和护盾吸收都计入数值；法术不会触发枪兵援护或普通反击。

治疗采用绿色光迹与十字，防护采用盾形效果，火环显示实际五格十字范围。最后一击先完成命中和击破表现，再显示胜负面板；重开会清理旧效果。

[查看约20秒法术预估与终结一击演示](docs/screenshots/spell-feedback.mp4)

<details>
<summary>查看治疗与群体法术预估</summary>

![治疗上限与绿色生命条预估](docs/screenshots/healing-target-preview.png)
![按坐标列出的群体伤害预估](docs/screenshots/area-spell-preview.png)

</details>

## 共誓档案与长篇战役开发

战前页点击「共誓档案」，可阅读三位指挥官、六位部队队长、六处战场，以及盟约、纹章与长昼之灾的背景。档案复用原有人物肖像与全身立绘，阅读时暂停本地战斗，Esc返回菜单。

![艾琳人物档案实机](docs/screenshots/lore-warden.png)

档案已接入18篇、52段，去重后为 **5,558个中文正文汉字**。标题、摘要、按钮、设计稿与提示词不计入。完整目标是群像战争史诗、人物羁绊与适量感情线，至少十万字可达正文。

首章「河门来信」现有 **5,820个正文汉字**、三次选择和八条路线组合。军道与河岸路线带回不同证据，每条路线连接两场战斗；胜利后才写入对应事实，失败保留重试点。单条路线正文为4,065–4,197字。菜单已接入「新战役」「继续战役」，剧情页提供已读回看和保存；**0.16.0-dev已验证新战役、回看、选择与跨章按钮，并逐页检查原生渲染；测试用胜利夹具到达后续章节，正常难度通关仍待验。** 新正文暂不计入完整可达交付量。

第二章「两岸的粮单」现有4,914个正文汉字，承接首章八种事实组合，再作运粮先后与核验方式两次选择，共32条累计路径，每条路线两战。救济优先由赛菈带守备军势，种粮优先由艾琳带均衡军势；守桥关要求D5、I5两格在己方回合开始时连续两次都有友军，最多12个完整轮次，击败敌指挥官也可胜利。第二战由维洛打通交接所。跨章保存保留已读历史与原有事实，写入失败不切章；对白使用稳定编号，插入或重排前文不会把新格式存档移到别句。**三章正文页面与跨章按钮已有原生检查；第二章两条守桥路线已实际获胜、保存与继续剧情，首章桥关和完整连续通关仍待验。**

战役自动槽现保存对白、选择与**完整战斗局面**：棋盘、牌序、技能/援护/定身、天气、资源、计时及随机数状态。动作结算后保存，活动战斗每5秒补存计时；菜单和正常退出也接入保存。跨进程恢复与继续行动已通过纯逻辑检查；0.17.0-dev在风口接应中完成两个原生进程的退出/读档/敌方AI恢复，并继续获胜进入剧情。保存失败会保留旧档并提示；新版本或规则不兼容的存档不会被自动覆盖。自动槽现为v3，兼容v1剧情档与v2完整战斗档；没有中途棋盘的旧档仍从战前开始。

切换自由对战会保留进行中的战役局面，返回时继续。意外终止可能丢失最近保存间隔的计时；备份与文件刷新不能保证突然断电时保住最新一次写入。敌方守备仍使用独立名称和临时工事图标，沿用既有职业规则，专属敌军美术待制作。

0.15.1-dev依据`chinese-novelist`写作流程重写两章：补入人物私心、合作摩擦、旧债与证人过失，删减反复的核验说明和旁白说教。189条文本保留稳定ID与分支；前两章正文由13,321字压缩为10,734字，该次改稿后连同档案共16,292字。旧档可续接，但已读回看显示修订稿，建议从首章重读。[改稿选读](docs/narrative/reading-sample.md) · [写作基准与审读记录](docs/narrative/editorial-review.md)。

第三章「风过断脊」已接入：芙蕾面对封井旧事，莉希亲手交信，主队选择保留人工检修廊或封廊绕山。前者由艾琳带壁垒军势守E6/H5，连续两次、限10完整轮；后者改用锋线突袭，击败押运指挥。两路记录不同补给后果。第三章5,766字、单路线4,805–4,851字；三章累计128种选择路径，每条共五战；该阶段总已写正文连档案22,058字。

![第三章芙蕾对白实机](docs/screenshots/chapter3-frey.png)

![断脊隘口驻守进度检查](docs/screenshots/chapter3-control-progress.png)

0.16.0-dev通过1,520项相关纯模型检查与2,264项原生界面检查，修复了剧情工具栏挤成竖条及目标进度未进入实际顶栏的问题。上图驻守部队由测试夹具放置，用于检查规则结算与可见进度，**不是正常难度通关截图**。原生检查覆盖261段对白和3段章末，但可通关、数值平衡、剧情吸引力与全游戏十万字目标仍未完成。[第三章编辑与验证记录](docs/narrative/chapter-03-review.md)。

[正文统计](docs/narrative-audit.json) · [叙事方向](docs/narrative-direction.md) · [完整战役验收计划](docs/plans/steam-campaign.md) · [Steam发行准备状态](docs/release/steam-readiness.md)

![远程部队动作](docs/screenshots/ranged-pose-gallery.png)
![指挥官动作](docs/screenshots/hero-pose-gallery.png)

第四章「港口不眠」新增 **6,024个正文汉字**、两场港口战斗、船工安置与欠饷处置两次选择。返潮船上的人真正下船，旧炉坊图样的来源得到解释；选择决定后续住处、巡诊安排及维洛剩余权益，不用一场胜利抹掉坏粮与未结款。第四章单路线5,147–5,258字，四章累计512条选择路径，每条七战。该里程碑连档案已写 **28,082字**，原生已渲染四章360段正文22,524字。

![第四章：船工获救后](docs/screenshots/v020-harbor-open.png)

第四章及关联模型检查6,325项、四章原生页面/按钮检查3,085项通过；港口关卡验证了真实入场，尚未完成正常资源通关。0.20.0-dev新增七张专用背景，并完成3,455项新版原生页面检查与5,667项相关模型检查。配角肖像、同伴生活姿态与前三章专用背景仍待制作。[第四章编辑与验证记录](docs/narrative/chapter-04-review.md)。

## 快速开始

需要 **Godot 4.7.2 标准版**（无需 .NET）。仓库不包含引擎二进制、导出成品或本机缓存。

```bash
git clone https://github.com/yifanchen12/sigils-and-oaths.git
cd sigils-and-oaths
```

Windows x64 发布附件包含 MSI 安装包和 ZIP 便携包。下载 MSI 可双击安装。下载 ZIP 则先解压，把 EXE 和 PCK 留在同一目录，再双击 `SigilsAndOaths.exe`。 [Windows 下载与发行附件](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.77.0-dev)

从源码运行的步骤如下。

1. 从 [Godot 官方下载页](https://godotengine.org/download/windows/)获取引擎；当前工程验证版本及官方归档地址见 [`docs/engine-download.json`](docs/engine-download.json)。
2. 在 Godot 项目管理器中导入根目录的 `project.godot`，等待资源导入完成。
3. 按 **F5（运行项目）**，在战前页选择地图、指挥官与套牌，然后出征。

也可以用命令行启动，下面的 `godot` 表示你的 Godot 可执行文件：

```bash
godot --editor --path . --import
godot --path .
```

Windows 用户也可把官方压缩包内的图形版与控制台版引擎放入 `.tools/godot/`，保留 `Godot_v4.7.2-stable_win64.exe` 和 `Godot_v4.7.2-stable_win64_console.exe` 文件名，再双击 `play.cmd`；`edit.cmd` 打开编辑器。只下载仓库、没有安装引擎时，启动脚本不会自动下载。

## 第一局

1. 点击部队牌，再点击友军上下左右相邻的青框空格部署。每方最多6支普通部队，指挥官另外计算。
2. 新兵下个己方回合才能行动。选中部队，蓝点表示可移动位置，赤框表示可攻击目标；一般可先移动再攻击，攻击后不能移动。
3. 悬停可攻击敌军可看预计伤害、反击与双方剩余生命。存活且射程足够的目标会反击一次。
4. 每回合增加并回满法力，最多10点。用法术和英雄技能支援前线，在90秒内完成行动。
5. 击败敌方20生命的指挥官获胜。指挥官不能主动移动，但可被换位；牌库抽空后会受到递增疲劳伤害。

游戏内“玩法说明”包含完整规则。编辑军势可保存一个自定义套牌：30张、同名最多4张、至少1张部队；自定义己方对阵均衡AI。

| 操作 | 按键 / 鼠标 |
| --- | --- |
| 出牌、选择部队与目标 | 左键；1–8选择手牌 |
| 取消选择 | 右键 / Esc |
| 结束回合 | 空格 / 界面按钮 |
| 缩放地图 | 滚轮 / + / − |
| 拖动地图 | 中键 / Alt + 左键 |
| 适配全图 | Home |
| 查看精确地形网格 | G |
| 所选部队主动技能 | Q / 技能按钮 |
| 切换战场布局 | Tab |
| 键盘操作棋盘 | 方向键 / Enter |

图鉴、规则或战前菜单打开时，本地回合计时与AI暂停；战斗中更换地图、指挥官或套牌会开始新对局。

## 六张战场

| 地图 | 主要地貌 |
| --- | --- |
| 暮林边境 | 林地、迂回道路、岩山、高地与恢复遗迹 |
| 双桥河谷 | 横贯战场的河流与两条桥梁通路 |
| 日陨遗城 | 沙地、台地、稀疏树林与遗城工事 |
| 断脊隘口 | 岩山阻挡、狭窄缺口与松林 |
| 古堡棋庭 | 石铺装、堡垒、庭院高地与遗迹 |
| 碧潮港湾 | 中央水道、双桥、港口堡垒与岸线 |

地图绘制图与规则网格独立；精确通行、射程和选取以游戏规则与高亮为准。造路和筑垒会实时替换对应格子的地形外观。位置导图、源图提示词与人工核对记录见 [`docs/map-art-audit.md`](docs/map-art-audit.md)。

## 开发与校验

规则统一经过 `scripts/battle.gd`：界面和AI提交相同格式的合法动作。卡牌、英雄、套牌和地图使用Godot Resource配置；地图、卡面、棋子与HUD表现不负责修改规则。AI使用公开棋盘与自己的手牌，不读取敌方手牌内容或牌序。

```text
data/          卡牌、地图、指挥官与套牌配置
scripts/       规则、AI、界面与表现
scenes/        Godot主场景
assets/art/    角色、卡面、地图原图与来源清单
tests/         规则、完整AI对局及真实窗口交互检查
tools/         地图导图、核对图及诊断工具
docs/          实机截图、验收与开发记录
```

本机 **Godot 4.7.2 / Windows / Compatibility** 验证：0.13.0近战姿态274项、远程/施法姿态363项、档案界面122项、原有界面257项、法术反馈56项、效果预估134项、施法与计时28项均通过，共1,234项。六技能规则、完整AI对局和地图专项保留各自实际验证版本，详见 [`docs/validation.md`](docs/validation.md)。这些检查不等同完整战役通关或Steam审核。

0.14.0-dev另做首章图、存储、跨进程恢复和会话到真实战斗规则的无窗口检查，回归六技能、效果预估与回合计时。测试中的短战斗使用可控局面验证结算，不能当作正常难度通关或平衡结论。新界面仍待原生验证。

0.14.1-dev完整存档新增及关联回归共485项通过，含190项快照、31项存储、204项会话、41项迁移/中途保存、两个独立进程的2+17项检查。恢复后的抽牌、AI决策及后续随机数与独立基线相同；没有新增图形验收或完整AI平衡样本。详见[完整战斗存档计划与边界](docs/plans/battle-save.md)。

0.15.0-dev新增稳定对白编号、两章衔接与守桥目标；本轮1,533项无窗口检查通过，包括两组独立进程恢复，主脚本仅解析通过。前两章共173段候选正文，仍需图形与正常流程验收。[第二章验收范围](docs/plans/second-chapter.md)。

```bash
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/test_battle.gd
godot --headless --path . --script res://tests/test_unit_skills.gd
godot --headless --path . --script res://tests/test_effect_forecast.gd
godot --headless --path . --script res://tests/test_story_runner.gd
godot --headless --path . --script res://tests/test_story_cursor.gd
godot --headless --path . --script res://tests/test_campaign_chapters.gd
godot --headless --path . --script res://tests/test_control_objective.gd
godot --headless --path . --script res://tests/test_chapter_resume.gd -- --write
godot --headless --path . --script res://tests/test_chapter_resume.gd -- --read
godot --headless --path . --script res://tests/test_campaign_store.gd
godot --headless --path . --script res://tests/test_campaign_store.gd -- --write
godot --headless --path . --script res://tests/test_campaign_store.gd -- --read
godot --headless --path . --script res://tests/test_campaign_session.gd
godot --headless --path . --script res://tests/test_battle_snapshot.gd
godot --headless --path . --script res://tests/test_battle_save.gd
godot --headless --path . --script res://tests/test_battle_save.gd -- --write
godot --headless --path . --script res://tests/test_battle_save.gd -- --read
godot --path . --script res://tests/test_ui.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_forecast.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_map_art.gd --resolution 1440x1000 --audio-driver Dummy -- --complete
godot --path . --script res://tests/test_unit_skills_ui.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_feedback_polish.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_action_poses.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_cast_poses.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_lore_book.gd --resolution 1440x1000 --audio-driver Dummy
python tools/audit_narrative.py
```

界面、预估、地图和技能窗口检查需要真实图形窗口。初版规则与开发命令见 [`docs/development.md`](docs/development.md)；新增技能以本页及游戏内说明为准。

## 当前边界与美术来源

- Windows x64 单机开发版使用 MSI 安装程序及便携 ZIP。解压 ZIP 后，从同目录双击 SigilsAndOaths.exe。 [Windows 下载与发行附件](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.65.0-dev)
- 远程攻击和法术目前不检查视线。AI对局诊断不能代替真人竞技平衡测试。
- 自定义套牌只有一个本地槽，保存于Godot的 `user://custom_deck.json`，不随仓库上传。
- 战役只有一个本地自动槽及上次有效备份，位于 `user://campaign_autosave.json`；新战役会先要求确认替换进度，存档不随仓库上传。
- 本项目使用AI辅助编程、原创图像生成与叙事创作。叙事为开发时固定的文本，游戏运行不调用实时生成服务。角色采用日式赛璐璐方向，全部设定为成年人；地图与卡面原图、完整提示词及生成来源见 [`assets/art/manifest.json`](assets/art/manifest.json)。美术源PNG保留原样，UI文字、数值、网格和高亮由Godot绘制。
- 欢迎通过Issue反馈复现步骤、窗口尺寸、地图、指挥官和遇到的问题；报告中无需附任何账号、密码或本机个人文件。

## 许可

项目代码采用 MIT 许可。Kevin MacLeod 的两首配乐采用 CC BY 4.0。Windows 下载内附引擎声明和音乐署名。 [项目许可](LICENSE) · [音乐署名](assets/audio/MUSIC-CREDITS.txt) · [Godot 许可](https://godotengine.org/license/)
