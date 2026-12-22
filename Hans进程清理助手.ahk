#Requires AutoHotkey v2.0
#SingleInstance Force

CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 定时清理某些不期望运行的进程
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName Hans进程清理助手

; “随便一个进程”用来测试结束进程功能是否 OK
targets := ["BFDesktopTips.exe", "msedge.exe", "随便一个进程.exe", "随便一个进程2.exe"]
DoKillProcess()
SetTimer(DoKillProcess, 30000)

; 绑定快捷键 Win + K
#k:: {
    DoKillProcess()
}

DoKillProcess() {
    dbgInfo := ""
    killedCount := 0
    killedReport := ""

    for procName in targets {
        pids := GetAllPIDs(procName, &dbgInfo)

        for pid in pids {
            try {
                ProcessClose(pid)
                killedCount++
                ; 格式：进程名 (PID: 1234)
                killedReport .= procName " (PID: " pid ")`n"
            } catch {
            }
        }
    }

    if (killedReport != "") {
        killedReport := RTrim(killedReport, "`n")
    }

    if (killedCount > 0) {
        fullKilledReport := "🧹 成功结束了 " killedCount " 个进程！`n" killedReport
        if (killedCount < 3) {
            TrayTip(fullKilledReport, "Hans进程清理助手", 1)
        } else {
            ResultMsgGui("Hans进程清理助手", fullKilledReport)
        }
    } else {
        TrayTip("🧹 未结束任何进程！", "Hans进程清理助手", 1)
    }

    ; MsgBox(dbgInfo, "Hans进程清理助手 - WMI 调试信息", "Iconi") ; dbg
}

GetAllPIDs(procName, &dbgOut) {
    pids := []
    try {
        ; 连接到 Windows WMI 服务
        wmi := ComObjGet("winmgmts:")
        procSql := "SELECT ProcessId FROM Win32_Process WHERE Name='" procName "'"
        dbgOut .= procSql "`n"
        ; 执行 SQL 风格的查询，获取所有匹配的 ProcessId
        ; 用这条命令验证该 sql 的正确性： Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Select-Object ProcessId, Name
        query := wmi.ExecQuery(procSql)

        for proc in query {
            pids.Push(proc.ProcessId)
        }

        dbgOut .= "[" procName "] 找到 " pids.Length " 个进程`n"
    } catch as e {
        dbgOut .= "WMI 查询异常: " e.Message "`n"
    }
    return pids
}

ResultMsgGui(title, text) {
    resGui := Gui("+AlwaysOnTop +Owner +Resize", title)
    resGui.MarginX := 20
    resGui.MarginY := 20
    resGui.SetFont("s10", "Microsoft YaHei")

    resGui.Add("Edit", "w400 h240 ReadOnly", text)

    okBtn := resGui.Add("Button", "w100 y+15 Default", "确定")
    okBtn.OnEvent("Click", (*) => resGui.Destroy())

    resGui.OnEvent("Close", (*) => ExitApp())

    resGui.Show()

    WinWaitClose(resGui)
}
