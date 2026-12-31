import AppKit
import ImageIO
import UniformTypeIdentifiers
import WebKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let f = NSScreen.main!.visibleFrame
class FloatingPanel: NSPanel {
  override func constrainFrameRect(_ rect: NSRect, to screen: NSScreen?) -> NSRect { rect }
}
let win = FloatingPanel(
  contentRect: NSRect(x: f.maxX - 410, y: f.minY + 10, width: 400, height: 280),
  styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
class Page: WKWebView {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
let page = Page(frame: NSRect(x: 0, y: 0, width: 400, height: 280))
page.setValue(false, forKey: "drawsBackground")
win.contentView = page
win.backgroundColor = .clear
win.isOpaque = false
win.hasShadow = false
win.hidesOnDeactivate = false
win.level = .floating
win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
let url = Bundle.main.url(forResource: "corner", withExtension: "html")!
var zoom: CGFloat = 1
var desk = false
var home = win.frame.origin
var target: Int?
var offset: CGPoint?
var boxes = [CGRect]()
var nextPoll = 0.0
func js(_ s: String) { page.evaluateJavaScript(s, completionHandler: nil) }
func bound(_ x: CGFloat, _ l: CGFloat, _ h: CGFloat) -> CGFloat { max(l, min(h, x)) }
func windows() -> [(Int, CGRect)] {
  let list =
    CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
    as? [[String: Any]] ?? []
  var found = [(Int, CGRect)]()
  var covered = [CGRect]()
  for w in list {
    guard w["kCGWindowLayer"] as? Int == 0, let id = w["kCGWindowNumber"] as? Int,
      let b = w["kCGWindowBounds"] as? [String: CGFloat], let x = b["X"], let y = b["Y"],
      let width = b["Width"], let height = b["Height"], width > 50, height > 40
    else { continue }
    let rect = CGRect(
      x: x, y: NSScreen.screens[0].frame.maxY - y - height, width: width, height: height)
    let strip = CGRect(x: rect.midX - 98, y: rect.maxY - 5, width: 196, height: 68)
    if NSScreen.screens.contains(where: { $0.visibleFrame.contains(strip) }) && width > 310
      && height > 180 && !covered.contains(where: { $0.intersects(strip) })
      && (width < f.width - 5 || height < f.height - 5)
    {
      found.append((id, rect))
    }
    covered.append(rect)
  }
  return found
}
func attach(_ r: CGRect) {
  win.setFrameOrigin(CGPoint(x: r.midX - 200 * zoom, y: r.maxY - 100 * zoom))
}
func restore() {
  if target != nil {
    target = nil
    win.setFrameOrigin(home)
  }
}
let testing = CommandLine.arguments.contains("--check")
let pairFile =
  (testing
  ? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  : FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("CornerPersonal")).appendingPathComponent("pair.json")
func savedPair() -> String {
  guard let data = try? Data(contentsOf: pairFile),
    let a = try? JSONDecoder().decode([String].self, from: data), a.count == 2
  else { return "[\"\",\"\"]" }
  return String(decoding: data, as: UTF8.self)
}
let editor = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 510, height: 426), styleMask: [.titled, .closable],
  backing: .buffered, defer: false)
