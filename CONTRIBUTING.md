# GGJ 27 · 开发环境配置与协作指南

组内统一使用 **UE 5.9 正式版 + MSVC 14.50 + Windows SDK 10.0.26100.0**（实际版本以仓库内 `*.uproject` 为准）。即使只负责蓝图、美术或关卡，首次打开含 C++ 模块的工程时也可能需要本机编译，建议全员提前装好环境。

> 已安装 Visual Studio 的队友可以直接跳到 [检查工具链](#检查工具链)。UE 5.9.0 禁用了整个 MSVC 14.51 系列；可保留 14.51，另装一套 14.50 即可。

---

## 目录

- [安装 UE 5.9](#安装-ue-59)
- [安装 Visual Studio 和 MSVC](#安装-visual-studio-和-msvc)
- [检查工具链](#检查工具链)
- [首次克隆与初始化](#首次克隆与初始化)
- [IDE 开发与日常编译（VS Code / Visual Studio）](#ide-开发与日常编译vs-code--visual-studio)
- [代码、蓝图与资产协作规范](#代码蓝图与资产协作规范)
- [提交与合并前自检](#提交与合并前自检)
- [常见问题](#常见问题)

---

## 安装 UE 5.9

1. 下载并安装 [Epic Games Launcher](https://store.epicgames.com/download)，登录 Epic 账号。
2. 打开 **虚幻引擎 → 库**，点击「引擎版本」旁的 **＋**。在新卡片的版本下拉框中选择 **5.9.0 正式版**，避开标有 Preview 的版本。
3. 点击「安装」，选择空间充足的磁盘（任意盘符均可，`setup.ps1` 会自动探测路径）。在「选项」里保留核心组件和模板，编辑器调试符号可按需安装。
4. 安装完成后，从 **5.9** 卡片启动一次，看到项目浏览器即可关闭。已有其他版本可以保留。

界面有变化时可参考 [Epic 引擎安装说明](https://dev.epicgames.com/documentation/en-us/unreal-engine/install-unreal-engine)。

---

## 安装 Visual Studio 和 MSVC

新装推荐使用 [Visual Studio Community 2026](https://visualstudio.microsoft.com/vs/community/)。已有 VS 2026 的队友，直接打开 **Visual Studio Installer** 导入仓库配置即可（若仍使用 VS 2022 17.14，可安装 14.44 LTSC 工具链）。**使用 VS Code 或 Rider 写代码同样必须安装这里的编译工具链与 Windows SDK。**

### 推荐方式：直接导入仓库根目录的 `.vsconfig`

1. 先安装好 **Visual Studio Installer**（新装 VS 时在工作负载界面先选最简安装，或先克隆本仓库拿到 [.vsconfig](.vsconfig)）。
2. 打开 **Visual Studio Installer**，在目标 Visual Studio 版本右侧点击 **更多 → 导入配置**。
3. 选择仓库根目录的 [.vsconfig](.vsconfig)，确认勾选项无误后点击 **修改**（或 **安装**），完成后按提示重启。

### 手动勾选（核对参考 / 未克隆仓库前新装）

如果暂未克隆仓库或需要手动核对缺失组件，可在 **Visual Studio Installer → 修改** 中按以下步骤勾选：

1. 在「工作负载」中勾选 **使用 C++ 的游戏开发**（Game development with C++）。
2. 切到「单个组件」，按下表搜索并勾选（工作负载默认选中的「最新版」可能是 14.51，请单独确认 14.50）：

   | 搜索词 | 要选的组件 |
   | --- | --- |
   | `14.50` | **MSVC 14.50 (18.0) x64/x86 生成工具** 及同版本 **ATL**（对应组件 ID `VC.14.50.18.0.x86.x64` / `VC.14.50.18.0.ATL`；若使用 VS 2022 17.14 则选 `14.44`） |
   | `26100` | **Windows 11 SDK (10.0.26100.x)** |
   | `Unreal` | 可选装 Visual Studio Tools for Unreal Engine 和蓝图调试工具 |
   | `Clang` | 需要提交 C++ 的队友请安装「适用于 Windows 的 C++ Clang 工具」，提供 `clang-format` |

3. 点击「安装」或「修改」，完成后按提示重启。若只看到 ARM、ATL 或 Spectre 库，清空其他筛选条件，找到名称含 **x64/x86 生成工具** 的条目。

组件名称可对照微软的 [UE 工具安装说明](https://learn.microsoft.com/en-us/visualstudio/gamedev/unreal/get-started/vs-tools-unreal-install) 和 [Visual Studio 组件列表](https://learn.microsoft.com/en-us/visualstudio/install/workload-component-id-vs-community)。

---

## 检查工具链

打开 **PowerShell**，复制运行下方命令，它会列出各套 x64 编译器的实际版本和 Windows SDK 库目录：

```powershell
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
& $vswhere -all -products '*' -property installationPath | ForEach-Object {
    Get-ChildItem "$_\VC\Tools\MSVC\*\bin\Hostx64\x64\cl.exe" | ForEach-Object {
        "MSVC $($_.VersionInfo.ProductVersion)  $($_.FullName)"
    }
}
Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\Lib" -Directory -Name
```

**推荐结果**为至少一行 `MSVC 14.50.35723` 或更高的 14.50 补丁版本，以及 SDK 目录 `10.0.26100.0`。同时列出 14.51 没有问题。SDK 装在自定义位置时，可回到安装器核对。

例如，路径中出现 `MSVC\14.50.35717`，行首显示 `MSVC 14.50.35737.0`，这套编译器就符合要求。目录名代表工具集系列，判断禁用范围时看行首的实际版本。

以下依据 UE 5.9.0 安装目录中的 `Engine/Config/Windows/Windows_SDK.json`（引擎更新后以对应版本文件为准）：

| 已装版本 | 处理建议 |
| --- | --- |
| `14.50.35723` ～ `14.50.99999` | 组内推荐（VS 2026 LTSC）。更早的 `14.50.35722` 及以前有内部编译器错误，需要更新 |
| `14.44.35211` ～ `14.44.99999` | 也在引擎首选范围内（VS 2022 17.14 LTSC），已有这套也可正常编译 |
| `14.51.x` | 全系列禁用。优化器可能生成错误代码，导致内存损坏 |
| Windows SDK | 最低 `10.0.22621.0`，推荐 `10.0.26100.0` |

---

## 首次克隆与初始化

1. 安装 [Git for Windows](https://gitforwindows.org/) 和 [Git LFS](https://git-lfs.com/)，运行 `git lfs version` 确认能显示版本号。
2. 克隆仓库后，在仓库根目录运行 **`setup.ps1`** 完成初始化：

   ```powershell
   # 推荐（VS Code）：配置 Git 钩子与 LFS + 生成工作区并设默认构建任务 + 首次编译
   powershell -NoProfile -ExecutionPolicy Bypass -File ".\setup.ps1" -Ide vscode -Build
   ```

   其他常用参数：

   | 命令 | 适用场景 |
   | --- | --- |
   | `powershell -NoProfile -ExecutionPolicy Bypass -File ".\setup.ps1" -Ide vscode` | 只配置钩子/LFS 并生成或刷新 VS Code 工程，不立即编译 |
   | `powershell -NoProfile -ExecutionPolicy Bypass -File ".\setup.ps1" -Ide vs -Build` | 使用 Visual Studio（生成 `.sln` 并首次编译） |
   | `powershell -NoProfile -ExecutionPolicy Bypass -File ".\setup.ps1" -Ide rider -Build` | 使用 JetBrains Rider |
   | `powershell -NoProfile -ExecutionPolicy Bypass -File ".\setup.ps1" -Ide vscode -EngineDir "D:\UE_5.9"` | 自动探测不到引擎时手动指定 UE 根目录 |

   > 仓库尚未提交 `.uproject` 时，`setup.ps1` 会先完成 `.githooks` 和 Git LFS 配置并正常退出；等 `.uproject` 入库后再运行一次即可生成 IDE 工程。
   > 若想在 `.uproject` 入库前提前验证本机编译，可在 UE 5.9 项目浏览器里选「游戏 → 空白 → C++」，在仓库外创建临时工程测试编译。

3. 如需手动执行 Git 钩子与 LFS 初始化（不用脚本），可在仓库根目录运行。Git 的钩子路径只对当前克隆生效，每位队友都需要配置一次：

   ```sh
   git config --local core.hooksPath .githooks
   git lfs install --local
   git lfs pull
   ```

---

## IDE 开发与日常编译（VS Code / Visual Studio）

### 方案 A：使用 VS Code（推荐）

1. **安装必装扩展**：
   - `ms-vscode.cpptools`（Microsoft C/C++：补全、跳转、MSVC 调试器）
   - `ms-dotnettools.csharp`（编辑 `.Build.cs` / `.Target.cs`）
   - 仓库已内置共享配置 [.vscode/settings.json](.vscode/settings.json)，安装 C/C++ 扩展后保存 `.cpp`/`.h` 会自动按 `.clang-format` 格式化。

2. **务必通过 `.code-workspace` 打开工程**（不要只打开文件夹）：
   ```powershell
   code ".\<项目名>.code-workspace"
   ```
   > UE 5.9 会把所有 `tasks` 和 `launch` 配置直接写进根目录的 `<项目名>.code-workspace`，而不是 `.vscode/tasks.json`。直接打开文件夹会导致找不到生成任务。

3. **常用操作**：
   - **一键编译**：按 **`Ctrl+Shift+B`**，直接运行 `setup.ps1` 设好的默认任务 `<项目名>Editor Win64 Development Build`。
   - **启动并调试 UE 编辑器**：切换到左侧运行和调试（`Ctrl+Shift+D`），选择 **`Launch <项目名>Editor (Development)`**，按 **`F5`** 启动（支持断点、调用栈与 `Unreal.natvis`）。
   - **仅打开编辑器**：首次编译通过后，可直接双击 `.uproject` 启动。

4. **在 UE 编辑器中绑定 VS Code（仅首次设置一次）**：
   - 进入 **Edit → Editor Preferences → General → Source Code**。
   - 将 **Source Code Editor** 改为 **Visual Studio Code**。
   - 后续新增 `.h`/`.cpp` 或修改 `.Build.cs` 后，重新运行 `.\setup.ps1 -Ide vscode` 或在 UE 点 **Tools → Refresh Visual Studio Code Project** 刷新智能提示。

### 方案 B：使用 Visual Studio

1. 运行 `.\setup.ps1 -Ide vs`（或右键 `.uproject` → **Generate Visual Studio project files**，Windows 11 可能需要先点「显示更多选项」）。
2. 关闭该工程的编辑器，打开生成的 `.sln`，顶部配置选 **Development Editor**、平台选 **Win64**，右键游戏项目点击 **生成**。
3. 可在「输出 → 生成」中搜索 `toolchain`，确认实际选中的 MSVC 版本正确。
4. 生成成功后按 `F5` 或双击 `.uproject` 启动编辑器并点击「运行」验证。若提示转换到其他引擎版本，先取消并核对组内引擎版本。

### 日常编译：Live Coding vs 关闭编辑器完整编译

- **仅改动 `.cpp` 函数内部逻辑**：UE 编辑器开着时按 **`Ctrl+Alt+F11`** 触发 **Live Coding** 热重载即可。
- **改动了 `.h` 中的反射宏（`UPROPERTY` / `UFUNCTION` / `UCLASS`）、成员变量、继承关系、构造函数或 `.Build.cs`**：务必**先关闭 UE 编辑器**，在 IDE 中完整编译后再重开编辑器，并检查相关蓝图是否编译通过、默认值是否正常。

---

## 代码、蓝图与资产协作规范

完整工程约定同时维护在 [AGENTS.md](AGENTS.md)，日常协作请遵守以下核心规则：

### C++ 与蓝图分工
- **核心规则与状态写在 C++**（纯文本易于 Git 合并），按需向蓝图暴露参数、资产引用和表现事件；蓝图负责资产装配、表现与参数微调。
- 避免 **God Object**，按职责、状态归属和生命周期拆分组件；每份状态由单一对象维护，UI 通过事件或接口读取。
- 需 GC 跟踪的 `UObject` 强引用使用 `UPROPERTY()` 与 `TObjectPtr<T>`；延迟回调与委托绑定注意检查对象有效性，结束时清理绑定和定时器。
- 玩法数值用具名常量或可配置属性，面向玩家的文本用 `FText`；中文注释解释关键原因和限制。
- 模块依赖写入对应 `*.Build.cs`，运行时模块避免依赖编辑器模块；重命名反射类型或成员时检查蓝图兼容性，按需添加 Core Redirects。

### C++ 格式化与 include 顺序
- 仓库通过 `.editorconfig`、`.clang-format` 和 `.githooks/pre-commit` 统一代码风格。
- 提交 C++ 代码需要 `clang-format` 和 Bash。Windows 可使用 Git for Windows 和 Visual Studio 自带的 x64 `clang-format`，也可以将 `clang-format` 加入 `PATH`，或将环境变量 `CLANG_FORMAT` 设为可执行文件路径。
- 提交时，`pre-commit` 钩子会自动格式化 `Source` 目录下已完整暂存的 C++ 文件（包括插件源码），格式化结果会写回文件并加入本次提交。
- 钩子跳过 `ThirdParty` 和部分暂存的文件；需要分块提交时，可先手动格式化再用 `git add -p` 选择改动。
- 在 VS Code 安装 Microsoft C/C++ 扩展后，配合共享的 [.vscode/settings.json](.vscode/settings.json)，保存 C++ 文件时也会自动格式化。
- **include 顺序（手动维护，格式化器保留原有顺序）**：
  - `.h`：项目内部头文件 → 外部头文件（UE / 第三方 / 标准库）→ `*.generated.h`（必须保持为最后一个 include）。
  - `.cpp`：对应头文件固定首行 → 其余项目内部头文件 → 外部头文件。
  - 除固定位置外，各组按路径字典序升序排列，组间空一行、组内不空行，省略空组。

### 资产与 Git LFS 防冲突
- `.uasset`、`.umap` 及常见模型、贴图、音视频均通过 **Git LFS** 管理，完整规则见 [.gitattributes](.gitattributes)，可用 `git lfs ls-files` 检查。
- **二进制资产无法文本合并**：修改同一张地图、主蓝图或共享数据资产前，务必先在群里和队友协调分工；关卡尽量使用子关卡或 One File Per Actor（OFPA）拆分。
- 共享资产不要放在 `Content/Developers/` 下；移动或重命名资产一律在 UE 编辑器内操作并及时清理重定向器，禁止用文本工具改写 `.uasset` 或 `.umap`。
- 只提交项目描述文件、`Config/`、`Content/`、`Source/`、插件源码和必要的 `Build/` 资源；不要提交 `Binaries/`、`Intermediate/`、`Saved/` 和个人 IDE 缓存。若引入仅有预编译二进制的插件，需在 `.gitignore` 中为该插件的 `Binaries` 单独加例外。

---

## 提交与合并前自检

### 约定式提交格式
使用 `type(scope): 中文描述`，类型和可选范围用小写英文，破坏性变更在冒号前加 `!` 并在正文说明影响与迁移方式：

```text
feat(combat): 添加近战连击判定与受击反馈
fix(ui): 修复重生后血条未刷新
art(level): 调整主场景光照与碰撞体
chore(build): 更新工程初始化脚本
```

常用类型：`feat`、`fix`、`refactor`、`art`、`level`、`docs`、`chore`。每次提交聚焦一个明确目的，不要把无关改动打包进同一次提交。

### 提交前检查清单
1. **C++ 改动**：在 `Development Editor | Win64` 下编译通过；若涉及反射改动，重开编辑器验证相关蓝图可编译且默认值无异常。
2. **玩法/关卡改动**：在 PIE 中实测主流程与异常边界，留意 Output Log 无新增 Error/Warning；涉及默认地图或资源加载时，独立打包并启动验证。
3. **Git 状态检查**：提交前执行以下命令，确认无多余空白符、无误暂存的缓存文件：
   ```sh
   git diff --check
   git diff --cached --check
   git status --short
   ```

---

## 常见问题

- **提示 `UnrealBuildTool has banned`** — 先核对报错中的实际编译器版本，并通过 Visual Studio Installer 重新导入仓库根目录的 `.vsconfig` 补齐推荐版本。若已装好可用版本仍报错，检查 `%APPDATA%\Unreal Engine\UnrealBuildTool\BuildConfiguration.xml` 是否用 `CompilerVersion` 或 `ToolchainVersion` 固定了 14.51；备份后仅移除版本限制，再重新生成工程文件。**不要修改引擎自带的禁用列表。**
- **提示找不到 Windows SDK** — 在 Visual Studio Installer 中重新导入 `.vsconfig`（或在「单个组件」中补装 `10.0.26100.x` SDK），重启 IDE 后重新生成。
- **运行 `setup.ps1` 报“禁止运行脚本”** — Windows 默认 PowerShell `ExecutionPolicy` 限制直接执行 `.ps1`，按上文加 `-ExecutionPolicy Bypass` 参数运行即可。
- **编辑 `setup.ps1` 加入中文后报 `ParserError`** — Windows PowerShell 5.1 会把无 BOM 的 UTF-8 按 GBK 解析导致语法错，请保持 `.ps1` 内全部使用纯 ASCII 英文。
- **VS Code 按 `Ctrl+Shift+B` 提示找不到生成任务，或没有默认任务** — 确认打开的是 `<项目名>.code-workspace` 而非普通文件夹，并重新运行 `.\setup.ps1 -Ide vscode` 刷新默认任务。
- **新增 `.h`/`.cpp` 或改了 `.Build.cs` 后 VS Code 大片标红** — 重新运行 `.\setup.ps1 -Ide vscode`（无需加 `-Build`），刷新 `compileCommands` 与智能提示索引。
- **编译报 DLL 被占用或 `Live Coding is active`** — 关闭 UE 编辑器后再编译；仅改 `.cpp` 内部逻辑时可直接在编辑器内按 `Ctrl+Alt+F11` 使用 Live Coding。
- **提示模块缺失或无法重建** — 按上文步骤在 VS Code 或 Visual Studio 中重新生成游戏项目。若仍失败，把编译输出中选用的 `toolchain` 版本和第一条具体错误发到群里，方便排查。
- **提交 C++ 时提示 `Install clang-format`** — 在 Visual Studio Installer 中重新导入 `.vsconfig`（或手动补装「适用于 Windows 的 C++ Clang 工具」），或设置环境变量 `CLANG_FORMAT` 指向 `clang-format.exe`。
