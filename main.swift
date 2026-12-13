import AppKit
import ServiceManagement

// MARK: Artwork

struct Act: Decodable {
    let frames: [[String]]
    let drop: [Double]
    let ticks: [Int]
    let still: Int
}

struct Artwork: Decodable {
    let colors: [String: String]
    let acts: [String: Act]

    static func load() -> Artwork {
        let url = Bundle.main.url(forResource: "sprites", withExtension: "json")!
        return try! JSONDecoder().decode(Artwork.self, from: Data(contentsOf: url))
    }
}

func color(_ hex: String) -> NSColor {
    let value = Int(hex.dropFirst(), radix: 16) ?? 0
    return NSColor(
        srgbRed: CGFloat(value >> 16 & 255) / 255, green: CGFloat(value >> 8 & 255) / 255,
        blue: CGFloat(value & 255) / 255, alpha: 1)
}

// MARK: Behaviour

/// What the bat is doing. Holds no clock of its own, so it can be checked without waiting.
struct Mind {
    static let sleepAfter: TimeInterval = 120
    static let tricks: [(id: String, label: String, seconds: TimeInterval)] = [
        ("fly", "Fly", 4), ("flip", "Somersault", 2.4), ("dance", "Dance", 4.8),
        ("love", "Send love", 3.6), ("screech", "Screech", 2.4),
    ]

    var trick: (id: String, ends: TimeInterval)?
    var isDragged = false
    /// Put to bed from the menu: stays asleep until woken, whatever the mouse does.
    var isTuckedIn = false

    mutating func mood(now: TimeInterval, idle: TimeInterval, isClaudeWorking: Bool = false) -> String {
        if isDragged { return "fly" }
        if let trick {
            if now < trick.ends { return trick.id }
            self.trick = nil
        }
        if isTuckedIn { return "asleep" }
        if isClaudeWorking { return "working" }
        return idle >= Mind.sleepAfter ? "asleep" : "awake"
    }

    mutating func perform(_ id: String, now: TimeInterval) {
        guard let chosen = Mind.tricks.first(where: { $0.id == id }) else { return }
        isTuckedIn = false
        trick = (id, now + chosen.seconds)
    }
}

/// Seconds since the mouse or keyboard was last used, in any app. Says nothing
/// about what was typed or clicked, and needs no permission.
func secondsIdle() -> TimeInterval {
    CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
}

/// Whether Claude is working in any session: the pixel-bat-signal mod rewrites a
/// marker file every three seconds while it is. An older one was left by a crash.
enum Claude {
    static let folder = URL.applicationSupportDirectory.appending(path: "Pixel Bat/working")
    static let staysFresh: TimeInterval = 10

    static func isWorking(in folder: URL = folder, at now: Date = .now) -> Bool {
        let key = URLResourceKey.contentModificationDateKey
        let markers = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [key])
        return (markers ?? []).contains { marker in
            let written = try? marker.resourceValues(forKeys: [key]).contentModificationDate
            return written.map { now.timeIntervalSince($0) < staysFresh } ?? false
        }
    }
}

// MARK: Drawing

final class BatView: NSView, NSMenuDelegate {
    static let columns = 17, rows = 12
    let artwork = Artwork.load()
    lazy var colors = artwork.colors.mapValues(color)
    var mind = Mind()
    var mood = "awake"
    var tick = 0
    var frameIndex = 0
    private var grab: NSPoint?
    private var steps = 0
    private var isClaudeWorking = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func step() {
        if steps % 5 == 0 { isClaudeWorking = Claude.isWorking() }
        steps += 1
        let next = mind.mood(
            now: ProcessInfo.processInfo.systemUptime, idle: secondsIdle(), isClaudeWorking: isClaudeWorking)
        tick = next == mood ? tick + 1 : 0
        let act = artwork.acts[next]!
        let isStill = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let index = isStill ? act.still : act.ticks[tick % act.ticks.count]
        if next != mood || index != frameIndex { needsDisplay = true }
        (mood, frameIndex) = (next, index)
    }

