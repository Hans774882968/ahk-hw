#Requires AutoHotkey v2.0
#SingleInstance Force

port := 21081

if not A_IsAdmin {
    try {
        Run("*RunAs " A_ScriptFullPath)
    } catch {
        MsgBox("需要管理员权限才能修改系统级环境变量！", "⚙️ 设置HTTP_PROXY - 权限不足", "Icon!")
    }
    ExitApp
}

proxySettings := Map(
    "HTTP_PROXY", "http://127.0.0.1:" port,
    "HTTPS_PROXY", "https://127.0.0.1:" port
)

regPaths := [
    "HKEY_CURRENT_USER\Environment",
    "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment"
]

setCount := 0
setReport := ""

for path in regPaths {
    for varName, pxyValue in proxySettings {
        try {
            RegWrite(pxyValue, "REG_SZ", path, varName)
            setCount++
            setReport .= varName " = " pxyValue " (来自 " path ")`n"
        } catch as e {
            setReport .= varName " 写入失败 (" path "): " e.Message "`n"
        }
    }
}

if (setCount > 0) {
    msgResult := 0
    ; 0xFFFF = HWND_BROADCAST (广播给所有顶层窗口)
    ; 0x001A = WM_SETTINGCHANGE (设置改变消息)
    ; "Environment" = 告诉系统是环境变量发生了改变
    DllCall("SendMessageTimeout", "Ptr", 0xFFFF, "UInt", 0x001A, "UPtr", 0, "Str", "Environment", "UInt", 0x0002,
        "UInt", 5000, "UPtrP", &msgResult)

    setReport := RTrim(setReport, "`n")
    MsgBox("已成功设置以下环境变量：`n`n" setReport, "⚙️ 设置HTTP_PROXY 完成", "Iconi")
} else {
    MsgBox("未能成功设置 HTTP_PROXY 环境变量，请检查日志或权限qwq", "⚙️ 设置HTTP_PROXY 失败", "Icon!")
}
