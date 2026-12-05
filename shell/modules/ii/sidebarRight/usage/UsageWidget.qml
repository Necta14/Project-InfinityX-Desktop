import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// "Limit usages" tab in Quick Glance. One secondary tab per provider; Claude Code is the first.
Item {
    id: root
    property var tabButtonList: [
        {"name": "Claude Code", "iconImage": "anthropic-symbolic.svg"}
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        SecondaryTabBar {
            id: tabBar
            currentIndex: 0
            Repeater {
                model: root.tabButtonList
                delegate: SecondaryTabButton {
                    buttonText: modelData.name
                    buttonIcon: modelData.icon ?? ""
                    buttonIconImage: modelData.iconImage ?? ""
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 12
            Layout.rightMargin: 10
            spacing: 14

            LimitRow {
                label: Translation.tr("Session (5 hours)")
                icon: "hourglass_top"
                window: ClaudeUsage.fiveHour
            }
            LimitRow {
                label: Translation.tr("Weekly")
                icon: "date_range"
                window: ClaudeUsage.weekly
            }
            LimitRow {
                label: Translation.tr("Fable (weekly)")
                icon: "auto_awesome"
                window: ClaudeUsage.fable
                emptyText: ClaudeUsage.source === "api" ? Translation.tr("Not reported by the server") : Translation.tr("Only available through the API")
            }

            Item { Layout.fillHeight: true }

            // Footer: freshness of the data
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                spacing: 6
                MaterialSymbol {
                    text: (ClaudeUsage.stale || ClaudeUsage.error) ? "sync_problem" : "sync"
                    iconSize: Appearance.font.pixelSize.normal
                    color: (ClaudeUsage.stale || ClaudeUsage.error) ? Appearance.colors.colError : Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    text: {
                        if (!ClaudeUsage.available)
                            return ClaudeUsage.errorText() || Translation.tr("Loading…");
                        const parts = [ClaudeUsage.formatAge()];
                        if (ClaudeUsage.error)
                            parts.push(ClaudeUsage.errorText());
                        else if (ClaudeUsage.modelName)
                            parts.push(ClaudeUsage.modelName);
                        return parts.join(" · ");
                    }
                }
            }
        }
    }

    component LimitRow: ColumnLayout {
        id: row
        property string label
        property string icon
        property var window: null
        property string emptyText: Translation.tr("No data")
        readonly property bool hasData: window !== null
        readonly property real used: hasData ? window.used : 0
        readonly property bool high: used >= 80

        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            MaterialSymbol {
                text: row.icon
                iconSize: Appearance.font.pixelSize.larger
                color: row.high ? Appearance.colors.colError : Appearance.colors.colOnLayer1
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: row.label
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                text: row.hasData ? `${Math.round(row.used)}%` : "–"
                font.pixelSize: Appearance.font.pixelSize.large
                font.weight: Font.DemiBold
                color: row.high ? Appearance.colors.colError : Appearance.colors.colOnLayer1
            }
        }

        StyledProgressBar {
            Layout.fillWidth: true
            value: row.used / 100
            highlightColor: row.high ? Appearance.colors.colError : Appearance.colors.colPrimary
            opacity: row.hasData ? 1 : 0.4
        }

        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            text: row.hasData
                ? (row.window.resetsAt ? Translation.tr("Resets %1").arg(ClaudeUsage.formatReset(row.window.resetsAt)) : "")
                : row.emptyText
        }
    }
}
