# 用 EnglishLearn Builder 制作资料 · v0.1.2

- [下载 Windows 和 Mac 通用发行包](https://github.com/aderan/englishlearn-builder/releases/download/v0.1.2/englishlearn-builder-0.1.2.zip)
- [下载 SHA-256 校验文件](https://github.com/aderan/englishlearn-builder/releases/download/v0.1.2/englishlearn-builder-0.1.2.zip.sha256)

给能访问本机文件和终端的 Agent 一句话。

> 按此指南处理我的本地资料目录。成功打开局域网资料库。遇到无法恢复的失败，打开本地结果页，告诉我失败步骤和下一步。

若 Agent 只能得到公开指南 URL，短提示词须同时包含失败处理指令。打不开指南时先检查是否有已经下载并核对过校验和的同版本发行包。都不可用时，用系统自带的文件写入和浏览器在可写的任务目录生成静态 `result.html`，说明 GitHub 访问失败，并提示提供离线包或切换到可访问的网络。浏览器不可用时返回文件路径和摘要。

获取与指南同一版本的 Builder 压缩包，核对发布方提供的 SHA-256，解压后运行对应入口。将示例路径替换为实际路径，首次运行与续跑使用同一个任务目录。

Apple Silicon Mac

```sh
sh launcher/start.sh run "/path/to/materials" --work "/path/to/builder-task"
```

Windows 11 x64

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File launcher/start.ps1 run 'C:\资料目录' --work 'C:\Builder 任务'
```

入口使用本机 Python 3.12。已安装 uv 时可以用它准备 Python。Mac 需要本机 FFmpeg 和 ffprobe。Windows 缺少这两个工具时，Builder 会下载校验过的便携版到任务目录的 `tools`，也可以用 `--tools-dir <目录>` 在不同任务间复用。Windows 可指定 `--ffmpeg-archive <ZIP 路径>` 使用已取得的官方固定版本压缩包。 [FFmpeg Windows 构建](https://www.gyan.dev/ffmpeg/builds/)

已有本地依赖 wheel 时可以传 `--wheelhouse <目录>`，处理器和转写依赖使用发行包的锁文件。Windows 的 Python 环境默认在当前用户的本地应用数据目录，也可用 `--runtime-dir <目录>` 显式指定较短的路径。任务目录中更新 `result.json` 供 Agent 读取，失败时将 `result.html` 打开。已有验证结果按输入指纹复用。

Windows 示例将 `RemoteSigned` 限定在这一次 PowerShell 进程。若下载标记阻止执行，先核对压缩包校验和，再解锁该压缩包并重新解压。组织要求仅运行已签名脚本时，由 Agent 在对话和本地结果页指出具体限制。 [PowerShell 执行策略](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies)

目录用数字课号排列，文件名去掉编号后作为课名。需要改课程名可以传 `--title`。用已有同名字幕，缺少字幕时才下载公开转写模型。默认复用当前账户的 Hugging Face 缓存。电脑与 iPhone 连在一个可互通的 Wi-Fi。多网卡时可用 `--bind <IPv4>` 指定同网段地址。成功时在 iPhone 的「资料库 → 导入资料 → 局域网」使用同一地址。