editor.title = "两个人的桌角"
editor.isReleasedWhenClosed = false
editor.center()
let editView = WKWebView(frame: editor.contentView!.bounds)
editor.contentView = editView
func showEditor() {
  let file = Bundle.main.url(forResource: "editor", withExtension: "html")!
  editView.loadFileURL(file, allowingReadAccessTo: file.deletingLastPathComponent())
  app.activate(ignoringOtherApps: true)
  editor.makeKeyAndOrderFront(nil)
}
class EditBridge: NSObject, WKScriptMessageHandler {
  func userContentController(_ controller: WKUserContentController, didReceive m: WKScriptMessage) {
    if m.body as? String == "ready" {
      editView.evaluateJavaScript("loadPair(\(savedPair()))")
      return
    }
    if let i = m.body as? Int, (0...1).contains(i) {
      let panel = NSOpenPanel()
      panel.allowedContentTypes = [.image]
      panel.allowsMultipleSelection = false
      panel.beginSheetModal(for: editor) { response in
        guard response == .OK, let file = panel.url else { return }
        let opts =
          [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
          ] as CFDictionary
        guard let src = CGImageSourceCreateWithURL(file as CFURL, nil),
          let pic = CGImageSourceCreateThumbnailAtIndex(src, 0, opts),
          let data = NSBitmapImageRep(cgImage: pic).representation(using: .png, properties: [:])
        else {
          editView.evaluateJavaScript("hint.textContent='这张图没打开，换一张试试吧'")
          return
        }
        editView.evaluateJavaScript(
          "set(\(i),'data:image/png;base64,\(data.base64EncodedString())',true)")
      }
    } else if let pair = m.body as? [String], pair.count == 2,
      pair.allSatisfy({ $0.isEmpty || $0.hasPrefix("data:image/png;base64,") })
    {
      do {
        let data = try JSONEncoder().encode(pair)
        try FileManager.default.createDirectory(
          at: pairFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: pairFile, options: .atomic)
        js("wear(\(String(decoding:data,as:UTF8.self)))")
        editor.orderOut(nil)
      } catch { editView.evaluateJavaScript("hint.textContent='头像没能保存，请再试一次'") }
    }
  }
}
editView.configuration.userContentController.add(EditBridge(), name: "edit")

class Bridge: NSObject, WKScriptMessageHandler {
  func userContentController(
    _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
  ) {
    if message.body as? String == "ready" {
      js("desktopOnly=\(desk);wear(\(savedPair()))")
      return
    }
    if let rows = message.body as? [[Double]] {
      boxes = rows.map { p in
        let r = 46 * p[2]
        let extra: Double = p[3] == 1 ? 0 : 52
        return CGRect(
          x: 40 + p[0] / 1.5 - r, y: 200 - p[1] / 1.5 - r - extra, width: r * 2,
          height: r * 2 + extra
        ).applying(CGAffineTransform(scaleX: zoom, y: zoom))
      }
    } else if let a = message.body as? [Double], a.count == 2 {
      offset = CGPoint(x: a[0] * zoom / 1.5, y: -a[1] * zoom / 1.5)
      target = nil
    } else if message.body as? String == "home" {
      restore()
    } else if offset == nil {
      if let (id, r) = windows().prefix(3).randomElement() {
        target = id
        attach(r)
        js("perch()")
      } else {
        js("untilPeek=Date.now()+16000;play(Math.floor(Math.random()*5))")
      }
    }
  }
}
page.configuration.userContentController.add(Bridge(), name: "corner")
func place(_ m: CGPoint, _ o: CGPoint, _ done: Bool) {
  let old = win.frame.origin
  let screen =
    NSScreen.screens.first(where: { $0.frame.contains(m) }) ?? win.screen ?? NSScreen.main!
  let b = screen.frame
  let x = bound(m.x + o.x, b.minX + (done ? 49 * zoom : 0), b.maxX - (done ? 49 * zoom : 0))
  let y = bound(m.y + o.y, b.minY + (done ? 94 * zoom : 0), b.maxY - (done ? 42 * zoom : 0))
  let pos = CGPoint(
    x: bound(x - 200 * zoom, b.minX - 84 * zoom, b.maxX - 316 * zoom),
    y: bound(y - 122 * zoom, b.minY - 35 * zoom, b.maxY - 165 * zoom))
  if old != pos { win.setFrameOrigin(pos) }
  home = win.frame.origin
  js(
    "carry(\((x-home.x-40*zoom)*1.5/zoom),\((home.y+200*zoom-y)*1.5/zoom),\((home.x-old.x)*1.5/zoom),\((old.y-home.y)*1.5/zoom))"
      + (done ? ";release()" : ""))
}
let tick = Timer(timeInterval: 1.0 / 60, repeats: true) { _ in
  let m = NSEvent.mouseLocation
  let old = win.frame.origin
  if let o = offset {
    let done = NSEvent.pressedMouseButtons & 1 == 0
    place(m, o, done)
    if done { offset = nil }
  } else {
    let ignore = !boxes.contains { $0.contains(CGPoint(x: m.x - old.x, y: m.y - old.y)) }
    if win.ignoresMouseEvents != ignore { win.ignoresMouseEvents = ignore }
    if let id = target, ProcessInfo.processInfo.systemUptime > nextPoll {
      nextPoll = ProcessInfo.processInfo.systemUptime + 0.14
      if let (_, r) = windows().first(where: { $0.0 == id }) {
        attach(r)
      } else {
        restore()
        js("rest()")
      }
    }
  }
}
RunLoop.main.add(tick, forMode: .common)

