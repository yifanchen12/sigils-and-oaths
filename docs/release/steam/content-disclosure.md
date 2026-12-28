# 内容披露与来源清单

0.79.3 使用 ImageGen 参照本项目已有立绘，重绘西珀与芙缇两名成年角色的全身像，更新两张卡面。两位的战场棋子沿用原图。AI 辅助编写牌库取景逻辑、回归检查与说明。没有新增音频、剧情或运行时生成服务。生成记录见 [角色制作清单](../../../assets/art/characters/v3/production.json)中的 redraw_0793，商业使用条件与参考来源仍待人工核验。[本版 344 条核验记录](../rights-v0793.csv)

0.79.2 使用 AI 辅助编写战术指引、简报提示、战场布局与测试。新增三张第十四章实机截图，沿用已有美术及音频，支援建议只读取本机可见战况和合法技能列表。没有新增运行时生成内容。[发行核验表](../rights-v0792.csv)的授权状态均留待人工审阅。[本版说明](../v0792.md)

0.79.1 使用 AI 辅助开发首战提示、战败后的配装建议、卡面取景和测试。三张新截图和首战录像来自 Windows 实机，沿用现有立绘和配乐。运行时只读取本地规则和固定文本。附[逐项核验表](../rights-v0791.csv)，状态均为待核对。哈希和制作记录用于定位，商业使用授权需单独审阅。[本版说明](../v0791.md)

0.79.0 使用 AI 辅助编写阵亡预览、战斗提示、第八课文案和测试，并修正已铺军道的地图显示。三张截图与第八课录像取自 Windows 发行包，沿用已有插画、项目内的地图、角色和声音。没有新增生成式图片或音乐，游戏运行时不调用生成服务。[本版说明](../v079.md)

0.78.1 使用 AI 辅助调整电脑对手的指挥官技能决策、编写测试和校订文案。三张商店截图取自本版 Windows 游戏包。沿用原有图片、剧情和音频。运行期间由本地规则计算行动，不调用生成服务。[本版说明](../v0781.md)

0.78.0 使用 AI 辅助开发战斗界面、费用提示、军备建议及测试。沿用已有角色立绘、地图和剧情场景。新增两张 Windows 实机截图。没有新增生成式图像或音频，游戏运行时不调用生成模型。[临阵军议](../v078.md)

0.77.0 使用 AI 辅助撰写第七课教学文案、开发换防练习、调整战术提示和测试兼容性。教学局面取自第二章驻守机制，使用已有角色和地图。两张新商店候选图均为 Windows 教程原画面。没有新增生成式图片或音频，游戏运行时不调用生成模型。[换防说明](../v077.md)

0.76.0 使用 AI 辅助开发指挥官技能、敌方决策、技能预览、兼容性检查和对战测试。沿用项目内已有插画和配乐。本版新增的两张商店候选截图取自 Windows 游戏内的自由对战，未对画面作合成处理。未新增生成式图片或音频，运行时不调用生成模型。[月下归队](../v076.md)

0.75.0 使用 AI 辅助撰写、审校米芮人物篇，开发双人物篇入口、存档校验、海面着色器和测试。诊室、立绘和港城沿用既有项目插画，海面和船尾发光由游戏内的着色器绘制。本次没有新增生成式图片或音频，也没有玩家端模型调用。[版本说明](../v075.md)

0.74.0 在开发中使用 AI 辅助编写第四章任务简报、战术提示、抽牌预警、商店文案及相关程序和测试。未新增生成式图像、音乐或剧情章节。两张新增商店截图来自发行包实机，保留游戏内原有的立绘、棋子和地图。战斗预览和对手行动由本地代码计算。游戏运行时不调用生成服务。[版本说明](../v074.md) · [东岸增援](gameplay/45-east-bank.png) · [南桥交战](gameplay/46-defend-bridge.png)

0.73.2 新增的敌将定位入口复用 0.73 的敌将图集。桥头起手与战术提示由本地规则计算。未新增生成式图像、音乐或剧情正文。[实机截图](../v0732.md)

0.73.1 为已经读过的文字增加本地检索和章节菜单，修复旧卡名干扰旁白的问题。没有新增剧情正文、生成式图片或音频。检索只在本地存档的可见内容上运行。[版本说明](../v0731.md)

