// Opens a page in Safari's engine (WebKit), in a window it treats as visible, runs a script in it and prints the result.
import Cocoa
import WebKit
let args = CommandLine.arguments
let url = URL(fileURLWithPath: args[1])
let setup = try! String(contentsOfFile: args[2])
class D: NSObject, WKScriptMessageHandler {
  func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) { print("LOG:", m.body); fflush(stdout) }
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
win.contentView!.addSubview(wv)
win.orderFront(nil)
wv.loadFileURL(url, allowingReadAccessTo: URL(fileURLWithPath: "/"))
var started = false
var n = 0
let act = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "test")
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
  n += 1
  if !started && (wv.isLoading || wv.url == nil) { return }   // wait for the page, or the script would be lost with it
  if !started && n >= 3 { started = true; wv.evaluateJavaScript("(async () => { try { " + setup + " } catch (e) { window.__r = 'THREW ' + e; } })(); 1") { _, e in if let e = e { print("SETUPERR", e) } }; return }
  wv.evaluateJavaScript("window.__r ? JSON.stringify(window.__r) : ''") { r, _ in
    let s = "\(r ?? "")"
    if !s.isEmpty || n > 3600 { print(s); exit(0) }
  }
}
app.run()