page.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
class Control: NSObject {
  @objc func act(_ item: NSMenuItem) {
    switch item.tag {
    case 11...13: applyPrefs(item.tag, desk)
    case 14, 15: applyPrefs(sizeTag, item.tag == 15)
    case 9: showEditor()
    case 10: js("rest(true)")
    case 8: app.terminate(nil)
    case 6:
      if windows().isEmpty {
        let info = NSMenu()
        let hint = NSMenuItem(title: "把窗口往下挪一点，给脑袋留点空隙吧", action: nil, keyEquivalent: "")
        info.addItem(hint)
        info.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
        return
      }
      js("if(!perched){paused=false;send(\"find\")}")
    case 7: page.evaluateJavaScript("document.querySelector('#stop').click()")
    default: page.evaluateJavaScript("play(\(item.tag))")
    }
  }
}
let ctl = Control()
let menu = NSMenu()
for (i, name) in ["送玫瑰", "头顶平衡伞", "气呼呼追跑", "错拍小舞步", "蹭一蹭", "打瞌睡", "拖动空白处换位置", "暂停 / 继续", "退出"]
  .enumerated()
{
  let item = menu.addItem(withTitle: name, action: #selector(Control.act(_:)), keyEquivalent: "")
  item.tag = i
  item.target = ctl
}
var sizeTag = 13
let sizes = NSMenu()
let levels = NSMenu()
func applyPrefs(_ tag: Int, _ desktop: Bool) {
  restore()
  let z: CGFloat = tag == 11 ? 0.6 : tag == 12 ? 0.8 : 1
  let b = (win.screen ?? NSScreen.main!).frame
  let origin = CGPoint(
    x: bound(home.x + 200 * (zoom - z), b.minX - 84 * z, b.maxX - 316 * z),
    y: bound(home.y + 38 * (zoom - z), b.minY - 35 * z, b.maxY - 165 * z))
  sizeTag = tag
  zoom = z
  desk = desktop
  win.setFrame(NSRect(origin: origin, size: NSSize(width: 400 * z, height: 280 * z)), display: true)
  home = win.frame.origin
  win.level = desk ? NSWindow.Level(rawValue: -1) : .floating
  for i in sizes.items + levels.items {
    i.state = (i.tag == tag || i.tag == (desk ? 15 : 14)) ? .on : .off
  }
  menu.item(withTag: 6)?.isHidden = desk
  if !testing {
    UserDefaults.standard.set(tag, forKey: "sizeTag")
    UserDefaults.standard.set(desk, forKey: "desktopOnly")
  }
  if page.url != nil && !page.isLoading {
    js("desktopOnly=\(desk);if(perched)rest();reported=false")
  }
}

let monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { e in
  guard e.window === win else { return e }
  if e.type == .leftMouseDown && e.clickCount == 2 {
    showEditor()
    return nil
  }
  if e.type == .rightMouseDown {
    NSMenu.popUpContextMenu(menu, with: e, for: page)
    return nil
  }

  return e
}
menu.items[6].title = "去窗口探头"
let change = NSMenuItem(title: "换头像…", action: #selector(Control.act(_:)), keyEquivalent: "")
change.tag = 9
change.target = ctl
menu.insertItem(change, at: 0)
let idle = NSMenuItem(title: "趴着歇会儿", action: #selector(Control.act(_:)), keyEquivalent: "")
idle.tag = 10
idle.target = ctl
menu.insertItem(idle, at: 1)
menu.insertItem(.separator(), at: 2)
for (title, sub, names, base) in [
  ("大小", sizes, ["小", "中", "大"], 11), ("显示", levels, ["始终置顶", "仅在桌面显示"], 14),
] {
  let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
  parent.submenu = sub
  menu.insertItem(parent, at: 2)
  for (idx, name) in names.enumerated() {
    let i = sub.addItem(withTitle: name, action: #selector(Control.act(_:)), keyEquivalent: "")
    i.tag = base + idx
    i.target = ctl
  }
}
let pref = UserDefaults.standard.integer(forKey: "sizeTag")
applyPrefs(
  !testing && (11...13).contains(pref) ? pref : 13,
  !testing && UserDefaults.standard.bool(forKey: "desktopOnly"))
win.orderFrontRegardless()
if CommandLine.arguments.contains("--edit")
  || (!testing && !FileManager.default.fileExists(atPath: pairFile.path))
{
  showEditor()
}
if CommandLine.arguments.contains("--check") {
  let sample = NSWindow(
    contentRect: CGRect(x: f.midX - 180, y: f.midY - 120, width: 360, height: 220),
    styleMask: [.titled], backing: .buffered, defer: false)
  showEditor()
  sample.title = "探头测试"
  sample.orderFrontRegardless()
  DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
    editView.evaluateJavaScript("cards.map(a=>!!a.value)") { v, e in
      print("editor", v as Any, e as Any)
    }
    editView.evaluateJavaScript(
      "Promise.all([set(0,defaults[1],true),set(1,defaults[0],true)]).then(()=>ok.click());true")
    page.evaluateJavaScript(
      "[document.title,document.readyState,typeof draw,document.body?.innerText.slice(0,120)]"
    ) { v, e in print(v as Any) }
    page.evaluateJavaScript(
      "JSON.stringify([pics.map(p=>p.naturalWidth),t,hits.length,Array.from({length:9},(_,i)=>{select(i);t=3;draw();return hits.length})])"
    ) { v, err in
      print(v ?? "none", err as Any, boxes.count, windows().count)
      page.evaluateJavaScript(
        """
        (()=>{let sizes=[new Set(),new Set()],bad=0;const drawImage=c.drawImage;
        c.drawImage=function(img,x,y,w,h){let i=pics.indexOf(img);if(i>=0){let m=c.getTransform();sizes[i].add(Math.round(Math.hypot(m.c,m.d)*h*stage.clientHeight/stage.height*100))}return drawImage.call(this,img,x,y,w,h)};
        for(let j=0;j<9;j++){select(j);for(let n=0;n<72;n++){t=n/10;draw();bad+=hits.filter(h=>h.scale!==1).length}}
        c.drawImage=drawImage;let prone=0,repeat=0;for(let n=0;n<500;n++){let prior=lastPose;rest();draw();if(lastPose.includes("2"))prone++;if(lastPose===prior||lastPose.includes("2")&&prior.includes("2"))repeat++;if(hits.length!==2)bad++}return JSON.stringify([sizes.map(a=>Array.from(a)),bad,prone,repeat])})()
        """
      ) { v, e in print("sizes", v as Any, e as Any) }
      js(
        "play(0);draw();let h0=hits[0];stage.onpointerdown({button:0,pointerId:3,clientX:40+h0.x/1.5,clientY:80+h0.y/1.5,preventDefault(){}})"
      )
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
        print("test saved", savedPair().count, editor.isVisible)
        js("console.log(pics[0].width)")
        for tag in [11, 12, 13] {
          applyPrefs(tag, true)
          precondition(win.level.rawValue == -1 && abs(page.frame.width - 400 * zoom) < 1)
          applyPrefs(tag, false)
          precondition(win.level == .floating)
        }
        print("modes OK", savedPair().count)
        print("drop", home, offset as Any)
        let b = NSScreen.main!.frame
        for x in [b.minX + 1, b.maxX - 1] {
          for y in [b.minY + 1, b.maxY - 1] {
            let m = CGPoint(x: x, y: y)
            place(m, .zero, false)
            print("corner", m, win.frame.contains(m), win.frame.origin)
          }
        }
        place(CGPoint(x: b.midX, y: b.midY), .zero, true)
        js("play(1);send('find')")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
          page.evaluateJavaScript("[scene,perched,hits.length,pics[0].width,pics[1].width]") {
            r, e in
            print("window", sample.windowNumber, target as Any, r as Any, e as Any)
            page.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
              page.evaluateJavaScript("JSON.stringify([scene,pics.map(p=>p.width),hits.length])") {
                v, e in
                print("after reload", v as Any, e as Any)
                js("wear(['',''])")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                  page.evaluateJavaScript("pics.every((im,i)=>im===originals[i])") { v, e in
                    print("defaults", v as Any, e as Any)
                    app.terminate(nil)
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
app.run()
