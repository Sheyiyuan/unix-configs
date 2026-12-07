// GNOME 风格顶栏：Activities / 时钟 / 状态区
var p = panels()[0];
if (!p) {
    print("no panel found");
} else {
    // 顶部、全宽、固定高度、不浮动
    p.location = "top";
    p.floating = false;
    p.hiding = "none";
    p.height = 34;
    p.alignment = "left";

    var geo = screenGeometry(p.screen);
    p.minimumLength = geo.width;
    p.maximumLength = geo.width;

    // 清空原面板组件（原配置已备份）
    var ws = p.widgets();
    for (var i = ws.length - 1; i >= 0; i--) {
        ws[i].remove();
    }

    // 左侧：应用网格（对应 GNOME Activities / App Grid）
    var kickoff = p.addWidget("org.kde.plasma.kickoff");
    kickoff.currentConfigGroup = ["General"];
    kickoff.writeConfig("icon", "view-app-grid-symbolic");

    // 弹性空白
    var leftSpacer = p.addWidget("org.kde.plasma.panelspacer");
    leftSpacer.writeConfig("expanding", true);

    // 中间：时钟（精确到秒，日期后显示星期）
    var clock = p.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showSeconds", 2);
    clock.writeConfig("showDate", true);
    clock.writeConfig("dateFormat", "custom");
    clock.writeConfig("customDateFormat", "yyyy/M/d ddd");

    // 弹性空白
    var rightSpacer = p.addWidget("org.kde.plasma.panelspacer");
    rightSpacer.writeConfig("expanding", true);

    // 右侧：系统资源预览（CPU / 内存 / 磁盘 IO）
    var preview = p.addWidget("org.cf.sysmonitorpreview");
    if (!preview) {
        print("system resource preview applet not installed");
    }

    // 右侧：系统状态区
    p.addWidget("org.kde.plasma.systemtray");

    print("panel updated: widgets=" + p.widgets().length + " width=" + p.maximumLength);
}