0.73 在开发期间用内置 image_gen 生成两张 1254 × 1254 原创图集，内含 17 名敌将的半身头像与一枚通用守备徽记。模型版本未由工具返回。两张原图不经外部拼贴，游戏按角色名称裁出单幅，用于战斗界面和棋盘圆形标记。战术指引只查询本地规则，不调用生成服务。本版没有新增剧情正文或音乐。[图集 A 提示词](../../../assets/art/prompt-rivals-a-v073.txt) · [图集 B 提示词](../../../assets/art/prompt-rivals-b-v073.txt) · [图集来源与哈希](../../../assets/art/manifest.json)

0.72 六册封面按实际牌表选取既有部队立绘和场景图，名称、费用和张数由 Godot 控件绘制。两张新增商店候选图来自发行包实机，四册示例由现有预组存成。0.71.1 与 0.72 没有新增生成式立绘、剧情正文或音乐，游戏不接入运行时生成服务。自选与套牌栏均使用本地进度，不涉及支付。[套牌说明](../v072.md)

0.71 新增一张用于首页与招募的原创晨港背景。开发期间以会话内置 image_gen 生成，未提供具体模型名称。保留生成原图，游戏内由 Godot 裁景、叠加已有角色与可操作控件。招募使用本地既有卡牌，游戏运行时不调用生成服务，不涉及支付。[原始提示](../../../assets/art/prompt-home-harbor-v071.txt) · [来源和校验值](../../../assets/art/manifest.json)

0.70新增独立洛恩人物篇正文和一张原创货棚／面包铺背景。正文经AI辅助串行创作、独立代理编辑与修订复查；人类整篇阅读反馈尚未完成。背景用会话原生image_gen制作，模型名称未由运行时暴露，原始PNG直接复制入工程，没有运行时生成服务。[生成提示](../../../assets/art/narrative/personal-lorn-prompt-v070.txt) · [制作清单](../../../assets/art/manifest.json) · [编辑记录](../../narrative/personal-lorn-plan.md)

0.69新增一张由会话原生image_gen在开发期间生成的夕照要塞背景，具体模型名称未暴露；原图直接进入工程。现有原创角色与场景插画组成新首页，文字/图标/控件由Godot绘制。新增未修改的Adobe思源宋体CN SemiBold 2.003（SIL OFL 1.1），字体与许可本地随包提供；没有运行时生成服务。[设计来源](../home-design-v069.md) · [图片提示词](../../../assets/art/prompt-home-sanctuary-v069.txt) · [字体来源及SHA](../../../assets/fonts/sources.json)

0.68起手准备界面沿用已有卡牌立绘、军械营地背景与原生Godot控件。本轮没有新生成图片、增加叙事正文或加入运行时生成服务；只新增换牌、保存与界面逻辑。[本版说明](../v068.md)

面向 Windows 0.79.2-dev，保留历版制作记录。此表用于核对送审版本实际文件和商店页面。提交内容调查和确定地区评级需要发行方查看最终构建与 Steamworks 表单。Steamworks 把开发期间生成并交付给玩家的内容与运行中生成的内容分别调查。 [Steamworks 内容调查](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)

0.67 为营地大厅新增一张原创河谷城堡露台背景，使用会话可用的原生图片生成工具在开发期间生成，工具没有向会话暴露具体模型名称。1672×941输出原图直接保存到工程，Godot运行时按窗口比例裁切覆盖；背景不包含菜单文字或人物。大厅将已有成年指挥官立绘与该背景组合，章节状态、文字、切角导航、原创线形图标、悬停和键盘焦点由Godot代码绘制，不使用运行时生成服务。Fire Emblem Heroes、Hearthstone与Langrisser的官方资料仅用于研究布局和表现原则，第三方商业游戏图片未加入资源。[本版改动与参考](../v067.md) · [完整背景提示词](../../../assets/art/prompt-home-camp-v067.txt) · [原图文件](../../../assets/art/home-camp-v067.png) · [来源文件名、尺寸与SHA-256](../../../assets/art/manifest.json) · [原生界面绘制](../../../scripts/home_lobby.gd)

