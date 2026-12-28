// Opens a page in Safari's engine (WebKit), in a window it treats as visible, runs a script in it and prints the result.
import Cocoa
import WebKit
let args = CommandLine.arguments
// more arguments, in pairs, go to the page as ?name=value (such as only film:, or from a test's name)
var query = ""
var k = 3
while k + 1 < args.count { query += (query.isEmpty ? "?" : "&") + args[k] + "=" + args[k + 1].addingPercentEncoding(withAllowedCharacters: .alphanumerics)!; k += 2 }
let url = query.isEmpty ? URL(fileURLWithPath: args[1]) : URL(string: URL(fileURLWithPath: args[1]).absoluteString + query)!
let setup = try! String(contentsOfFile: args[2])
// The tests page says which test it is on ("TEST name"). If the page stops moving on, this says where and stops,
// so a stuck run never waits forever, even when the page itself is too frozen to notice.
var lastTest = "", lastChange = Date()
func finish(_ s: String, _ code: Int32) {
  let d = try! JSONSerialization.data(withJSONObject: [s], options: [])
  print(String(data: d, encoding: .utf8)!.dropFirst().dropLast()); exit(code)
}
class D: NSObject, WKScriptMessageHandler {
  func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
    let s = "\(m.body)"
    if s.hasPrefix("TEST ") { lastTest = String(s.dropFirst(5)); lastChange = Date(); return }
    if s.hasPrefix("LINE ") { print("LINE:", s.dropFirst(5)); fflush(stdout); return }   // each result as it finishes
    print("LOG:", s); fflush(stdout)
  }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let cfg = WKWebViewConfiguration()
cfg.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
cfg.preferences.setValue(false, forKey: "hiddenPageDOMTimerThrottlingEnabled")
cfg.preferences.setValue(false, forKey: "pageVisibilityBasedProcessSuppressionEnabled")
let d = D()
cfg.userContentController.add(d, name: "log")
cfg.userContentController.addUserScript(WKUserScript(source: "window.addEventListener('error', e => webkit.messageHandlers.log.postMessage('ERROR ' + e.message + ' @' + e.lineno)); window.addEventListener('unhandledrejection', e => webkit.messageHandlers.log.postMessage('REJECT ' + e.reason));", injectionTime: .atDocumentStart, forMainFrameOnly: false))
let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1400, height: 900), styleMask: [.titled], backing: .buffered, defer: false)
let wv = WKWebView(frame: win.contentView!.bounds, configuration: cfg)
wv.setValue(false, forKey: "windowOcclusionDetectionEnabled")
// silent: the page plays music in many tests, and nobody near the computer should hear it (the Mac's own volume is left alone)
let muteSel = NSSelectorFromString("_setPageMuted:")
if wv.responds(to: muteSel) {
  typealias SetMuted = @convention(c) (AnyObject, Selector, UInt) -> Void
  unsafeBitCast(wv.method(for: muteSel), to: SetMuted.self)(wv, muteSel, 1)   // 1: audio muted
} else { print("LOG: could not mute the page; stopping so the tests make no sound"); exit(3) }
win.contentView!.addSubview(wv)
win.orderFront(nil)
wv.loadFileURL(url, allowingReadAccessTo: URL(fileURLWithPath: "/"))
var started = false
var n = 0
let act = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "test")
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
  n += 1
  if !started && n > 30 { finish("PAGE DID NOT LOAD", 2) }
  if started && !lastTest.isEmpty && Date().timeIntervalSince(lastChange) > 60 { finish("STUCK IN: " + lastTest, 2) }
  if !started && (wv.isLoading || wv.url == nil) { return }   // wait for the page, or the script would be lost with it
  if !started && n >= 3 { started = true; lastChange = Date(); wv.evaluateJavaScript("(async () => { try { " + setup + " } catch (e) { window.__r = 'THREW ' + e; } })(); 1") { _, e in if let e = e { print("SETUPERR", e) } }; return }
  wv.evaluateJavaScript("window.__r ? JSON.stringify(window.__r) : ''") { r, _ in
    let s = "\(r ?? "")"
    if !s.isEmpty || n > 3600 { print(s); exit(0) }
  }
}
app.run()
