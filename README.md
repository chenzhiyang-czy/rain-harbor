# 雨港 · Rain Harbor

雨刚落下来，17 号值班室的灯还亮着。沿着湿木栈桥往前走，右手是一艘靠岸的渔船，正前方能看到航道尽头的灯塔。

![雨夜码头，17 号值班室、渔船与远处的灯塔](renders/RainHarbor.png)

## 查看场景

用 Blender 5.1 打开 [RainHarbor.blend](RainHarbor.blend)，按 F12 查看夜景。打开文件时默认显示实体视图，便于编辑模型。主相机距地面 1.54 米，使用 28.4 毫米镜头。上图由 Cycles 以 1920 × 1080、72 采样渲染。

首版是可编辑的游戏美术场景。雨丝和海浪停在同一瞬间，尚未接入角色控制、碰撞或任务逻辑。工程已打包四份贴图，打开和渲染无需 MCP 或在线服务。

## 栈桥近景

![网绳包裹的橙色浮球、系缆桩与后方的渔船](renders/Detail.png)

第二个机位离地 52 厘米，焦点落在浮球和缆绳上。脚本只在后台进程中移动相机并加一盏柔光灯，保留工程里的主机位。以下命令先校验工程，再输出近景。

```sh
blender -b --factory-startup --python-exit-code 1 RainHarbor.blend -P scripts/verify.py -P scripts/detail.py -P scripts/proof.py -- Detail 1920 72
```

## 从源码重建

在项目根目录运行以下命令。macOS 上可把 `blender` 换为 `/Applications/Blender.app/Contents/MacOS/Blender`。

```sh
blender -b --factory-startup --python-exit-code 1 -P scripts/build.py -- project
```

新工程写入 `checks/RainHarbor.blend`，保留根目录的首版。可用以下命令为新工程生成一张快速检查图，输出到 `renders/review.png`。

```sh
blender -b --factory-startup --python-exit-code 1 checks/RainHarbor.blend -P scripts/verify.py -P scripts/proof.py -- review 960 8
```

`scripts/verify.py` 检查相机、渲染引擎、合成节点、八个场景集合和外部库依赖，并逐一比较内嵌贴图与 `assets/` 目录下源文件的 SHA-256。校验失败时命令以非零状态退出。

`scripts/` 内的 jetty、shed、boat、coast、gear、lamps、weather 和 cinema 分别负责栈桥、值班室、渔船、海岸、渔具、路灯、天气和镜头。首版用 Blender 5.1.1 构建，通过 [MCP for Blender](https://github.com/ahujasid/mcp-for-blender) 配置镜头、保存并检查场景。

## 后续修改

首版保留在 `main`。每次改动从独立分支提 Pull Request，写明修改内容、验证结果，并在画面变化时附渲染对照。请让建模脚本和对应工程保持一致。

## 素材来源

[Wood Planks](https://polyhaven.com/a/wood_planks) 提供木板颜色、法线和粗糙度贴图。[Qwantani Dusk 2](https://polyhaven.com/a/qwantani_dusk_2_puresky) 提供天空环境光。两套素材均来自 Poly Haven，按 [CC0](https://polyhaven.com/license) 提供。
