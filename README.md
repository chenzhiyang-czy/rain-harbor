# 借影 · Borrowed Shadows

《借影》是暂名。移动吊灯，让悬板的影子跨过缺口，亲自踩着投影走过去。光源移开后，脚下的路也会消失。

![游戏首页](renders/Home.png)

## Windows 试玩

Intel 或 AMD 电脑选择 x64，骁龙等 Windows on ARM 设备选择 ARM64。完整解压后双击 `BorrowedShadows.exe`，保留旁边的 `BorrowedShadows.pck`。无需安装 Godot 或 Blender。当前包未签名。[Windows 构建说明](game/README.md#windows)

## 从首页进入关卡

用 Godot 4.8 打开 [game/project.godot](game/project.godot)，按 F5。点击「选择关卡」，在左下角切换地图。看到想玩的场景后，点击右下角「进入游戏」。

| 雨港 · 17 号栈桥 | 雪岭 · 索道站 |
| --- | --- |
| ![雨港实机预览](renders/MapHarbor.png) | ![雪岭实机预览](renders/MapHighPass.png) |

两张地图独立保存进度。有未完成的关卡时，可以从「继续游戏」回到相应地图。按 Esc 暂停，在「玩法与操作」里查看图解和按键，或选择「返回首页」换关。

[暂停菜单](renders/Pause.png) · [玩法图解](renders/Guide.png) · [偏好设置](renders/Preferences.png) · [运行与测试](game/README.md) · [项目长期约定](AGENTS.md)

## 雨港场景的 Blender 美术原稿


雨刚落下来，17 号值班室的灯还亮着。沿着湿木栈桥往前走，右手是一艘靠岸的渔船，正前方能看到航道尽头的灯塔。

![雨夜码头，17 号值班室、渔船与远处的灯塔](renders/RainHarbor.png)

## 查看场景

用 Blender 5.1 打开 [RainHarbor.blend](RainHarbor.blend)，按 F12 查看夜景。打开文件时默认显示实体视图，便于编辑模型。主相机距地面 1.54 米，使用 28.4 毫米镜头。上图由 Cycles 以 1920 × 1080、72 采样渲染。

这份可编辑的美术原稿保留完整栈桥。游戏使用单独导出的断桥模型与实时天气。原稿已打包四份贴图，打开和渲染无需 MCP 或在线服务。

## 从源码重建

在项目根目录运行以下命令。macOS 上可把 `blender` 换为 `/Applications/Blender.app/Contents/MacOS/Blender`。

```sh
blender -b --factory-startup --python-exit-code 1 -P scripts/build.py -- project
```

新工程写入 `checks/RainHarbor.blend`，保留根目录的首版。可用以下命令为新工程生成一张快速检查图，输出到 `renders/review.png`。

```sh
blender -b checks/RainHarbor.blend --python-exit-code 1 -P scripts/proof.py -- review 960 8
```

`scripts/` 内的 jetty、shed、boat、coast、gear、lamps、weather 和 cinema 分别负责栈桥、值班室、渔船、海岸、渔具、路灯、天气和镜头。首版用 Blender 5.1.1 构建，通过 [MCP for Blender](https://github.com/ahujasid/mcp-for-blender) 配置镜头、保存并检查场景。

## 后续修改

首版保留在 `main`。每次改动从独立分支提 Pull Request，写明修改内容、验证结果，并在画面变化时附渲染对照。请让建模脚本和对应工程保持一致。

## 素材来源

[Wood Planks](https://polyhaven.com/a/wood_planks) 提供木板颜色、法线和粗糙度贴图。[Qwantani Dusk 2](https://polyhaven.com/a/qwantani_dusk_2_puresky) 提供天空环境光。两套素材均来自 Poly Haven，按 [CC0](https://polyhaven.com/license) 提供。

首页原画使用内置图像生成工具制作，实时动画由 Godot 渲染。[原画与提示词](docs/home-art.md)
