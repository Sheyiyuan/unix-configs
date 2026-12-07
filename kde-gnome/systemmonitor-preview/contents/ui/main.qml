import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.title: i18n("系统资源预览")

    readonly property int updateInterval: 1000

    function formatRate(value) {
        const v = Number(value);
        if (!isFinite(v) || v <= 0) {
            return "0B/s";
        }
        const units = ["B/s", "K/s", "M/s", "G/s", "T/s"];
        let n = v;
        let i = 0;
        while (n >= 1024 && i < units.length - 1) {
            n /= 1024;
            i++;
        }
        return (i === 0 ? n.toFixed(0) : n.toFixed(1)) + units[i];
    }

    readonly property real ioTotal: Number(ioRead.value || 0) + Number(ioWrite.value || 0)

    toolTipMainText: i18n("系统资源")
    toolTipSubText: "CPU " + cpuUsage.formattedValue
        + "\n" + i18n("内存") + " " + memUsed.formattedValue + " / " + memTotal.formattedValue
        + "（" + memUsage.formattedValue + "）"
        + "\n" + i18n("磁盘 IO") + " " + formatRate(ioTotal)
        + "（" + i18n("读") + " " + ioRead.formattedValue + " / " + i18n("写") + " " + ioWrite.formattedValue + "）"

    Sensors.Sensor {
        id: cpuUsage
        sensorId: "cpu/all/usage"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: load1
        sensorId: "cpu/loadaverages/loadaverage1"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: memUsage
        sensorId: "memory/physical/usedPercent"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: memUsed
        sensorId: "memory/physical/used"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: memTotal
        sensorId: "memory/physical/total"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: ioRead
        sensorId: "disk/all/read"
        updateRateLimit: root.updateInterval
    }

    Sensors.Sensor {
        id: ioWrite
        sensorId: "disk/all/write"
        updateRateLimit: root.updateInterval
    }

    compactRepresentation: Item {
        id: compact

        implicitWidth: compactRow.implicitWidth + Kirigami.Units.smallSpacing * 2
        implicitHeight: compactRow.implicitHeight + Kirigami.Units.smallSpacing

        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight

        RowLayout {
            id: compactRow
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing * 1.5

            RowLayout {
                spacing: Kirigami.Units.smallSpacing / 2
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: "CPU"
                    color: Kirigami.Theme.disabledTextColor
                    font: Kirigami.Theme.smallFont
                }
                Text {
                    text: cpuUsage.formattedValue
                    color: Kirigami.Theme.textColor
                    font: Kirigami.Theme.defaultFont
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                color: Kirigami.Theme.textColor
                opacity: 0.18
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing / 2
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: i18n("内存")
                    color: Kirigami.Theme.disabledTextColor
                    font: Kirigami.Theme.smallFont
                }
                Text {
                    text: memUsage.formattedValue
                    color: Kirigami.Theme.textColor
                    font: Kirigami.Theme.defaultFont
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                color: Kirigami.Theme.textColor
                opacity: 0.18
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing / 2
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: "IO"
                    color: Kirigami.Theme.disabledTextColor
                    font: Kirigami.Theme.smallFont
                }
                Text {
                    text: root.formatRate(root.ioTotal)
                    color: Kirigami.Theme.textColor
                    font: Kirigami.Theme.defaultFont
                }
            }
        }
    }

    fullRepresentation: Item {
        implicitWidth: Kirigami.Units.gridUnit * 17
        implicitHeight: details.implicitHeight + Kirigami.Units.largeSpacing * 2

        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight

        ColumnLayout {
            id: details
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                text: i18n("系统资源")
                level: 2
                Layout.bottomMargin: Kirigami.Units.smallSpacing
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing

                Text { text: "CPU"; color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: cpuUsage.formattedValue
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }

                Text { text: i18n("内存"); color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: memUsed.formattedValue + " / " + memTotal.formattedValue
                        + "（" + memUsage.formattedValue + "）"
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }

                Text { text: i18n("磁盘读取"); color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: ioRead.formattedValue
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }

                Text { text: i18n("磁盘写入"); color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: ioWrite.formattedValue
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }

                Text { text: i18n("总 IO"); color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: root.formatRate(root.ioTotal)
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }

                Text { text: i18n("1 分钟负载"); color: Kirigami.Theme.disabledTextColor }
                Text {
                    text: load1.formattedValue
                    color: Kirigami.Theme.textColor
                    Layout.alignment: Qt.AlignRight
                }
            }
        }
    }
}
