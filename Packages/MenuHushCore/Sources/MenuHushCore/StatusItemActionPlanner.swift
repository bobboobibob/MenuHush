public enum StatusItemClickAction: Equatable, Sendable {
    case togglePopover, closePopoverOnly, openSettings, openPopoverForError, toggleReveal
}

public enum StatusItemActionPlanner {
    public static func resolveClick(
        isSecondaryClick: Bool,
        isPopoverShown: Bool,
        access: AccessStatus,
        hasSystemError: Bool
    ) -> StatusItemClickAction {
        if isSecondaryClick { return .togglePopover }
        if isPopoverShown { return .closePopoverOnly }
        if access != .granted { return .openSettings }
        if hasSystemError { return .openPopoverForError }
        return .toggleReveal
    }
}
