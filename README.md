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

在`清除HTTP_PROXY.ahk`的基础上进行扩展得到第一版，然后第二版加上了GUI

没想到AutoHotKey就内置了GUI能力，开发体验还不错~具体的`+AlwaysOnTop +Resize`，`Btn := MyGui.Add("Text", "w480 h36 y+15 Center 0x200 Background0x28a745 cWhite", "确定并应用")`之类的用法，学过前端都不难看懂。但是LLM在这方面表现一般，幻觉比较多，建议多看[官方文档](https://www.autohotkey.com/docs/v2/lib/GuiControls.htm)慢慢调整

输出结果示例：

```
已成功设置以下环境变量：

HTTPS_PROXY = https://127.0.0.1:11451 (来自 HKEY_CURRENT_USER\Environment)
HTTP_PROXY = http://127.0.0.1:11451 (来自 HKEY_CURRENT_USER\Environment)
HTTPS_PROXY = https://127.0.0.1:11451 (来自 HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment)
HTTP_PROXY = http://127.0.0.1:11451 (来自 HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment)
```

为了让输出结果可复制，新增函数`ResultMsgGui`。刚加上这段代码时发现虽然修改成功，但会闪退。这是因为它后面就没有任何操作了，AutoHotKey就会自行处理好退出操作。为此，需要调用`WinWaitClose(resGui)`，让AutoHotKey等待用户操作后再退出

## 清除HTTP_PROXY.ahk

提权：

```cpp
if not A_IsAdmin {
    try {
        Run("*RunAs " A_ScriptFullPath)
    } catch {
        MsgBox("需要管理员权限才能清理系统级环境变量！", "🧹 清除HTTP_PROXY - 权限不足", "Icon!")
    }
    ExitApp
}
```

主要使用的API：`RegDelete(path, varName)`

修改环境变量后要进行广播，告诉其他进程环境变量被修改了：

```cpp
msgResult := 0
; 0xFFFF = HWND_BROADCAST (广播给所有顶层窗口)
; 0x001A = WM_SETTINGCHANGE (设置改变消息)
; "Environment" = 告诉系统是环境变量发生了改变
DllCall("SendMessageTimeout", "Ptr", 0xFFFF, "UInt", 0x001A, "UPtr", 0, "Str", "Environment", "UInt", 0x0002,
    "UInt", 5000, "UPtrP", &msgResult)
```

## 自定义exe版本信息

主要知识点： [ahk脚本编译器指令](https://wyagd001.github.io/v2/docs/misc/Ahk2ExeDirectives.htm)

参考 https://www.ahk66.com/732 的代码，我写出了如下代码（`设置HTTP_PROXY.ahk`）：

```cpp
CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 方便地设置环境变量HTTP_PROXY和HTTPS_PROXY
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName 设置HTTP_PROXY
```

这里`U_version`变量遍历前面的代码，用正则表达式匹配出了版本号，于是后面的指令都可以使用这个变量
