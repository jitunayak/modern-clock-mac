import AppKit
import CoreText

@main
final class ModernClockApplication: NSObject, NSApplicationDelegate {
    private var panel: NSPanel!
    private var statusItem: NSStatusItem!
    private var settingsController: SettingsWindowController?
    private var iconMenuItem: NSMenuItem!
    private var loginMenuItem: NSMenuItem!
    private var moveObserver: NSObjectProtocol?

    static func main() {
        let app = NSApplication.shared
        let delegate = ModernClockApplication()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerBundledFont()
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 620, height: 220), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = NSWindow.Level(rawValue: -1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        let clockView = ClockView(frame: NSRect(x: 0, y: 0, width: 620, height: 220))
        clockView.onToggleMenuBarIcon = { [weak self] in self?.toggleMenuBarIconFromClock() }
        panel.contentView = clockView
        restorePositionOrRecenter()
        moveObserver = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            self?.savePosition()
        }
        panel.orderFrontRegardless()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.title = "◷"
        let menu = NSMenu()
        menu.addItem(withTitle: "Recenter Clock", action: #selector(recenter), keyEquivalent: "r")
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        iconMenuItem = menu.addItem(withTitle: "Hide Menu Bar Icon", action: #selector(toggleMenuBarIcon), keyEquivalent: "")
        loginMenuItem = menu.addItem(withTitle: "Start at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Modern Clock", action: #selector(quit), keyEquivalent: "q")
        statusItem.menu = menu
        statusItem.isVisible = showMenuBarIcon
        updateMenuItems()
    }

    @objc private func recenter() {
        guard let screen = NSScreen.main else { return }
        let frame = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: frame.midX - panel.frame.width / 2, y: frame.midY - panel.frame.height / 2 + 40))
        panel.orderFrontRegardless()
        savePosition()
    }

