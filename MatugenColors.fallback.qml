import QtQuick

// Used until matugen has generated a real palette (first boot, or when the
// greeter cannot read yours). Catppuccin Mocha, mapped onto the same role
// names the matugen template writes. Keep the property list in step with
// matugen/templates/quickshell.qml in the nixos repo.
QtObject {
    readonly property color surface: "#1e1e2e"
    readonly property color surface_container_low: "#181825"
    readonly property color surface_container: "#313244"
    readonly property color surface_container_high: "#45475a"
    readonly property color surface_container_highest: "#585b70"

    readonly property color on_surface: "#cdd6f4"
    readonly property color on_surface_variant: "#a6adc8"
    readonly property color outline: "#6c7086"
    readonly property color outline_variant: "#45475a"

    readonly property color primary: "#89b4fa"
    readonly property color on_primary: "#1e1e2e"
    readonly property color primary_container: "#313244"
    readonly property color on_primary_container: "#89b4fa"
    readonly property color secondary: "#cba6f7"
    readonly property color tertiary: "#f5c2e7"
    readonly property color error: "#f38ba8"

    readonly property color red: "#f38ba8"
    readonly property color green: "#a6e3a1"
    readonly property color yellow: "#f9e2af"
    readonly property color blue: "#89b4fa"
    readonly property color magenta: "#f5c2e7"
    readonly property color cyan: "#94e2d5"
}
