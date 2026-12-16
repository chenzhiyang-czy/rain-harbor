# 影子搭桥玩法原型

游戏尚未定名。**雨港是其中一个场景**，仓库名沿用了最初的美术工程名。玩家移动光源，让物体的影子跨过缺口，然后亲自踩着投影走过去。移动灯光后，可走的区域也跟着改变。

## 试玩雨港

用 Godot 4.8 打开 [game/project.godot](game/project.godot)，按 F5，选择「进入场景」。按 Esc 暂停，在「玩法与操作」中查看投影图解和按键。游戏界面只在抵达平台、落水和过关时短暂显示反馈。

![17 号栈桥开场菜单，背景由 Blender 单独渲染](renders/Opening.png)

[暂停菜单](renders/Pause.png) · [玩法与操作](renders/Guide.png) · [偏好设置](renders/Preferences.png)

![侧视图中吊灯、遮挡物与可通行投影的关系](renders/Projection.png)

[试玩说明与验证方法](game/README.md) · [项目长期玩法约定](AGENTS.md)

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
