# 《借影》试玩（暂名）

从独立的动态首页选择「选择关卡」，点击左下角的「雨港」或「雪岭」切换实时预览。按左右方向键也能切换地图。按右下角「进入游戏」开始。两关都用同一片影子走两次，雪岭的行进方向与雨港相反。

每张地图在本机 `user://map_progress.cfg` 中单独保存最近的安全平台与灯位。预览不会写入进度。若有未完成的记录，首页「继续游戏」会定位到相应地图，点击「进入游戏」后从检查点出发。已通关地图再次进入会从起点重玩。

![雨港第一人称实机画面](../renders/Playtest.png)

## 暂停与设置

按 Esc 暂停，在侧视下也能点击右上角暂停图标。玩法页里的图解随检查点切换，偏好设置可调游戏音量、静音、视角灵敏度、镜头起伏和准星。设置保存在本机的 `user://play_preferences.cfg`。返回首页、退出游戏和重新开始均需确认。

![投影示意图与操作表](../renders/Guide.png)

## 操作

| 输入 | 效果 |
| --- | --- |
| 点击菜单项或回车 | 选中菜单操作，上下方向键切换焦点 |
| 空格 | 在第一人称和调灯侧视之间切换 |
| Q / E，或滚轮 | 让灯靠近起点或靠近对岸，影子会往反方向移动 |
| 侧视左键拖动 | 沿轨道移动吊灯 |
| W A S D 或方向键 | 行走，Shift 加速 |
| 鼠标或 I J K L | 转动视角 |
| F | 开关照路的手电。只有轨道上的吊灯能投出可走的影子 |
| R | 确认后从场景起点重来 |
| M / H | 静音或隐藏游玩界面 |
| Esc | 暂停、返回上一级或继续。退出请在菜单中选择 |

暗面边缘变成青绿色表示两端都搭稳了。先走到中央木平台，再移灯。人还站在影子上时移开光源，会落水并回到最近的平台。到达对岸会响起钟声。

## 本机运行和验证

使用 [Godot 4.8 标准版](https://godotengine.org/download/)，从仓库根目录运行。命令中的 `godot` 可换为本机 Godot 可执行文件的完整路径。

```sh
godot --headless --path game --import
godot --path game
```

物理测试会检查两段缺口、移开投影后下落与重生、侧视调灯、从起点用键盘通关以及重新开始。菜单和偏好测试在独立临时文件中验证设置读写。偏好测试会模拟一次写入失败以检查回退逻辑。最后两条命令需要图形环境，会分别把关卡和菜单的实际画面写进 `checks/shots/` 和 `checks/home/frames/`。

```sh
godot --headless --path game --script res://tests/home_check.gd
godot --headless --path game --script res://tests/run_save_check.gd
godot --headless --path game --script res://tests/bridge_check.gd
godot --headless --path game --script res://tests/high_pass_check.gd
godot --headless --path game --script res://tests/menu_check.gd
godot --headless --path game --script res://tests/preferences_check.gd
godot --path game --script res://tests/play_views.gd --audio-driver Dummy --resolution 1280x720
godot --path game --script res://tests/home_views.gd --audio-driver Dummy --resolution 1280x720
```

macOS 预设面向 Apple Silicon，本地临时签名。可将对应版本的官方导出模板包中的 `templates/macos.zip` 放到 `checks/tools/macos.zip`，再执行以下命令。

```sh
mkdir -p build
godot --headless --path game --export-release macOS "$PWD/build/借影.app"
```

## Windows

在 Windows x64 的项目根目录使用 PowerShell 7 运行 `./scripts/windows_build.ps1`。脚本会核对 Godot 4.8 官方文件哈希，运行六项测试并导出 x64 试玩程序。Windows 进度与偏好保存在 `%APPDATA%\BorrowedShadows`。可在游戏目录使用以下兼容模式启动。

```powershell
.\BorrowedShadows.exe --rendering-method gl_compatibility --rendering-driver opengl3
```

交叉导出时，将官方 4.8 稳定版模板包中的 windows_debug 和 windows_release 对应 x86_64、arm64 的四个 EXE 保持原名放到 `checks/windows/templates/`。将 Godot 4.8 的 LICENSE.txt 和 COPYRIGHT.txt 置于 `checks/windows/`，分别命名为 Godot-LICENSE.txt 和 Godot-COPYRIGHT.txt。按需执行以下命令。

```sh
mkdir -p build/windows/x64 build/windows/ARM64
godot --headless --path game --import
for arch in x64 ARM64; do
  godot --headless --path game --export-release "Windows $arch" "$PWD/build/windows/$arch/BorrowedShadows.exe"
  python3 scripts/package_windows.py "$arch"
done
```

新增中文界面文字时安装 fonttools 后运行 `python3 scripts/subset_ui_fonts.py`，重新导入字体。字体来源和许可随包提供。

## 制作说明

- [独立首页](home/main.gd) 使用[月夜湖面原画](home/moonlit_lake.png)。Godot 负责薄雾、飞鸟、提灯亮度、水面反光和镜头切换。两个关卡的预览与正式游玩共用同一份三维场景。
- [首页主题曲](../scripts/make_menu_theme.py) 和[雪岭山风](../scripts/make_wind.py) 通过脚本合成。脚本依赖 NumPy、SciPy 和 FFmpeg。Godot 可直接使用随仓库提交的 OGG 文件。
- [雪岭环境](scenes/high_pass/environment.gd) 生成山脊、松林、积雪步道、站房和缆车。单独调试雨港场景时仍可查看 [Blender 低机位开场](../scripts/render_opening.py)。

- [projected_shadow.gd](core/projected_shadow.gd) 把点光源发出的射线沿水平矩形边界延伸到受影平面。渲染和物理共享这个矩形。起点、中央和终点各有独立碰撞，两个缺口都没有固定桥面。
- [bridge.gd](scenes/rain_harbor/bridge.gd) 定义这个场景的吊灯、悬板与缺口。雨港采用平行水平面，暂未处理任意网格的投影轮廓和动态遮挡。
- [walker.gd](core/walker.gd) 提供第一人称行走、手电和脚步事件。场景负责落水点、检查点和通关判断。
- [export_level.py](../scripts/export_level.py) 用 Blender 5.1.1 从美术原稿重新导出静态模型。根目录的 `assets` 包含原始贴图，`scenes/rain_harbor/textures` 保留相同内容以支持 Godot 独立运行。实时灯光、材质、雨和海面由 Godot 重建。
- [make_audio.py](../scripts/make_audio.py) 用 NumPy、SciPy 和 FFmpeg 合成音效。仓库已包含成品。播放和运行无需外部音频服务。

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 RainHarbor.blend -P scripts/export_level.py
blender -b --factory-startup --disable-autoexec --python-exit-code 1 RainHarbor.blend -P scripts/render_opening.py
```

## 雨港实时画面对照

同一机位，分辨率 1280 × 720。两列均由 Godot 实时渲染，雨丝和海浪的瞬间位置可能不同。

| 原版 | 0.3.2 |
| --- | --- |
| ![栈桥](../docs/harbor/pier.png) | ![湿木板反射](../docs/harbor/pier-after.png) |
| ![值班室](../docs/harbor/shed.png) | ![旧漆与渔具](../docs/harbor/shed-after.png) |

在仓库根目录运行 `godot --path game --script res://tests/harbor_views.gd --resolution 1280x720 --audio-driver Dummy`，四个机位输出到 `checks/polish/`。

反射相机只绘制指定景物，按横纵各半分辨率运行，最大宽度 832 像素。侧视关闭反射以保持投影轮廓清楚。体积雾只在 Forward+ 下开启。
