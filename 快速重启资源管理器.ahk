#Requires AutoHotkey v2.0
#SingleInstance Force

CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 快速重启资源管理器
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName 快速重启资源管理器

; Ctrl + Shift + E
^+e:: {
    ; 强制结束 explorer.exe 进程，Hide 参数用于隐藏黑色的命令行窗口
    RunWait("taskkill /f /im explorer.exe", , "Hide")
    ; 稍微等待 500 毫秒，确保进程彻底退出，避免启动冲突
    Sleep(500)
    ; 重启资源管理器
    Run("explorer.exe")
}
