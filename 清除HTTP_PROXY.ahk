#Requires AutoHotkey v2.0
#SingleInstance Force

CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 方便地删除环境变量HTTP_PROXY和HTTPS_PROXY
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName 清除HTTP_PROXY

if not A_IsAdmin {
    try {
        Run("*RunAs " A_ScriptFullPath)
    } catch {
        MsgBox("需要管理员权限才能清理系统级环境变量！", "🧹 清除HTTP_PROXY - 权限不足", "Icon!")
    }
    ExitApp
}

targetVars := ["HTTP_PROXY", "HTTPS_PROXY"]
regPaths := [
    "HKEY_CURRENT_USER\Environment",
    "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment"
]

deletedCount := 0
deletedReport := ""

for path in regPaths {
    for varName in targetVars {
        try {
            RegDelete(path, varName)
            deletedCount++
            deletedReport .= varName " (来自 " path ")`n"
        } catch as e {
        }
    }
}

if (deletedCount > 0) {
    msgResult := 0
    ; 0xFFFF = HWND_BROADCAST (广播给所有顶层窗口)
    ; 0x001A = WM_SETTINGCHANGE (设置改变消息)
    ; "Environment" = 告诉系统是环境变量发生了改变
    DllCall("SendMessageTimeout", "Ptr", 0xFFFF, "UInt", 0x001A, "UPtr", 0, "Str", "Environment", "UInt", 0x0002,
        "UInt", 5000, "UPtrP", &msgResult)

    deletedReport := RTrim(deletedReport, "`n")
    MsgBox("已删除以下环境变量：`n`n" deletedReport, "🧹 清除HTTP_PROXY", "Iconi")
} else {
    MsgBox("未删除 HTTP_PROXY 环境变量", "🧹 清除HTTP_PROXY", "Iconi")
}
