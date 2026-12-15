# 雨港场景试玩

移动吊灯，把悬板的影子借来走两次。第一次从起点到中间平台，第二次从中间到对岸。

![雨港第一人称实机画面](../renders/Playtest.png)

## 暂停与设置

按 Esc 暂停，在侧视下也能点击右上角暂停图标。玩法页里的图解随检查点切换，偏好设置可调游戏音量、静音、视角灵敏度、镜头起伏和准星。设置保存在本机的 `user://play_preferences.cfg`。返回开场、退出游戏和重新开始均需确认。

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

物理测试会检查两段缺口、移开投影后下落与重生、侧视调灯、从起点用键盘通关以及重新开始。菜单和偏好测试在独立临时文件中验证设置读写。偏好测试会模拟一次写入失败以检查回退逻辑。最后一条命令需要图形环境，会把实际画面写进 `checks/shots/`。

```sh
godot --headless --path game --script res://tests/bridge_check.gd
godot --headless --path game --script res://tests/menu_check.gd
godot --headless --path game --script res://tests/preferences_check.gd
godot --path game --script res://tests/play_views.gd --audio-driver Dummy --resolution 1280x720
```

macOS 预设面向 Apple Silicon，本地临时签名。可将对应版本的官方导出模板包中的 `templates/macos.zip` 放到 `checks/tools/macos.zip`，再执行以下命令。

```sh
mkdir -p build
godot --headless --path game --export-release macOS "$PWD/build/Scene Preview.app"
```

## 制作说明

- 开场菜单使用 [render_opening.py](../scripts/render_opening.py) 从 Blender 原稿渲染的 2560 × 1440 近景，Godot 负责雨丝和菜单。进入场景后切换到实时渲染，暂停时保留当前视角。

- [projected_shadow.gd](core/projected_shadow.gd) 把点光源发出的射线沿水平矩形边界延伸到受影平面。渲染和物理共享这个矩形。起点、中央和终点各有独立碰撞，两个缺口都没有固定桥面。
- [bridge.gd](scenes/rain_harbor/bridge.gd) 定义这个场景的吊灯、悬板与缺口。雨港采用平行水平面，暂未处理任意网格的投影轮廓和动态遮挡。
- [walker.gd](core/walker.gd) 提供第一人称行走、手电和脚步事件。场景负责落水点、检查点和通关判断。
- [export_level.py](../scripts/export_level.py) 用 Blender 5.1.1 从美术原稿重新导出静态模型。根目录的 `assets` 包含原始贴图，`scenes/rain_harbor/textures` 保留相同内容以支持 Godot 独立运行。实时灯光、材质、雨和海面由 Godot 重建。
- [make_audio.py](../scripts/make_audio.py) 用 NumPy、SciPy 和 FFmpeg 合成音效。仓库已包含成品。播放和运行无需外部音频服务。

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 RainHarbor.blend -P scripts/export_level.py
blender -b --factory-startup --disable-autoexec --python-exit-code 1 RainHarbor.blend -P scripts/render_opening.py
```