    override func draw(_ dirtyRect: NSRect) {
        let act = artwork.acts[mood]!
        let size = bounds.width / CGFloat(Self.columns)
        NSGraphicsContext.current?.shouldAntialias = false
        for (y, row) in act.frames[frameIndex].enumerated() {
            let top = ((CGFloat(y) + CGFloat(act.drop[frameIndex])) * size).rounded()
            for (x, pixel) in row.enumerated() where pixel != "." {
                colors[String(pixel)]?.setFill()
                NSRect(x: CGFloat(x) * size, y: bounds.height - top - size, width: size, height: size).fill()
            }
        }
    }

    // MARK: Clicks: a press that moves drags the bat, one that does not opens its menu.

    override func mouseDown(with event: NSEvent) { grab = event.locationInWindow }

    override func mouseDragged(with event: NSEvent) {
        guard let grab, let window else { return }
        let now = event.locationInWindow
        if !mind.isDragged, hypot(now.x - grab.x, now.y - grab.y) < 4 { return }
        mind.isDragged = true
        mind.isTuckedIn = false
        let mouse = NSEvent.mouseLocation
        window.setFrameOrigin(NSPoint(x: mouse.x - grab.x, y: mouse.y - grab.y))
    }

    override func mouseUp(with event: NSEvent) {
        grab = nil
        if mind.isDragged {
            mind.isDragged = false
            (window as? BatWindow)?.settle()
        } else {
            openMenu(event)
        }
    }

    override func rightMouseDown(with event: NSEvent) { openMenu(event) }

    private func openMenu(_ event: NSEvent) {
        NSMenu.popUpContextMenu(buildMenu(), with: event, for: self)
    }

