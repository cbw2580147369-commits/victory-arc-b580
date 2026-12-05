# 在 Intel Arc B580 上跑 VIctory：实测记录 + 可复现配置

全部数据来自一台机器（2026 年 11 月）：Intel Arc B580 12 GB、Windows 10 22H2 19045、
Ryzen 5 5600、16 GB 内存、Intel 驱动 32.0.101.9175，跑的是
[fxceless/victory-fork](https://github.com/fxceless/victory-fork)（它在 2026-11-27 之后
基于 [trustno1-coder/VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA)）。

**这不是一个 fork**：本仓库不含任何 VIctory 源代码，只有部署流程、Win10 + Arc 必须打的补丁、
能在这张卡上看到游戏世界（并且不掉设备）的配置、剩余瓶颈的诊断，以及每条结论对应的日志与截图证据。

如果你用的是 NVIDIA，大部分内容不适用 —— 但内存那一节和
[`patches/pr546-mesh-rest/`](patches/pr546-mesh-rest/)（Arc 驱动挂死的修法）对所有人都有用。

---

## 现在的实测状态

| 阶段 | Arc B580 12 GB，Windows 10 19045 |
|---|---|
| 启动器加载 Xbox 版游戏 | ✅ |
| 账号选择 / 首次运行向导 / 法律声明 / 服务条款 | ✅ **文字和按钮都正常渲染**，30 fps |
| 启动美工图、Rockstar logo、双主角主视觉图 | ✅ 颜色正确 |
| 游戏世界 | ✅ **intro 田野 12.7 fps / 3691 draws，夜景街道 12 fps / 1118 draws，轻视角最高 18 fps** |
| 稳定运行 | ✅ **关掉光追后 1 小时 49 分 15 秒**（2026-12-02，监狱内一路走到门口）；光追开着时沿夜景街行走 544 秒、室内定点 21 分 37 秒、过场片尾 28 分 25 秒。**`VICTORY_BVH_BUILDER=0` 是目前最大的一个开关：开着时没有一局超过 23 分钟** |
| `DXGI_ERROR_DEVICE_HUNG` | ❌ **打了 mesh-rest 补丁后不再出现**；此后唯一一次掉设备来自我压纹理预算，不是 mesh 这条路。另外的死法只有两种：标题的内存守护，和一次死在输入法里（`textinputframework.dll`）—— 见 [`docs/STATUS-2026-11-29.md`](docs/STATUS-2026-11-29.md) |

这和本文档第一版描述的是两台"不同"的机器：那一版里菜单 UI 从来没画出来过，驱动在几秒到两分钟内
就丢设备。中间变过四件事：

1. **11-27 上游换底座**：新底座（VIctory-NVIDIA 树）能画 UI，旧树只能画美工图。
   数字和截图：[`docs/UPDATE-2026-11-28.md`](docs/UPDATE-2026-11-28.md)。
2. **Windows 10 必须把 Agility SDK 的两个导出补回 exe**（新底座删掉了）：
   [`patches/windows10-agility/`](patches/windows10-agility/)。
3. **PR #546 `VICTORY_MESH_REST`**：只要 mesh 管线还绑在命令列表上就能挂 Intel 驱动
   （gilmarcs 在同一张卡上定位，讨论见
   [VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227)）。
   打上之后：同样量级 draws **3 fps → 12 fps**，且不再掉设备。
   diff、手工合并说明、实测表：[`patches/pr546-mesh-rest/`](patches/pr546-mesh-rest/)。
4. **`VICTORY_TEXTURE_ROOM_PERCENT=60`**：16 GB 机器上世界存活时间 40–60 秒 → **210 秒**，
   轻视角最高 **18 fps**。

## 需要的环境

### 硬件

- Intel Arc 显卡（实测 Arc B580 12 GB）
- **16 GB 内存只够玩三分钟；这套东西真正想要 32 GB** —— #227 里另外两个 B580 用户也是死在内存上。
  见下文「内存」一节。
- 游戏盘 250 GB，外加约 10 GB 给编译产物和着色器缓存
- 16 GB 机器上**第二块 SSD 放页面文件**（见「内存」一节）

### 软件（从干净系统装起）

| 软件 | 实测版本 | 作用 |
|---|---|---|
| Windows 10 22H2 (19045) / Windows 11 | 19045 | Win10 需要下面那个 Agility SDK 补丁；Win11 不需要 |
| Intel Arc 显卡驱动 | 32.0.101.9175 | 本仓库所有数字都测在这个版本上 |
| VS 2022 Build Tools（Desktop development with C++） | 17.x | MSVC 链接器 + Windows SDK |
| Rust（rustup，stable，`x86_64-pc-windows-msvc`） | 1.98.1 | 树里 `rust-toolchain.toml` 钉了版本 |
| Git for Windows（或任何 git） | 2.4x+ | 克隆 + 打补丁 |
| DirectX 12 Agility SDK **1.620.2** | `D3D12Core.dll` 620 | Win10 自带运行时只到 shader model 6.5，会拒绝标题的根签名标志 |

不需要 Python、Node，也不需要任何游戏 mod。

## 从零配置

```powershell
# 1. Rust + MSVC
winget install Rustlang.Rustup
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
rustup default stable-x86_64-pc-windows-msvc

# 2. 取树
#    fxceless/victory-fork 在 2026-12-01 那批通知之后变成 451，改取本仓库带的快照。
#    它就是同一个 11-28 main，第 3 步的两个补丁已经打在里面了。
git clone -b tree-959dcaf https://github.com/cbw2580147369-commits/victory-arc-b580.git
cd victory-arc-b580

# 3. 这台机器需要的两个补丁 —— 用上面的快照就跳过这一步，两个补丁都在里面了。
#    只有你自己另取一棵树时才需要打。
#    a) Windows 10 的 Agility SDK 导出（新底座删掉了）
copy ..\patches\windows10-agility\agility.rs apps\victory\src\
copy ..\patches\windows10-agility\build.rs   apps\victory\
#       然后往 apps\victory\src\main.rs 加一行：   mod agility;
#    b) PR #546，mesh-rest（Arc 驱动挂死）
git apply --reject --whitespace=nowarn ..\patches\pr546-mesh-rest\pr546.diff
#       DrawState::set_pipeline 里有一个 hunk 冲突，在
#       `self.host_pipeline = p.pso.as_raw() as usize;` 之后手工插三行：
#           if p.mesh {
#               list.mesh_bound();
#           }
#       然后删掉 crates\victory-gpu\src\draw.rs.rej

# 4. 编译（本仓库所有数字都是 diag 版测的）
cargo build --profile diag -p victory --features diagnostics

# 5. Agility SDK 运行时放到二进制同级
#    解压 1.620.2 的 nuget，摆成：
#    <tree>\target\diag\D3D12\D3D12Core.dll      (4874024 字节)
#    <tree>\target\diag\D3D12\d3d12SDKLayers.dll
```

验证第 3a 步生效：`strings target\diag\victory.exe | findstr D3D12SDK` 应该能看到两个名字。

## 怎么进游戏

### 1. 指向你的游戏目录

二进制同级的 `victory.toml`，或者用下面两个目录变量：

```toml
game_dir = "D:\\Games\\GTA6.Xbox.v1.0.2.1"
```

VIctory 只读游戏文件，不修改。但目录里有 100+ 文件、约 200 GB，出问题前备份一份仍然值得。

### 2. 环境变量

启动脚本和 `victory play` 会自动设好这些；这里说明「哪些是关键、为什么」：

| 变量 | 值 | 作用 |
|---|---|---|
| `VICTORY_CACHE_DIR` | 一个跨多次运行保留的目录 | 翻译好的着色器/管线；**缓存热不热决定你是黑屏还是能看到菜单** |
| `VICTORY_DATA_DIR` | 一个跨运行保留的目录 | 标题自己的存档；首启流程走完后就不再询问 |
| `VICTORY_MESH_REST` | `bind` | **Arc 挂死的解**；Intel 卡上本来就是默认，写出来只是让日志那行显式可见 |
| `VICTORY_TEXTURE_ROOM_PERCENT` | `60` | 16 GB 机器上：纹理驻留更少，世界存活 210 秒而不是 40–60 秒 |
| `VICTORY_NO_WATCHDOG` | `1` | 看门狗会掐掉"看起来卡住"的运行；12 fps 下什么都像卡住 |
| `VICTORY_D3D12_DRED` | `light` | 仅诊断版：万一再丢设备，能拿到是哪条命令 |

`VICTORY_SKIP_PIPELINES=c1488f485ad606fb` 是**旧树**的权宜之计（跳过让驱动挂死的 compute，
代价是整个菜单 UI 空白）。有了 #546 不需要它了，保持 `none`。

### 3. 启动

```powershell
.\scripts\launch-victory-play.ps1
# 或者把 16 GB 的内存设置和 mesh 修法显式写出来：
.\scripts\launch-victory-play.ps1 -Extra 'VICTORY_MESH_REST=bind','VICTORY_TEXTURE_ROOM_PERCENT=60'
```

这个脚本走的是上游自己的配方（`victory play --series-s --dlss off --fps 30`），也就是
`apps/victory/src/play.rs` 里那 ~60 个开关（ambient、relay、thin、upload-ahead 等）。
它还会把 `LOCALAPPDATA` 重定向到树里 —— 因为 `victory play` 把设置和日志写在
`%LOCALAPPDATA%\victory`，受限环境里写不进去。

然后：

1. 在账号选择处按 **A**，之后一路按过首次运行向导和法律声明；
2. 服务条款页按完之后**不要再碰键盘**。这些画面每次运行第一次出现时要 40–90 秒来编管线；
3. 盯窗口标题里的 `N draws/frame`：低于约 1200 draws 应该看到 9–18 fps，intro 田野和街道在 7–12 fps。

要改分辨率或帧率上限，用 `victory play` 自己的菜单：**F1** 是设置菜单，**F3** 是统计面板。

### 4. 操作

键盘只在 VIctory 窗口有焦点时映射成手柄按键：

```
Enter = A      Backspace = B      方向键 = 十字键      Esc = Menu      O = B
Q/E = 肩键     F/H = 摇杆按下
```

**摇杆没有键盘映射**，想走路必须插一个 XInput 手柄。

## 为什么以前每次启动是抽签，现在不是了

本文档旧版本记录过同一命令行四次运行分别停在 3540、430、约 22 GB、12 draws/frame，并得出的结论是
「挂死点每次落在不同的提交 list 上，所以是驱动」。那个方向是对的，gilmarcs 随后在
[VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227) 找到了触发点：

> **mesh 管线留在命令列表上**，只要后面还录制了别的命令（拷贝、清屏、dispatch、barrier），
> Arc 驱动就会挂死。不需要真的 draw —— 绑定 PSO 就够了，而且管线内容无关。

修法是在录制任何其它工作之前，把一个普通管线绑回去（`VICTORY_MESH_REST`，PR #546，
Intel 卡默认开启）。打上之后同一台机器从 **3 fps + 丢设备** 变成 **12–18 fps，且此后再没出现过
`0x887A0006`**。旧的 `VICTORY_SKIP_PIPELINES` 权宜之计不再需要。

## 帧率实测

Series S 配置，`--fps 30`，缓存已热，#546 在位：

| 场景 / 时刻 | draws/frame | fps | ms/帧 |
|---|---|---|---|
| 加载收尾 | 367 | 20 | 50 |
| 轻视角 | 576–603 | 18 | 55–57 |
| intro 田野 | 3691 | 12.7 | 79 |
| 夜景街道 | 1118 | 12 | 81 |
| 世界，偏重 | 1241–1500 | 9 | 113–142 |
| 见过最重 | 4600 | 7 | 146 |

对照：打 mesh-rest 补丁之前，1448 draws/frame 只有 **3 fps（311 ms）**。

16 GB 上**不要用分辨率去换帧率**：Series X + `--res 1080to1440` 实测 2–4 fps、私有内存
21.8–24.3 GB，一分钟内就死。`--res` 只有不带 `--series-s` 时才生效，而更大的池子比省下的像素更贵。

## 内存：这才是结束运行的东西

标题自己的 supervisor 在余量耗尽时会结束进程，16 GB 上它一定会这样：私有内存到 19–23 GB、
物理内存剩 0.4–1.2 GB、开始换页、单帧变成几秒，然后进程消失。

按收益排序：

1. **32 GB 内存。** 只有这一条能把线往后挪。
2. `VICTORY_TEXTURE_ROOM_PERCENT=60`（想更久可以 `40`，代价是贴图更糊）。
3. 第二块 SSD 上放一个大的页面文件 —— 它不阻止结束，只是推迟。本机的做法：

```powershell
# 管理员权限
Set-CimInstance -InputObject (Get-CimInstance Win32_ComputerSystem) -Property @{ AutomaticManagedPagefile = $false }
New-CimInstance -ClassName Win32_PageFileSetting -Property @{
    Name = 'D:\pagefile.sys'; InitialSize = [uint32]40960; MaximumSize = [uint32]81920 }
# 然后重启
```

提交上限从 21.4 GB 变成约 61 GB，那些看起来像崩溃的分配失败
（`memory allocation of 1114128 bytes failed`）就没了。

## 这张卡上试过但没用

留档，省得别人重复：

| 尝试 | 结果 |
|---|---|
| `TdrDelay` / `TdrDdiDelay` 从 2 秒改到 120 秒（已重启） | 无变化；挂死前两帧是 27 ms 和 346 ms，根本不是超时 |
| `VICTORY_MESH_TEST=1`（跳过 mesh draw） | 照样 `0x887A0006` —— 因为**绑定**就足够触发，不需要真的画 |
| 桌面降到 1920×1080 | 无变化 |
| 旧树上的 `VICTORY_TEXTURE_BUDGET_MB=7000` | 更早挂：444 draws 而不是 3540 |
| `VICTORY_D3D12_WARP=1` | 0 draws，`dropped 14 without a host pipeline (0 being made)` |
| `VICTORY_AMBIENT=0`（想解释全白画面） | 无效果：228/255 对 231/255。全白是驱动处在挂死状态时的产物，不是光估计；打了 #546 之后同场景颜色正常 |
| Series X + `--res 1080to1440`（16 GB） | 更差：2–4 fps、24.3 GB 私有内存、一分钟内死 |
| 旧树、PR #854 head、jstrdev `0b0074e`、Belobug AMD 分支 | 全部崩在 `victory-image-*.dll+0xb5a5f8 (read 0x68)`，一帧都没画出来 |

## 目录结构

```
README.md                    英文版
README.zh-CN.md              本文件
CREDITS.md                   引用了谁的工作
NOTES.md                     试过哪些上游版本/二进制，怎么选
docs/UPDATE-2026-11-28.md    换底座、UI、本版数字
docs/INTEGRATION-2026-11-29.md 把公开项目全部试过一遍：为什么他们的补丁并不进来
docs/INPUT-AND-MENUS.md      用键盘开标题的菜单：能到哪、到不了哪
docs/STATUS-2026-11-29.md    今晚的状态、更正掉的错、以及哪些是别人的
docs/EVIDENCE.md             早期那些结论的日志原文
docs/DIAGNOSTICS.md          自己怎么抓 DRED 面包屑
patches/windows10-agility/   Windows 10 需要的两个 Agility SDK 导出
patches/pr546-mesh-rest/     Arc 挂死的修法：diff、手工合并说明、实测
scripts/                     启动脚本（配置驱动，无硬编码路径）
evidence/                    按日期归档的截图、逐次采样 CSV、标题自己写的 crash log
```

## 许可与范围

本仓库的脚本和文字：MIT。VIctory 本体是另一个项目，许可见 [CREDITS.md](CREDITS.md)。
`patches/` 下是上游自己的代码：Agility 导出来自旧的 `fxceless/victory-fork` 树，
PR #546 来自 gilmarcs。

本仓库**不包含**任何游戏文件、着色器缓存或受版权保护的资源，也不分发它们。你需要自己拥有游戏。