    private func restorePositionOrRecenter() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "clockPositionX") != nil, defaults.object(forKey: "clockPositionY") != nil {
            panel.setFrameOrigin(NSPoint(x: defaults.double(forKey: "clockPositionX"), y: defaults.double(forKey: "clockPositionY")))
        } else {
            recenter()
        }
    }

    private func savePosition() {
        UserDefaults.standard.set(panel.frame.origin.x, forKey: "clockPositionX")
        UserDefaults.standard.set(panel.frame.origin.y, forKey: "clockPositionY")
    }

    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func toggleMenuBarIcon() { setMenuBarIconVisible(!showMenuBarIcon) }

    func setMenuBarIconVisible(_ visible: Bool) {
        UserDefaults.standard.set(visible, forKey: "showMenuBarIcon")
        UserDefaults.standard.synchronize()
        statusItem.isVisible = visible
        updateMenuItems()
    }

    @objc private func toggleLaunchAtLogin() {
        setLaunchAtLogin(!isLaunchAtLoginEnabled)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        let fileManager = FileManager.default
        let url = launchAgentURL
        if enabled {
            try? fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let executable = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Modern Clock.app/Contents/MacOS/ModernClockMac").path
            let plist: [String: Any] = ["Label": "com.jitunayak.modern-clock", "ProgramArguments": [executable], "RunAtLoad": true]
            (plist as NSDictionary).write(to: url, atomically: true)
        } else {
            try? fileManager.removeItem(at: url)
        }
        updateMenuItems()
    }

    private var showMenuBarIcon: Bool { UserDefaults.standard.object(forKey: "showMenuBarIcon") as? Bool ?? true }
    private var launchAgentURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/com.jitunayak.modern-clock.plist") }
    private var isLaunchAtLoginEnabled: Bool { FileManager.default.fileExists(atPath: launchAgentURL.path) }

    private func updateMenuItems() {
        iconMenuItem?.title = showMenuBarIcon ? "Hide Menu Bar Icon" : "Show Menu Bar Icon"
        loginMenuItem?.state = isLaunchAtLoginEnabled ? .on : .off
    }

    @objc private func showSettings() {
        if settingsController == nil { settingsController = SettingsWindowController() }
        settingsController?.showWindow(nil)
        settingsController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func toggleMenuBarIconFromClock() { setMenuBarIconVisible(!showMenuBarIcon) }

    private func registerBundledFont() {
        guard let url = Bundle.main.url(forResource: "Anurati", withExtension: "otf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

final class ClockView: NSView {
    var onToggleMenuBarIcon: (() -> Void)?
    private var now = Date()
    private var timer: Timer?
    private var styleObserver: NSObjectProtocol?
    private let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "- h:mm a -"; return f
    }()
    private let weekdayFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE"; return f
    }()
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "dd MMM yyyy"; return f
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        styleObserver = NotificationCenter.default.addObserver(forName: .clockStyleChanged, object: nil, queue: .main) { [weak self] _ in
            self?.needsDisplay = true
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let styleObserver { NotificationCenter.default.removeObserver(styleObserver) }
        timer?.invalidate()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.now = Date(); self?.needsDisplay = true
        }
    }

    override func removeFromSuperview() {
        timer?.invalidate(); timer = nil
        super.removeFromSuperview()
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let item = menu.addItem(withTitle: "Toggle Menu Bar Icon", action: #selector(toggleMenuBarIcon), keyEquivalent: "")
        item.target = self
        return menu
    }

    @objc private func toggleMenuBarIcon() { onToggleMenuBarIcon?() }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let time = timeFormatter.string(from: now)
        let weekday = weekdayFormatter.string(from: now).uppercased()
        let date = dateFormatter.string(from: now).uppercased()
        let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.65); shadow.shadowBlurRadius = 9; shadow.shadowOffset = NSSize(width: 0, height: -3)
        let style = ClockStyle.shared
        let displayFont = NSFont(name: "Anurati", size: style.weekdaySize) ?? NSFont(name: "Anurati-Regular", size: style.weekdaySize) ?? NSFont.systemFont(ofSize: style.weekdaySize, weight: .medium)
        let timeAttributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: style.timeSize, weight: .regular), .foregroundColor: style.timeColor, .kern: 1.4, .shadow: shadow]
        let weekdayAttributes: [NSAttributedString.Key: Any] = [.font: displayFont, .foregroundColor: style.weekdayColor, .kern: 3, .shadow: shadow]
        let dateAttributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: style.dateSize, weight: .regular), .foregroundColor: style.dateColor, .kern: 2, .shadow: shadow]
        drawCentered(weekday, y: 122, attributes: weekdayAttributes)
        drawCentered(date, y: 73, attributes: dateAttributes)
        drawCentered(time, y: 35, attributes: timeAttributes)
    }

    private func drawCentered(_ text: String, y: CGFloat, attributes: [NSAttributedString.Key: Any]) {
        let size = (text as NSString).size(withAttributes: attributes)
        (text as NSString).draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: y), withAttributes: attributes)
    }
}

final class ClockStyle {
    static let shared = ClockStyle()
    var weekdaySize: CGFloat = CGFloat(UserDefaults.standard.double(forKey: "weekdaySize")).nonZeroOr(70)
    var dateSize: CGFloat = CGFloat(UserDefaults.standard.double(forKey: "dateSize")).nonZeroOr(22)
    var timeSize: CGFloat = CGFloat(UserDefaults.standard.double(forKey: "timeSize")).nonZeroOr(25)
    var weekdayColor = ClockStyle.color(forKey: "weekdayColor", fallback: .white)
    var dateColor = ClockStyle.color(forKey: "dateColor", fallback: .white.withAlphaComponent(0.9))
    var timeColor = ClockStyle.color(forKey: "timeColor", fallback: .white)

    private static func color(forKey key: String, fallback: NSColor) -> NSColor {
        let d = UserDefaults.standard
        guard d.object(forKey: "\(key).r") != nil else { return fallback }
        return NSColor(calibratedRed: CGFloat(d.double(forKey: "\(key).r")), green: CGFloat(d.double(forKey: "\(key).g")), blue: CGFloat(d.double(forKey: "\(key).b")), alpha: CGFloat(d.double(forKey: "\(key).a")))
    }

    func save() {
        let d = UserDefaults.standard
        d.set(Double(weekdaySize), forKey: "weekdaySize"); d.set(Double(dateSize), forKey: "dateSize"); d.set(Double(timeSize), forKey: "timeSize")
        saveColor(weekdayColor, key: "weekdayColor"); saveColor(dateColor, key: "dateColor"); saveColor(timeColor, key: "timeColor")
        d.synchronize()
    }

