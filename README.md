# GGJ 27

## 首次克隆

安装 Git LFS 后，在仓库根目录执行以下命令。Git 的钩子路径只对当前克隆生效，每位队友需要配置一次。

```sh
git config --local core.hooksPath .githooks
git lfs install --local
git lfs pull
```

UE 资产、地图和常用美术、音视频文件通过 Git LFS 管理，完整列表见 `.gitattributes`。可用 `git lfs ls-files` 检查。修改同一张地图或蓝图前先和队友协调。

提交项目描述文件、Config、Content、Source、插件源码和 Build 中的资源。若使用只有预编译二进制的插件，需要在 `.gitignore` 中为该插件的 Binaries 单独添加例外。

## C++ 格式化

提交 C++ 代码需要 clang-format 和 Bash。Windows 可使用 Git for Windows 和 Visual Studio 自带的 x64 clang-format。也可以将 clang-format 加入 PATH，或将环境变量 `CLANG_FORMAT` 设为可执行文件路径。

- 提交时自动格式化 Source 目录下已完整暂存的 C++ 文件，包括插件源码。格式化结果会写回文件并加入本次提交。
- 钩子跳过 ThirdParty 和部分暂存的文件。需要分块提交时，可先格式化再用 `git add -p` 选择改动。
- 在 VS Code 安装 Microsoft C/C++ 扩展后，保存 C++ 文件时也会格式化。
- 保持 `*.generated.h` 为最后一个 include。格式化器保留原有顺序。
