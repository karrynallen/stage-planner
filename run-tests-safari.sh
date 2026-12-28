#!/bin/zsh
# Runs tests.html in Safari's engine and prints each result. Give the start of test names (such as "film:") to run only those.
# A small window opens while it works (about a minute and a half). It is silent: the page is muted, and the run stops if it cannot be.
# Safari's engine sometimes freezes after many music tests in a row (a weakness in Apple's media code, not the app).
# If a test is stuck for a minute, it starts a fresh window from that test; if the same test freezes twice, it is counted
# as failed ("FROZE") and the run goes on after it. Every result so far is kept.
# A run that does not reach the end says UNFINISHED and counts the missing tests as failed. It ends with an error if anything failed.
cd "$(dirname "$0")"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
swiftc -o "$T/run" run-tests-safari.swift 2>/dev/null || { echo "Needs Apple's command line tools (swiftc)"; exit 1; }
cat > "$T/s.js" <<'JS'
while (!/RESULT/.test(document.getElementById('out').textContent)) await new Promise(r => setTimeout(r, 250));
window.__r = document.getElementById('out').textContent;
JS
only=(); [[ -n "$1" ]] && only=(only "$1")
start=(); lastStuck=""; finished=0; : > "$T/lines"
for part in 1 2 3 4 5 6; do
  # Safari's engine all but stops while the screen is asleep, so wake it and keep it awake while the tests run
  caffeinate -u -t 2
  caffeinate -d -i "$T/run" "$PWD/tests.html" "$T/s.js" $only $start > "$T/out"; cat "$T/out" >> "$T/all"
  grep '^LINE: ' "$T/out" | sed 's/^LINE: //' | tee -a "$T/lines"
  end=$(tail -1 "$T/out" | jq -r . 2>/dev/null)
  if [[ "$end" == "PAGE DID NOT LOAD" ]]; then echo "The test page did not load (trying once more)"; continue; fi
  if [[ "$end" == *RESULT* ]]; then finished=1; break; fi
  [[ "$end" == STUCK\ IN:* ]] || { echo "The run stopped with: $end"; break; }
  name=${end#STUCK IN: }
  if [[ "$name" == "$lastStuck" ]]; then echo "FROZE $name: Safari's engine froze here twice"; echo "FROZE $name" >> "$T/lines"; start=(after "$name")
  else echo "(Safari's engine froze in \"$name\"; starting again from there)"; start=(from "$name"); fi
  lastStuck=$name
done
# an unfinished run must not look clean: every test expected has to have a result
want=$(grep -h '^LOG: TOTAL ' "$T/all" 2>/dev/null | head -1 | sed 's/^LOG: TOTAL //')
sort -u "$T/lines" -o "$T/lines"   # a test run twice counts once
pass=$(grep -c '^PASS ' "$T/lines"); fail=$(grep -vc '^PASS ' "$T/lines"); got=$((pass + fail))
if [[ -z "$want" ]] || (( got < want )) || (( ! finished )); then
  missing=$(( ${want:-0} - got )); (( missing < 1 )) && missing=1
  echo "UNFINISHED: only $got of ${want:-?} tests ran"; fail=$((fail + missing))
fi
echo "RESULT $pass passed, $fail failed"
(( fail == 0 ))
