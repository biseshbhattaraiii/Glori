import AppKit

@main
@MainActor
enum GloriMain {
    private static let appDelegate = AppDelegate()

    static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        application.delegate = appDelegate
        application.run()
    }
}