0.64 对 84 张成年角色立绘及 84 个 Q 版棋子进行多余肢体目视检查，使用内置图片生成工具修正「拾灯·露弥」「靛门判官·泽恩」的完整立绘与「续命灯·芮莎」的 Q 版人物。修正图在开发期间生成，随本地资源载入。资源准备脚本同时清理完全透明像素中的残留颜色；其余 82 张完整立绘的可见像素保持一致。单张修正源图、提示词、文件名与 SHA-256 已追加到角色制作记录。 [0.64 改动](../v064.md) · [逐图检查](../anatomy-v064.json) · [修正前后](../anatomy-v064.webp) · [本版全部角色](../cast-v064.webp) · [制作记录](../../../assets/art/characters/v3/production.json)

本版抽牌演出使用现有本地卡图，由 Godot 绘制卡背、边框、翻面与移动；界面主题和 81 张部队卡的取景也由项目代码控制，没有增加运行时图像生成。对外抽牌动图由正常战前菜单开局后的 42 帧原生渲染画面缩小至 960×540 制作。源工程的检查见本页链接记录；Windows 发行包的原生复验和实际资源来源见 Release 附件 [release-verification-v064.json](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.64.0-dev/release-verification-v064.json) 与 [packed-sources-v064.json](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.64.0-dev/packed-sources-v064.json)，下载文件可用 [SHA256SUMS.txt](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.64.0-dev/SHA256SUMS.txt) 核对。 [抽牌实录](../draw-v064.gif) · [卡面取景](../card-framing-v064.webp) · [源码检查记录](../qa-v064.json)

0.63 以用户提供的游戏立绘及本项目获认可的花伞角色为风格参考，通过内置图片生成工具重新绘制 81 张部队牌和 3 位指挥官，另绘 84 个对应的 Q 版棋子。全部角色设定为成年人，完整立绘采用正常成年比例，部分服装露出肩部、腰部、胸口与大腿；战场小比例人物使用简化服装。卡面、人物档案与棋盘按稳定编号对应。提示词、原生生成文件名、SHA-256、拆分及装图脚本均保留；第三方参考原图没有加入游戏资源。 [制作记录](../../../assets/art/characters/v3/production.json) · [全部角色总览](../cast-v063.webp) · [0.63 实机](gameplay/28-crimson-parasol-mage.png)

0.62 的 75 张扩展部队棋子按本项目的原卡绘制。撑渡枪夫另有三张动作原画，站立、架枪、出枪和收势共四种姿态。美术在开发阶段生成并打包，游戏从本地数据包读取。 [原图编号、原卡列表和提示词](../../../assets/art/pieces/production.json) · [本版实机](gameplay/24-ferry-pikeman.png) · [随包来源清单](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.62.0-dev/packed-sources-v062.json)

第六课使用游戏已有的河谷、人物肖像、音效和两首署名录音。射程边界和标记由运行时根据棋局绘制。 [0.61 随包资源与声明](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.61.0-dev/packed-sources-v061.json) · [0.61 实机](gameplay/22-bridge-reinforcement.png)

0.60 的 Windows 数据包中实读出 177 项内容，共 178 份底层资源。两首授权录音、25 个事件音效、吊锤原画及游戏内音乐署名均已对应到构建提交。包外另附四份许可或版权声明。12 张地形绘制参考、1 张人物草稿和 23 份美术制作记录已从游戏数据包移出，源仓库保留制作材料。 [0.60 逐项清单](packed-sources-v060.json) · [音乐来源与许可](../../../assets/audio/MUSIC-CREDITS.txt) · [美术提示词](../../../assets/art/actions/hollow-hammer.md)

上一版从 0.59 的 Windows 游戏包读出 210 项美术、音频、叙事、游戏数据和制作记录，并逐项对应到发行提交中的源文件和制作依据。灯笼图标既有原图又有导入版本，共读出 211 份资源数据。其中有 12 张地形绘制参考、1 张人物草稿和 23 份美术制作记录。它们包含在这一版下载中。 [实际打包清单与文件校验值](packed-sources-v059.json)

## 可用于填写的说明

> 开发期间使用生成式 AI 辅助部分人物、卡牌、地图、剧情插画、商店主视觉、叙事及教程文字的制作，也辅助编写程序和测试。图片和文字在制作期间进入工程，游戏运行时读取本地资源。对局敌人按固定规则选择行动。

