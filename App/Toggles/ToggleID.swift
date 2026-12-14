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
        case .darkMode: return AppLanguage.text("深色模式")
        case .hideDesktopIcons: return AppLanguage.text("隐藏桌面图标")
        case .keepAwake: return AppLanguage.text("保持唤醒")
        case .lockScreen: return AppLanguage.text("锁定屏幕")
        case .emptyTrash: return AppLanguage.text("清空废纸篓")
        case .screenClean: return AppLanguage.text("屏幕清洁")
        case .lowPowerMode: return AppLanguage.text("低电量模式")
        }
    }
}
