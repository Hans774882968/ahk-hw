; 绑定快捷键 Win + K
#k:: {
    ; 结束进程，忽略错误（如果进程不存在）
    try ProcessClose("BFDesktopTips.exe")
    try ProcessClose("msedge.exe")

    ToolTip("已清理 BFDesktopTips.exe msedge.exe")
    SetTimer(() => ToolTip(), -2000)
}