> Generative AI assisted the development of character, card, map and story illustrations, store key art, parts of the story and tutorial text, code and tests. Shipped illustrations and text are prepared during development and loaded locally. Opponents make gameplay decisions using a rule-based system.

## 文件与来源

| 内容 | 本版使用情况 | 来源及待核对事项 |
| --- | --- | --- |
| 0.67 营地大厅背景与导航 | 一张开发期原生生成的河谷城堡露台背景，与已有原创成年立绘组合；文字、章节状态、线形图标和交互由Godot绘制 | 背景提示词、原生输出文件名和SHA-256已记录。该图随本地资源载入，无运行时图像生成。[背景提示词](../../../assets/art/prompt-home-camp-v067.txt) · [工程美术清单](../../../assets/art/manifest.json) · [本版说明](../v067.md) |
| Godot 引擎与内含依赖 | 官方 Windows x64 导出模板。游戏包附带引擎许可及第三方版权汇总 | 以保留的 `licenses/Godot-LICENSE.txt` 和 `licenses/Godot-COPYRIGHT.txt` 为准。 [Godot 项目许可证](https://github.com/godotengine/godot/blob/4.7.2-stable/LICENSE.txt) |
| 游戏源码与构建 | 游戏仓库含项目许可证和源码 | 出版者须确认其发行授权覆盖游戏包、美术和叙事。 [项目许可证](../../../LICENSE) |
| 0.64 角色修正 | 两张完整立绘与一个 Q 版棋子经过开发期图像重绘；同一编号的卡面与棋盘形象继续对应 | 保留逐图制作记录和当前文件校验值。 [角色制作记录](../../../assets/art/characters/v3/production.json) · [本版说明](../v064.md) |
| 0.64 抽牌与界面 | 现有卡面在本地参与飞出、翻面与落牌；卡背、金色边框、牌堆和界面由 Godot 代码绘制。81 张部队牌按角色调整可见取景 | 没有新增运行时生成服务。 [抽牌源码](../../../scripts/card_draw_presentation.gd) · [实际卡面总览](../card-framing-v064.webp) · [源码检查记录](../qa-v064.json) |
| 角色、地图、卡面与剧情插画 | 开发期生成的插画、正交渲染的地形及项目绘制的图标随包载入 | 已核对包内资源、提交中的源文件、现有制作记录和七份立体地形渲染的模型来源。发行方仍需确认商业使用授权范围。 [工程美术清单](../../../assets/art/manifest.json) · [待核对清单](../rights-v0792.csv) · [预发布附件公开后下载审计原表](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.79.2-dev/packed-sources-v0792.json) |
| 潮门后备卡面 | 非部队卡面沿用开发期插画；本组部队已换用 0.63 成年立绘与独立 Q 版棋子 | 保留生成提示、来源文件名和 SHA-256。 [卡面生成记录](../../../assets/art/expansion/tidegate-source.md) |
| 堤灯军令卡面 | 非部队卡面沿用开发期插画；部队采用 0.63 新立绘及 Q 版棋子 | 保留生成提示、来源文件名和 SHA-256。 [卡面生成记录](../../../assets/art/expansion/levee-source.md) |
| 回澜契令卡面 | 非部队卡面沿用开发期插画；部队采用 0.63 新立绘及 Q 版棋子 | 保留生成提示、来源文件名和 SHA-256。 [卡面生成记录](../../../assets/art/expansion/moorings-source.md) |
| 石岭行军卡面 | 非部队卡面沿用开发期插画；部队采用 0.63 新立绘及 Q 版棋子 | 保留生成提示、来源文件名和 SHA-256。 [卡面生成记录](../../../assets/art/expansion/pilgrim-source.md) |
| 镜道兵书卡面 | 非部队卡面沿用开发期插画；本组部队已换用 0.63 成年立绘与独立 Q 版棋子 | 保留生成提示、来源文件名和 SHA-256。 [卡面生成记录](../../../assets/art/expansion/glassroad-source.md) |
| 双桥河谷、暮林边境与碧潮港湾底图 | AI 辅助编写建模脚本，在 Blender 中搭建原创地形、树木、桥梁、港口建筑及船只，用正交相机将三张整图渲染到本地。港湾另有四处空泊位图 | 保留可编辑模型、建模脚本和渲染文件 SHA-256。 [美术清单](../../../assets/art/manifest.json) |
| 章节重走背景 | 一张开发期生成的档案室场景图 | 保留生成提示、来源文件名和 SHA-256。 [档案室生成记录](../../../assets/art/narrative/chapter-replay-source.md) |
| 战役军备背景 | 一张开发期生成的港口军备库场景图 | 保留生成提示、来源文件名和 SHA-256。 [军备库生成记录](../../../assets/art/narrative/campaign-armory-source.md) |
| 战前军需的军需桌 | 一张开发期生成插画，选牌后显示原有对应卡图 | 保留生成提示、源图和 SHA-256。 [军需配图来源](../../../assets/art/narrative/quartermaster-desk-source.md) |
| 断脊隘口、日陨遗城、古堡棋庭与新特效 | 三份原创 Blender 模型使用开发期生成的地材，古堡另嵌有风玫瑰纹样。技能和卡牌从一张六幅透明图集取图，运行时由 Godot 按实际行动播放 | 保留三份可编辑工程、两张材质图和透明特效图集，并记录提示词及来源。 [制作记录](../../../assets/art/battlefields/highlands-and-casts-source.md) |
| 河岸指挥官、援护与陷阱的演出 | 开发期生成的第二张六幅透明图集，配合地格、单位和攻击结果绘制。 | [图集、出处及完整提示词](../../../assets/art/actions/river-signatures.md) |
| 兵种与手牌动作 | 第三张六幅透明图集用于骑兵蹄痕、精准箭、火矢、护盾、治疗和冰缚。五种音效由项目合成器产生。 | [图像来源与提示词](../../../assets/art/actions/field-strokes.md) · [音效源码](../../../tools/compose_audio.py) |
| 天气牌 | 雨、雪、日光、雾带、风和纸灯均使用开发期间生成的原创图像。游戏按地格与天气状态绘制雨线、光束、薄雾和灯火，读取本地合成声音。 | [天气原画、提示词与校验值](../../../assets/art/actions/weather-cels.md) |
| 盐布巷地图与对话背景 | 两张开发期生成图，战场地形和可通行范围由游戏规则数据决定 | 保留生成提示、源图编号和 SHA-256。 [盐布巷美术记录](../../../assets/art/narrative/saltlane-source.md) |
| 叙事与翻译 | 十八章剧情、档案、游戏规则和商店文案。部分文字在开发过程中经 AI 辅助编写和场景编辑 | 游戏正文在已提交的叙事数据中。发行方确认最终编辑与公开文案，真人整篇审读仍待开展。 [正文源](../../../data/narrative) |
| 音乐及音效 | 《Evening》和《Angevin》由 Kevin MacLeod 作曲并以 CC BY 4.0 授权。25 个游戏事件音效由项目合成。 | [配乐署名、来源与编辑说明](../../../assets/audio/MUSIC-CREDITS.txt) · [音效源码](../../../tools/compose_audio.py) |
| 字体 | 游戏内嵌 Adobe 思源宋体 CN SemiBold 2.003，系统后备字体用于补字。商店图片使用 Noto Serif SC。Godot 的第三方声明另列有 Noto Sans 和 Droid Sans 等字体 | Windows 下载附带引擎第三方声明和思源宋体 SIL OFL 1.1 许可。[字体与校验值](../../../assets/fonts/sources.json) · [Noto Serif SC 来源和许可证](https://github.com/google/fonts/tree/main/ofl/notoserifsc) |
| 商店主视觉与图标 | 原图为开发期图像生成，字标和灯笼图标由本地排版脚本完成 | 图像源、提示词和哈希单独留存。 [主视觉记录](key-art-source.md) |

## 当前可见内容

人物设定为成年人。部分立绘服装露出肩部、腰部、胸口或大腿，战场棋子采用简化服装。画面有风格化的刀枪、火焰法术、受击及战败演出。故事涉及战争伤亡、营救、伤病、流离失所和人物关系。商店截图也需要结合各张图的具体内容评估。游戏选择、敌方行动、录制配乐和事件音效均可离线运行。评级、地区选项和最终素材权利由发行方核对后提交。
