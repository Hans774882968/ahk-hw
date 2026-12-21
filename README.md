## ahk-hw

用AutoHotkey脚本，让网上冲浪更方便~

## 安装

环境：Windows10

官网： https://www.autohotkey.com/ 。 [exe下载地址](https://www.autohotkey.com/download/ahk-v2.exe)

为了代码高亮和代码格式化，下载Mark Wiemer的VSCode插件： AHK++ (AutoHotkey Plus Plus)

## Hans进程清理助手.ahk

`DoKillProcess`负责所有工作。执行时机：

1. 立即调用一次
2. `SetTimer(DoKillProcess, -30000)`每30s运行一次
3. `#k:: {}`按`Win + K`运行一次

它简单来说就是一个二重循环：遍历所有进程名，然后遍历进程名匹配的所有ProcessId，然后按ProcessId，调用`ProcessClose`关闭进程

`GetAllPIDs`用进程名查询所有匹配的ProcessId。为了验证其正确性，可以用这条PowerShell命令：

```powershell
Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Select-Object ProcessId, Name
```

## 设置HTTP_PROXY.ahk

## 清除HTTP_PROXY.ahk
