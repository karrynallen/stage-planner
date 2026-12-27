#!/bin/zsh
# Runs tests.html in Safari's engine and prints each result. A small window opens while it works (about a minute and a half).
# If one test is stuck for 45 seconds, it says which and stops.
cd "$(dirname "$0")"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
swiftc -o "$T/run" run-tests-safari.swift 2>/dev/null || { echo "Needs Apple's command line tools (swiftc)"; exit 1; }
cat > "$T/s.js" <<'JS'
let last = '', since = Date.now();
while (!/RESULT/.test(document.getElementById('out').textContent)) {
  await new Promise(r => setTimeout(r, 250));
  if (window.running !== last) { last = window.running; since = Date.now(); }
  else if (Date.now() - since > 45000) { window.__r = 'STUCK IN: ' + last; return; }
}
window.__r = document.getElementById('out').textContent;
JS
# Safari's engine all but stops while the screen is asleep, so wake it and keep it awake while the tests run
caffeinate -u -t 2
caffeinate -d -i "$T/run" "$PWD/tests.html" "$T/s.js" | tail -1 | jq -r .