    private func saveColor(_ color: NSColor, key: String) {
        guard let c = color.usingColorSpace(.deviceRGB) else { return }
        let d = UserDefaults.standard
        d.set(Double(c.redComponent), forKey: "\(key).r"); d.set(Double(c.greenComponent), forKey: "\(key).g"); d.set(Double(c.blueComponent), forKey: "\(key).b"); d.set(Double(c.alphaComponent), forKey: "\(key).a")
    }

    func reset() {
        weekdaySize = 70; dateSize = 22; timeSize = 25
        weekdayColor = .white; dateColor = .white.withAlphaComponent(0.9); timeColor = .white
        save()
        NotificationCenter.default.post(name: .clockStyleChanged, object: nil)
    }
}

private extension CGFloat {
    func nonZeroOr(_ fallback: CGFloat) -> CGFloat { self > 0 ? self : fallback }
}

extension Notification.Name { static let clockStyleChanged = Notification.Name("ModernClockStyleChanged") }

final class SettingsWindowController: NSWindowController {
    private let style = ClockStyle.shared
    private var sliders: [NSSlider] = []
    private var colorWells: [NSColorWell] = []

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 430, height: 255), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Modern Clock Settings"
        window.center()
        super.init(window: window)
        buildView()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    private func buildView() {
        let view = NSView(frame: window!.contentView!.bounds)
        view.autoresizingMask = [.width, .height]
        window!.contentView = view
        let rows = [("Weekday", style.weekdaySize, style.weekdayColor), ("Date", style.dateSize, style.dateColor), ("Time", style.timeSize, style.timeColor)]
        for (index, row) in rows.enumerated() {
            let y = CGFloat(176 - index * 52)
            let label = NSTextField(labelWithString: row.0)
            label.frame = NSRect(x: 24, y: y + 5, width: 70, height: 20)
            view.addSubview(label)
            let slider = NSSlider(value: Double(row.1), minValue: 12, maxValue: 110, target: self, action: #selector(sliderChanged(_:)))
            slider.frame = NSRect(x: 95, y: y, width: 220, height: 24); slider.tag = index
            view.addSubview(slider); sliders.append(slider)
            let well = NSColorWell(); well.color = row.2; well.frame = NSRect(x: 335, y: y - 1, width: 48, height: 25); well.tag = index
            well.target = self; well.action = #selector(colorChanged(_:))
            view.addSubview(well); colorWells.append(well)
        }
        let reset = NSButton(title: "Reset", target: self, action: #selector(resetSettings))
        reset.bezelStyle = .rounded; reset.frame = NSRect(x: 24, y: 18, width: 85, height: 30); view.addSubview(reset)
        let hint = NSTextField(labelWithString: "Size and color apply instantly")
        hint.textColor = .secondaryLabelColor; hint.frame = NSRect(x: 126, y: 22, width: 230, height: 20); view.addSubview(hint)
    }

    @objc private func sliderChanged(_ sender: NSSlider) {
        if sender.tag == 0 { style.weekdaySize = CGFloat(sender.doubleValue) }
        if sender.tag == 1 { style.dateSize = CGFloat(sender.doubleValue) }
        if sender.tag == 2 { style.timeSize = CGFloat(sender.doubleValue) }
        style.save()
        NotificationCenter.default.post(name: .clockStyleChanged, object: nil)
    }

    @objc private func colorChanged(_ sender: NSColorWell) {
        if sender.tag == 0 { style.weekdayColor = sender.color }
        if sender.tag == 1 { style.dateColor = sender.color }
        if sender.tag == 2 { style.timeColor = sender.color }
        style.save()
        NotificationCenter.default.post(name: .clockStyleChanged, object: nil)
    }

    @objc private func resetSettings() {
        style.reset()
        sliders[0].doubleValue = style.weekdaySize; sliders[1].doubleValue = style.dateSize; sliders[2].doubleValue = style.timeSize
        colorWells[0].color = style.weekdayColor; colorWells[1].color = style.dateColor; colorWells[2].color = style.timeColor
    }
}
