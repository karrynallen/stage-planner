// Opens tests.html in Chrome without a window, waits for the tests to finish, and prints each result.
const here = new URL(".", import.meta.url).pathname;
const only = Deno.args[0] ? "?only=" + encodeURIComponent(Deno.args[0]) : "";   // ./run-tests.sh "film:" runs just those tests
const page = "file://" + here.replaceAll(" ", "%20") + "tests.html" + only;
const port = 9333;
const profile = await Deno.makeTempDir();

const chrome = new Deno.Command("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", {
  args: [
    "--headless=new", "--disable-gpu", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--no-first-run", "--mute-audio",
    "--autoplay-policy=no-user-gesture-required", "--allow-file-access-from-files",
    `--user-data-dir=${profile}`, "--window-size=1400,1000", `--remote-debugging-port=${port}`, page,
  ],
  stdout: "null", stderr: "null",
}).spawn();

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
let code = 1;
try {
  let ws: WebSocket | null = null;
  for (let i = 0; i < 100 && !ws; i++) {
    try {
      const targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
      const t = targets.find((t: { url: string }) => t.url.includes("tests.html"));
      if (t) ws = new WebSocket(t.webSocketDebuggerUrl);
    } catch { /* Chrome is still starting */ }
    if (!ws) await sleep(200);
  }
  if (!ws) throw new Error("Chrome did not start");
  await new Promise((r) => (ws!.onopen = r));

  let id = 0;
  const pending = new Map<number, (v: string) => void>();
  ws.onmessage = (m) => {
    const msg = JSON.parse(m.data);
    if (pending.has(msg.id)) { pending.get(msg.id)!(msg.result?.result?.value ?? ""); pending.delete(msg.id); }
  };
  const evaluate = (expression: string) => new Promise<string>((r) => {
    pending.set(++id, r);
    ws!.send(JSON.stringify({ id, method: "Runtime.evaluate", params: { expression } }));
  });

  const end = Date.now() + 9 * 60 * 1000;
  let title = "";
  while (Date.now() < end) {
    title = await evaluate("document.title");
    if (title === "PASSED" || title === "FAILED") break;
    await sleep(300);
  }
  const out = await evaluate("document.getElementById('out').textContent");
  console.log(out && title ? out : "The tests did not finish in 9 minutes. Stuck on: " + await evaluate("window.running")); if (!(title === "PASSED" || title === "FAILED")) console.log("Stuck on: " + await evaluate("window.running") + "\n" + out);
  code = title === "PASSED" ? 0 : 1;
  ws.close();
} finally {
  chrome.kill();
  await chrome.status;
  await Deno.remove(profile, { recursive: true }).catch(() => {});
}
Deno.exit(code);
