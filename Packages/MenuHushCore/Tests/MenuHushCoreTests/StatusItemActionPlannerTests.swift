import Testing
@testable import MenuHushCore

struct StatusItemActionPlannerTests {
    @Test(arguments: [
        (true, true, AccessStatus.denied, true, StatusItemClickAction.togglePopover),
        (true, false, .granted, false, .togglePopover),
        (false, true, .denied, true, .closePopoverOnly),
        (false, true, .granted, false, .closePopoverOnly),
        (false, false, .denied, true, .openSettings),
        (false, false, .unsupported, false, .openSettings),
        (false, false, .granted, true, .openPopoverForError),
        (false, false, .granted, false, .toggleReveal)
    ])
    func routesClick(secondary: Bool, shown: Bool, access: AccessStatus, error: Bool, expected: StatusItemClickAction) {
        #expect(StatusItemActionPlanner.resolveClick(isSecondaryClick: secondary, isPopoverShown: shown,
                                                     access: access, hasSystemError: error) == expected)
    }
}
