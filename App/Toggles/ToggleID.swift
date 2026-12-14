import Foundation

enum ToggleID: String, CaseIterable, Codable, Identifiable {
    case darkMode
    case hideDesktopIcons
    case keepAwake
    case lockScreen
    case emptyTrash
    case screenClean
    case lowPowerMode

    var id: String { rawValue }

    static let defaultOrder: [ToggleID] = [
        .darkMode,
        .hideDesktopIcons,
        .keepAwake,
        .lowPowerMode,
        .screenClean,
        .emptyTrash,
        .lockScreen,
    ]

    var displayName: String {
        switch self {
        case .darkMode: return String(localized: "深色模式")
        case .hideDesktopIcons: return String(localized: "隐藏桌面图标")
        case .keepAwake: return String(localized: "保持唤醒")
        case .lockScreen: return String(localized: "锁定屏幕")
        case .emptyTrash: return String(localized: "清空废纸篓")
        case .screenClean: return String(localized: "屏幕清洁")
        case .lowPowerMode: return String(localized: "低电量模式")
        }
    }
}
