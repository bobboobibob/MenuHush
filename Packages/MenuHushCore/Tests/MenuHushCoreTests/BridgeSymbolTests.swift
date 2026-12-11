import Testing
import MenuHushCore

struct BridgeSymbolTests {
    @Test func privateSymbolsResolveWithoutAccessingPreferences() {
        #expect(ControlCenterPreferencesBackend.symbolsAvailable)
    }
}
