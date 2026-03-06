# killsougou
一键完全屏蔽搜狗输入法的联网进程，彻底屏蔽广告
# 操作提示
管理员权限：请务必确保你在以“管理员身份运行”的 PowerShell 中执行此脚本。
这个脚本是一个 PowerShell 脚本，主要功能是通过 Windows 防火墙规则阻止搜狗输入法联网，以保护隐私。

由于该脚本涉及修改系统防火墙规则，必须以 管理员权限 运行。以下是具体的操作步骤：

1. 准备脚本文件
如果你还没有本地文件，请先创建一个：

在桌面或文件夹中点击右键，新建一个文本文档。

将你代码中的内容（从 #Requires -Version 5.1 开始到结尾）粘贴进去。

保存文件，并将文件名重命名为 run.ps1（确保后缀是 .ps1 而不是 .txt）。

2. 运行脚本（三种方法）
方法 A：右键运行（最简单）
找到 run.ps1 文件。

在文件上点击 鼠标右键。

选择 “使用 PowerShell 运行” (Run with PowerShell)。

如果系统弹出“用户账户控制”提醒，点击 “是”。

脚本会弹出一个蓝色窗口。按照提示按下 回车键 确认默认安装路径，或输入你的搜狗输入法实际安装路径。

方法 B：通过 PowerShell 终端运行（推荐，可以看到报错信息）
点击开始菜单，搜索 PowerShell。

在“Windows PowerShell”上点击右键，选择 “以管理员身份运行”。

在窗口中输入以下命令并回车（假设你的文件在桌面）：

PowerShell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process
(这一步是临时允许脚本运行)

输入脚本的路径并回车，例如：

PowerShell
& "C:\Users\你的用户名\Desktop\run.ps1"
方法 C：使用脚本所在的快捷方式
如果你的系统限制较多，可以在文件夹地址栏输入 powershell 回车，然后输入：

PowerShell
Start-Process powershell -ArgumentList "-File", ".\run.ps1" -Verb RunAs
3. 注意事项
权限需求：脚本开头有 #Requires -RunAsAdministrator，如果不是管理员运行，它会自动退出或报错。

执行策略限制：如果提示“此系统上禁止运行脚本”，请先在管理员模式的 PowerShell 中执行 Set-ExecutionPolicy RemoteSigned。

默认路径：脚本默认处理 C:\Program Files (x86)\SogouInput 和 C:\Windows\SysWOW64\IME\SogouPY 这两个文件夹。如果你的输入法安装在其他盘符，请在脚本运行时手动输入正确的路径。

运行成功后，你可以打开“具有高级安全性的 Windows 防火墙”，在“出站规则”和“入站规则”中看到一堆名为 blocked ... via script 的新规则。
