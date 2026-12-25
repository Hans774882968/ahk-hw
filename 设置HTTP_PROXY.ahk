#Requires AutoHotkey v2.0
#SingleInstance Force

CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 方便地设置环境变量HTTP_PROXY和HTTPS_PROXY
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName 设置HTTP_PROXY

if (A_Args.Length >= 4) {
    portVal := A_Args[1]
    httpUrl := A_Args[2]
    httpsUrl := A_Args[3]
    ApplySettingsDirectly(portVal, httpUrl, httpsUrl, true)
    ExitApp
}

MyGui := Gui("+AlwaysOnTop +Resize", "设置HTTP_PROXY v" CurrentToolVersion " - Made by hans7 with ❤")
MyGui.MarginX := 20
MyGui.MarginY := 20
MyGui.SetFont("s10", "Microsoft YaHei")

MyGui.Add("Text", "w480 y+15", "本机代理端口号:")
PortEdit := MyGui.Add("Edit", "w480 y+2 h22", "21081")

MyGui.Add("Text", "w480 y+15", "HTTP_PROXY 自定义 URL（优先级更高）:")
HttpEdit := MyGui.Add("Edit", "w480 y+2 h22")

MyGui.Add("Text", "w480 y+15", "HTTPS_PROXY 自定义 URL（优先级更高）:")
HttpsEdit := MyGui.Add("Edit", "w480 y+2 h22")

AdminCheck := MyGui.Add("CheckBox", "w480 y+15", "🛡️ 开启管理员权限 (用于修改系统级环境变量)")
AdminCheck.Value := 1

; 用固定高度的Text模拟按钮，高度要比文本的高度大一些
Btn := MyGui.Add("Text", "w480 h36 y+15 Center 0x200 Background0x28a745 cWhite", "确定并应用")
Btn.OnEvent("Click", ApplySettings)

MyGui.Show()
return

ApplySettings(*) {
    portVal := Trim(PortEdit.Value)
    httpUrl := Trim(HttpEdit.Value)
    httpsUrl := Trim(HttpsEdit.Value)
    needAdmin := AdminCheck.Value

    if (httpUrl == "" && httpsUrl == "" && !IsInteger(portVal)) {
        MsgBox("端口号必须是纯数字！", "⚠️ 输入错误", "Icon!")
        return
    }

    if (needAdmin && !A_IsAdmin) {
        cmd := '*RunAs "' A_ScriptFullPath '" "' portVal '" "' httpUrl '" "' httpsUrl '" "1"'
        try {
            Run(cmd)
        } catch {
            MsgBox("提权请求被拒绝，请手动右键此脚本选择【以管理员身份运行】qwq", "⚠️ 提权失败", "Icon!")
        }
        ExitApp
    }

    MyGui.Destroy()
    ApplySettingsDirectly(portVal, httpUrl, httpsUrl, needAdmin)
}

ApplySettingsDirectly(portVal, httpUrl, httpsUrl, needAdmin) {
    finalHttpProxy := (httpUrl != "") ? httpUrl : "http://127.0.0.1:" portVal
    finalHttpsProxy := (httpsUrl != "") ? httpsUrl : "https://127.0.0.1:" portVal

    proxySettings := Map(
        "HTTP_PROXY", finalHttpProxy,
        "HTTPS_PROXY", finalHttpsProxy
    )

    regPaths := ["HKEY_CURRENT_USER\Environment"]
    if (A_IsAdmin) {
        regPaths.Push("HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Environment")
    }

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
        ResultMsgGui("设置HTTP_PROXY 完成", "已成功设置以下环境变量：`n`n" setReport)
    } else {
        MsgBox("未能成功设置 HTTP_PROXY 环境变量，请检查日志或权限qwq", "⚙️ 设置HTTP_PROXY 失败", "Icon!")
    }
}

ResultMsgGui(title, text) {
    resGui := Gui("+AlwaysOnTop +Owner +Resize", title)
    resGui.MarginX := 20
    resGui.MarginY := 20
    resGui.SetFont("s10", "Microsoft YaHei")

    resGui.Add("Edit", "w400 h240 ReadOnly", text)

    okBtn := resGui.Add("Button", "w100 y+15 Default", "确定")
    okBtn.OnEvent("Click", (*) => resGui.Destroy())

    resGui.OnEvent("Close", (*) => resGui.Destroy())

    resGui.Show()

    WinWaitClose(resGui)
}
