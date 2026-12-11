import Foundation
@testable import MenuHushCore

enum Fixtures {
    static let alpha = "com.example.alpha"
    static let beta = "com.example.beta"
    static let sampleXML = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0"><array>
    <dict><key>bundle</key><dict><key>_0</key><string>com.example.alpha</string></dict></dict>
    <dict><key>isAllowed</key><true/><key>menuItemLocations</key><array><dict><key>bundle</key><dict><key>_0</key><string>com.example.alpha</string></dict></dict></array></dict>
    <dict><key>bundle</key><dict><key>_0</key><string>com.example.beta</string></dict></dict>
    <dict><key>isAllowed</key><false/><key>menuItemLocations</key><array><dict><key>bundle</key><dict><key>_0</key><string>com.example.beta.helper</string></dict></dict></array></dict>
    <dict><key>bundle</key><dict><key>_0</key><string>com.example.adhoc</string></dict></dict>
    <dict><key>isAllowed</key><true/><key>menuItemLocations</key><array><dict><key>adhocBinary</key><dict><key>_0</key><dict><key>relative</key><string>file:///Applications/Adhoc.app/Contents/MacOS/Adhoc</string></dict></dict></dict></array></dict>
    <dict><key>futureKind</key><dict><key>_0</key><string>x</string></dict></dict>
    <dict><key>isAllowed</key><true/><key>futureField</key><integer>42</integer></dict>
    </array></plist>
    """

    static func sampleData() throws -> Data {
        let value = try PropertyListSerialization.propertyList(from: Data(sampleXML.utf8), format: nil)
        return try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
    }

    static func data(_ value: PlistValue) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: value.propertyListObject, format: .binary, options: 0)
    }

    static func key(_ id: String) -> PlistValue { .dictionary(["bundle": .dictionary(["_0": .string(id)])]) }
}