    func buildMenu() -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector, _ value: Any? = nil, isOn: Bool = false, to target: NSMenu) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.representedObject = value
            item.state = isOn ? .on : .off
            target.addItem(item)
        }
        for trick in Mind.tricks { add(trick.label, #selector(playTrick(_:)), trick.id, to: menu) }
        menu.addItem(.separator())
        add(mind.isTuckedIn ? "Wake up" : "Sleep", #selector(toggleSleep), to: menu)
        let sizes = NSMenu()
        for size in BatWindow.sizes {
            add(size.label, #selector(resize(_:)), size.points, isOn: BatWindow.pixel == size.points, to: sizes)
        }
        let sizeItem = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizes
        menu.addItem(sizeItem)
        menu.addItem(.separator())
        add("Open at login", #selector(toggleLogin), isOn: SMAppService.mainApp.status == .enabled, to: menu)
        add("Quit Pixel Bat", #selector(quit), to: menu)
        return menu
    }

    @objc func playTrick(_ item: NSMenuItem) {
        tick = 0
        mind.perform(item.representedObject as! String, now: ProcessInfo.processInfo.systemUptime)
    }

    @objc func toggleSleep() {
        mind.trick = nil
        mind.isTuckedIn.toggle()
    }

    @objc func resize(_ item: NSMenuItem) {
        BatWindow.pixel = item.representedObject as! Int
        (window as? BatWindow)?.settle()
    }

    @objc func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
}

// MARK: Window

final class BatWindow: NSPanel {
    static let sizes = [(label: "Small", points: 4), (label: "Medium", points: 6), (label: "Large", points: 9)]
    static var pixel: Int {
        get { UserDefaults.standard.object(forKey: "pixel") as? Int ?? 6 }
        set { UserDefaults.standard.set(newValue, forKey: "pixel") }
    }
    let bat = BatView()

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        contentView = bat
        let saved = UserDefaults.standard.string(forKey: "origin").map(NSPointFromString)
        let area = NSScreen.main?.visibleFrame ?? .zero
        setFrameOrigin(saved ?? NSPoint(x: area.maxX - 160, y: area.minY + 24))
        settle()
        NotificationCenter.default.addObserver(
            self, selector: #selector(settle), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// Takes its size, comes back on screen if any of it is off, and remembers where it is.
    @objc func settle() {
        let size = NSSize(width: BatView.columns * Self.pixel, height: BatView.rows * Self.pixel)
        var origin = frame.origin
        let middle = NSPoint(x: frame.midX, y: frame.midY)
        let screen = NSScreen.screens.first { $0.frame.contains(middle) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            origin.x = min(max(origin.x, area.minX), area.maxX - size.width)
            origin.y = min(max(origin.y, area.minY), area.maxY - size.height)
        }
        setFrame(NSRect(origin: origin, size: size), display: true)
        UserDefaults.standard.set(NSStringFromPoint(origin), forKey: "origin")
    }
}

// MARK: Checks, run with --check <folder>

func check(_ folder: String) -> Never {
    func expect(_ isTrue: Bool, _ what: String) {
        print(isTrue ? "pass" : "FAIL", what)
        if !isTrue { exit(1) }
    }
    var mind = Mind()
    expect(mind.mood(now: 0, idle: 119) == "awake", "awake before two idle minutes")
    expect(mind.mood(now: 0, idle: 120) == "asleep", "asleep at two idle minutes")
    expect(mind.mood(now: 0, idle: 0) == "awake", "wakes when the mouse or keyboard is used")
    for trick in Mind.tricks {
        mind.perform(trick.id, now: 10)
        expect(mind.mood(now: 10, idle: 0) == trick.id, "\(trick.label) plays")
        expect(mind.mood(now: 10 + trick.seconds, idle: 0) == "awake", "\(trick.label) ends")
    }
    mind.isTuckedIn = true
    expect(mind.mood(now: 0, idle: 0) == "asleep", "Sleep holds while the Mac is in use")
    mind.perform("fly", now: 0)
    expect(mind.mood(now: 9, idle: 0) == "awake", "a trick wakes it")
    expect(mind.mood(now: 9, idle: 500, isClaudeWorking: true) == "working", "flaps while Claude works, even when you are away")
    mind.isTuckedIn = true
    expect(mind.mood(now: 9, idle: 0, isClaudeWorking: true) == "asleep", "Sleep holds while Claude works")
    mind.isTuckedIn = false

    let markers = URL(fileURLWithPath: folder).appending(path: "working-\(UUID().uuidString)")
    expect(!Claude.isWorking(in: markers), "no marker folder: not working")
    try! FileManager.default.createDirectory(at: markers, withIntermediateDirectories: true)
    try! Data().write(to: markers.appending(path: "a"))
    expect(Claude.isWorking(in: markers), "fresh marker: working")
    expect(!Claude.isWorking(in: markers, at: .now + 11), "stale marker: not working")

    let view = BatView(frame: NSRect(x: 0, y: 0, width: 17 * 8, height: 12 * 8))
    for (mood, act) in view.artwork.acts {
        expect(act.ticks.allSatisfy(act.frames.indices.contains), "\(mood) frames exist")
        view.mood = mood
        view.frameIndex = act.still
        let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: image)
        try! image.representation(using: .png, properties: [:])!
            .write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(mood).png"))
    }
    print("menu:", view.buildMenu().items.map { $0.isSeparatorItem ? "--" : $0.title }.joined(separator: " | "))
    exit(0)
}

// MARK: Start

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
if let flag = CommandLine.arguments.firstIndex(of: "--check") { check(CommandLine.arguments[flag + 1]) }
let window = BatWindow()
window.orderFrontRegardless()
let timer = Timer(timeInterval: 0.1, repeats: true) { _ in MainActor.assumeIsolated { window.bat.step() } }
timer.tolerance = 0.02
RunLoop.main.add(timer, forMode: .common)
app.run()
