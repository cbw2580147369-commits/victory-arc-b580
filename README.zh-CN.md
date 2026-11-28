# 在 Intel Arc B580 上跑 VIctory：实测记录 + 可复现配置

这里所有内容都来自一台机器（2026 年 11 月）对
[fxceless/victory-fork](https://github.com/fxceless/victory-fork) 的实测。

**这不是一个 fork**：本仓库不含任何 VIctory 源代码，只有部署流程、能在这张卡上看到游戏世界
画面的配置、解释剩余故障的诊断方法，以及每一条结论对应的日志证据。

如果你用的是 NVIDIA 或 AMD 显卡，这份指南大概不适合你——但"内存提交"和"诊断"两节对所有人都适用。

> **2026-11-28 更新，先看这段。** 上游在 11-27 换了底座：fork 的主分支现在基于
> VIctory-NVIDIA，自家那条线停更。在这个新底座上，Arc B580 **确实能把菜单 UI 画出来**
> （账号选择、首次运行向导、法律声明、服务条款），30 fps；下面表格里"菜单 UI：不行"已经过时。
> 之后运行会停在 intro 任务里，由标题自身的 fatal path 退出，**不是** `0x887A0006`。
> Windows 10 还需要把 Agility SDK 的两个导出补回 exe（新底座已删掉）：
> 数字、截图和补丁见 [`docs/UPDATE-2026-11-28.md`](docs/UPDATE-2026-11-28.md) 与
> [`patches/windows10-agility/`](patches/windows10-agility/)。以下正文描述的是换底座之前那棵树。

---

## 实测结果

| 阶段 | Arc B580 12 GB / 驱动 32.0.101.9175 |
|---|---|
| 启动器加载 Xbox 版游戏 | ✅ |
| 账号选择 / UI 文字大小 / 法律声明 / 服务条款 | ✅ 正常渲染 |
| 启动美工图、Rockstar logo、双主角主视觉图 | ✅ 正常渲染，颜色正确 |
| 菜单 UI（文字、按钮） | ❌ 空白；放开被跳过的 compute 就会挂驱动 |
| 游戏世界 | ✅ 短暂：最高 3540 draws/frame、约 2 fps、约 20 GB 私有内存 |
| 稳定运行 | ❌ Intel 驱动在 15 秒~2 分钟后返回 `0x887A0006` |

**每次启动能不能进世界是抽签**，原因见下文。

## 需要的环境

### 硬件

- Intel Arc 显卡（实测 Arc B580 12 GB）
- 系统内存 16 GB 能跑，但必须按下面的"内存"一节改页面文件
- 游戏盘 250 GB，外加约 10 GB 给编译产物和着色器缓存
- **第二块 SSD 放页面文件**（16 GB 内存的机器上这不是建议，是必需）

### 软件（从干净系统装起）

| 软件 | 实测版本 | 作用 |
|---|---|---|
| Windows 10 22H2 (19045) / Windows 11 | 19045 | Agility SDK 需要较新的系统版本 |
| Intel Arc 显卡驱动 | 32.0.101.9175 | 比 9034 新；把故障从 `0x887A0020` 变成 `0x887A0006` |
| VS 2022 Build Tools（Desktop development with C++） | 17.x | MSVC 链接器 + Windows SDK |
| Rust（rustup，stable，`x86_64-pc-windows-msvc`） | 1.8x | 编译 VIctory |
| Git for Windows | 2.4x+ | 克隆上游代码 |
| DirectX 12 Agility SDK **1.620.2** | `D3D12Core.dll` 620 | Win10 自带的运行时只到 shader model 6.5 |

不需要 Python、Node，也不需要任何游戏 mod。

## 从零配置

```powershell
# 1. Rust + MSVC
winget install Rustlang.Rustup
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
rustup default stable-x86_64-pc-windows-msvc

# 2. 克隆上游（具体用哪个 commit 见 NOTES.md）
git clone https://github.com/fxceless/victory-fork.git
cd victory-fork

# 3. 编译
cargo build --release -p victory

# 4. 把 Agility SDK 放到二进制同级目录
#    下载 1.620.2 的 nuget 解压后：
#    <tree>\target\release\D3D12\D3D12Core.dll
```

少了 Agility SDK，Win10 上连设备都创建不出来。

## 怎么进游戏

### 1. 指向你的游戏目录

二进制同级的 `victory.toml`：

```toml
game_dir = "D:\\Games\\GTA6.Xbox.v1.0.2.1"
```

VIctory 只读游戏文件，不修改。但游戏目录有 100+ 文件、约 200 GB，出问题前备份一份仍然值得。

### 2. 环境变量

| 变量 | 值 | 作用 |
|---|---|---|
| `VICTORY_CACHE_DIR` | 一个跨多次运行保留的目录 | 翻译好的着色器/管线存在这里；**缓存热不热决定你是黑屏还是能看到菜单** |
| `VICTORY_DATA_DIR` | 一个跨多次运行保留的目录 | 游戏自己的存档；首启流程走完后就不再询问 |
| `VICTORY_NO_WATCHDOG` | `1` | 看门狗会掐掉"看起来卡住"的运行，Arc 上什么都慢 |
| `VICTORY_SKIP_PIPELINES` | `c1488f485ad606fb` | 跳过会让 Intel 驱动挂死的那个 compute。代价是菜单 UI 空白，收益是进程不再崩 |
| `VICTORY_D3D12_DRED` | `1` | 仅诊断版需要，用来拿到"是哪条命令弄死了设备" |

### 3. 启动

```powershell
.\scripts\launch-victory.ps1
```

或者双击 `scripts\start.bat`。脚本会：

1. 带上面那套环境变量启动游戏
2. 等窗口出现，按 3 次 A（账号选择 → 开场 → 主视觉图）
3. 之后**完全不碰键盘**，让游戏自己加载
4. 盯着窗口标题里的 `N draws/frame`，如果这次运行没到世界画面就自动重开

**加载期间别按键。** 加载时按 A 会把驱动挂死点从 3540 draws 提前到 430 draws。

首次运行缓存是空的，要现场翻译，会长时间停在美工图上，日志里会不断出现
`dropped N without a host pipeline`，这是正常的。

### 4. 操作

键盘只在 VIctory 窗口有焦点时映射成手柄按键：

```
Enter = A    Backspace = B    方向键 = 十字键    Esc = Menu    O = B
```

**摇杆没有键盘映射**，想走路必须插一个 XInput 手柄。

## 为什么每次启动是抽签

挂死点和帧号无关。同一条命令行：

- 第 1 次：到 3540 draws/frame、2 fps，然后 `0x887A0006`
- 第 2 次：430 draws/frame 就挂
- 第 3 次：世界加载到 22 GB 私有内存时挂
- 第 4 次：12 draws/frame，几秒就挂

每次落在不同的提交 list 上——这指向驱动问题，而不是确定的翻译 bug。启动器的重试循环就是为此存的：
两三次里总有一次能跑到世界画面。

## 内存：这是硬要求，不是建议

上游那几个吃内存的分支写的是"40–46 GB 私有内存、建议 64 GB 内存"，这是真的。16 GB 内存 +
默认页面文件的情况：

```
提交上限 21.4 GB  ->  memory allocation of 1114128 bytes failed
```

看起来和崩溃一模一样。修法（管理员权限）：

```powershell
Set-CimInstance -InputObject (Get-CimInstance Win32_ComputerSystem) -Property @{ AutomaticManagedPagefile = $false }
New-CimInstance -ClassName Win32_PageFileSetting -Property @{
    Name = 'D:\pagefile.sys'; InitialSize = [uint32]40960; MaximumSize = [uint32]81920 }
# 然后重启
```

提交上限从 21.4 GB 变成约 61 GB，分配失败消失。

## 这张卡上试过但没用

| 尝试 | 结果 |
|---|---|
| `TdrDelay` / `TdrDdiDelay` 从 2 秒改到 120 秒（已重启） | 无变化；挂死前两帧是 27 ms 和 346 ms，根本不是超时 |
| `VICTORY_MESH_TEST=1`（跳过 mesh） | 照样 `0x887A0006`，33 个提交在飞 |
| 桌面降到 1920×1080 | 无变化 |
| `VICTORY_TEXTURE_BUDGET_MB=7000` | 更早挂：444 draws 而不是 3540 |
| `VICTORY_D3D12_WARP=1` | 0 draws，`dropped 14 without a host pipeline (0 being made)` |
| 当前 main、PR #854 head、jstrdev `0b0074e`、Belobug AMD 分支 | 全部崩在 `victory-image-*.dll+0xb5a5f8 (read 0x68)`，一帧都没画出来 |

## 目录结构

```
README.md              英文版
README.zh-CN.md        本文件
CREDITS.md             引用了谁的工作
NOTES.md               试过哪些上游版本/二进制，怎么选
docs/EVIDENCE.md       每条结论的 DRED 面包屑与日志原文
docs/DIAGNOSTICS.md    自己怎么抓这些面包屑
scripts/               启动脚本（配置驱动，无硬编码路径）
```

## 许可与范围

本仓库的脚本和文字：MIT。VIctory 本体是另一个项目，许可见 [CREDITS.md](CREDITS.md)。

本仓库**不包含**任何游戏文件、着色器缓存或受版权保护的资源，也不分发它们。你需要自己拥有游戏。