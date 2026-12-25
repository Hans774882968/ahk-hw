#Requires AutoHotkey v2.0
#SingleInstance Force

CurrentToolVersion := "0.1.0"
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetFileVersion %U_version%
;@Ahk2Exe-SetCompanyName hans7
;@Ahk2Exe-SetCopyright hans7
;@Ahk2Exe-SetDescription 监听并清理某些不期望运行的进程
;@Ahk2Exe-SetProductVersion %U_version%
;@Ahk2Exe-SetProductName Hans进程清理助手

; “随便一个进程”用来测试结束进程功能是否 OK
global TargetList := ["BFDesktopTips.exe", "msedge.exe", "随便一个进程.exe", "随便一个进程2.exe"]
global EventSink := ""
global WMIService := ""

if not A_IsAdmin {
    try {
        Run("*RunAs " A_ScriptFullPath)
    } catch {
        MsgBox("需要管理员权限才能正常清除不期望的进程！", "🧹 Hans进程清理助手 - 权限不足", "Icon!")
    }
    ExitApp
}

ManualKillAll()
StartProcessWatcher()

; 绑定快捷键 Win + K
#k:: {
    ManualKillAll()
}

StartProcessWatcher() {
    global EventSink, WMIService
    try {
        ; impersonate 级别：订阅系统级进程事件必须
        WMIService := ComObjGet("winmgmts:{impersonationLevel=impersonate}!\\.\root\cimv2")
        EventSink := ComObject("WbemScripting.SWbemSink")
        ComObjConnect(EventSink, "ProcessEvent_")

        ; Win32_ProcessStartTrace 是纯事件类，进程一创建就推送
        query := "SELECT * FROM Win32_ProcessStartTrace"
        WMIService.ExecNotificationQueryAsync(EventSink, query)

        TrayTip("🛡️ 进程监听已启动`n监听目标: " JoinArray(", ", TargetList), "Hans进程清理助手", 1)
    } catch as e {
        MsgBox("启动 WMI 事件监听失败：`n" e.Message "`n`n请确认以管理员身份运行。",
            "Hans进程清理助手", "Icon!")
    }
}

; SWbemSink 的核心回调：每收到一条事件就进来
ProcessEvent_OnObjectReady(objWbemObject, objWbemAsyncContext, *) {
    killedCount := 0
    killedReport := ""

    try {
        procName := objWbemObject.ProcessName
        pid := objWbemObject.ProcessID

        for target in TargetList {
            if (StrLower(target) == StrLower(procName)) {
                try {
                    ProcessClose(pid)
                    killedCount++
                    killedReport .= procName " (PID: " pid ")`n"
                }
                break
            }
        }
    } catch {
        ; 事件处理期间任何异常都不能向外抛
    }
    KillReport(killedCount, killedReport, "ProcessEvent_OnObjectReady")
}

; 监听被中断时（极少见，比如 WMI 服务重启）自动重连
ProcessEvent_OnCompleted(hResult, objWbemErrorObject, objWbemAsyncContext, *) {
    TrayTip("⚠️ 进程监听中断 (HRESULT: " hResult ")，3 秒后重试…", "Hans进程清理助手", 2)
    SetTimer(() => StartProcessWatcher(), -3000)
}

; 手动全量扫描
ManualKillAll() {
    killedCount := 0
    killedReport := ""

    for procName in TargetList {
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

    KillReport(killedCount, killedReport, "manual")
    ; MsgBox(dbgInfo, "Hans进程清理助手 - WMI 调试信息", "Iconi") ; dbg
}

KillReport(killedCount, killedReport, src) {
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
        if (src == "manual") {
            TrayTip("🧹 未结束任何进程！", "Hans进程清理助手 - 手动清理", 1)
        }
    }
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

JoinArray(sep, arr) {
    out := ""
    for i, v in arr {
        if (i > 1)
            out .= sep
        out .= v
    }
    return out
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
