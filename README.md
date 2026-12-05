# 苔光岛 · Mosslight Island

一款中文 3D 养成游戏。在湖心小岛上照料苔灵、经营花圃，完成六项岛屿手记。苔灵会随羁绊成长为月芽和星冠，陆续解锁金铃花和月光兰。完成手记后，可以继续种植与照料。

## 开始游戏

在 Godot 4.7 中打开 `project.godot` 并按 F5 运行项目。游戏在每次行动后自动保存到 `user://mosslight.json`。

- 点击苔灵、花圃、星泉或小屋互动。右键拖动旋转视角，滚轮缩放。
- `1` 喂食，`2` 玩耍，`3` 抚摸。可以用右侧手记中的按钮完成同样的操作。
- 选中地块后，`E` 播种、浇水或收获。只有浇过水的地块会在换日时生长。
- `F` 从星泉取露珠，每天三次。第二次还能找到一颗蜜露果。
- `N` 休息到明天。活力和星泉补满，饱腹与心情有所下降。
- `H` 打开玩法说明。底部按钮可以关闭环境音和操作音效。

## 下载与网页游玩

- [浏览器直接游玩](https://amosecp.github.io/mosslight-island/)
- [下载 Windows、macOS 或 SteamOS 版本](https://github.com/AmoseCP/mosslight-island/releases/latest)。SteamOS 包适用于 Steam Deck 的 Linux x86_64 桌面模式，可在桌面模式解压后将 `run.sh` 添加为非 Steam 游戏。当前操作仍以键盘和鼠标为主。
- macOS 版本为通用应用包，包含 Apple Silicon 与 Intel 架构；由于尚未进行 Apple 公证，首次打开时可能需要在 Finder 中右键应用并选择“打开”。

项目使用 Godot 4.7.2。可用项目根目录的 `export_presets.cfg` 导出 Windows、macOS、SteamOS/Linux 和 Web 版本。网页版本启用了 Terrain3D 的 WebAssembly 扩展。

画面提示默认隐藏。按 `Tab` 或点击右上角菜单图标，可以显示或收起手记、状态栏和场景标记。

## 出岛探索

点击码头或按 `M` 打开航线地图。可点击地点，或按 `1`、`2`、`3`、`4` 选择。

- **晶雾谷**沿 Terrain3D 高地步道采集水晶。场景继承 [Terrain3D 示例](demo/Demo.tscn)，使用其实际地形数据、材质和光照。
- **听潮湾**沿沙滩经过灯塔，观赏海浪、海鸟和海蚀拱，并拾取三处贝壳。
- **赤岩大裂谷**跨过吊桥，俯看分层岩壁和谷底河水，在南崖、桥心和北岭寻找琥珀。
- **柳桥镇**扩建为拥有 52 栋房屋的城市，包含旧城区、东西市区、运河沿岸和北岸市政区。七条纵向大道连接住宅街、集市、面包坊、种子栈、社区花园、阅览馆、市政广场与三座跨河桥。村口、集市和钟楼旁的园艺补给仍可领取；按 `V` 切换步行和全城俯瞰视角，查看完整城区。

使用 `WASD` 或方向键移动，`Shift` 快走，右键拖动转动视角。靠近标记按 `F` 采集，每处每天产出 4 滴露珠，休息换日后刷新。按 `M` 或 `Esc` 返回苔光岛，露珠和采集进度会计入同一份存档。

## 素材

- 柳桥镇的建筑和道具、小岛木屋与围栏、海岸补给站、高地驿站及裂谷的门楼取自新增的 Quaternius Medieval Village MegaKit。游戏直接引用项目里的 `glTF/` 模型和配套贴图。许可为 CC0，见 [素材包许可](License_Standard.txt)。

- 看护人由 Quaternius 的人类头部、短发、布衣和动画组合而成。小岛与晶雾谷共用角色模型。素材为 CC0，详见 [角色素材与许可](game/assets/keeper/LICENSE.txt)。
- 原 Terrain3D 示例中的岩石、水晶和 ambientCG 地表纹理用于小岛景观。ambientCG 素材为 CC0，见 [原项目的纹理许可](demo/assets/textures/asset_licenses.txt)。
- 植被、蘑菇和花朵来自 Kenney，许可为 CC0。[Nature Kit](https://kenney.nl/assets/nature-kit) · [下载镜像](https://github.com/shorepine/kenney/tree/main/3d/nature)
- 采集、浇水和完成目标的音效来自 Kenney，许可为 CC0。[Interface Sounds](https://kenney.nl/assets/interface-sounds) · [下载镜像](https://github.com/Mcamento8/open-game-sfx-index/tree/main/audio/interface-sounds)
- 中文界面字体为 Noto Sans SC，许可为 SIL Open Font License 1.1。[项目来源](https://github.com/notofonts/noto-cjk) · [许可正文](game/assets/fonts/OFL.txt)
- 岛上的鸟鸣和风声来自 Spring Spring，许可为 CC0。[Birds and Wind - Ambient](https://opengameart.org/content/birds-and-wind-ambient-birds-wind-and-synth)
