#!/bin/zsh
# Stops a commit that would publish something private. This repo is public, so nothing secret or personal belongs in it.
# Checks the staged files: secret files by name, keys and passwords, email addresses, phone numbers, home folder paths,
# and files too big for GitHub. Run by .githooks/pre-commit (git config core.hooksPath .githooks), or by hand.
cd "$(git rev-parse --show-toplevel)" || exit 1
problems=()
# the libraries and models kept as text are long runs of letters and numbers that can look like keys by chance
vendored='^(reid/|vision/|dancers/models\.js$|three\.min\.js$|lame\.min\.js$)'
for f in ${(f)"$(git diff --cached --name-only --diff-filter=ACMR)"}; do
  case "${f:l}" in
    *.env|*.env.*|.env*|*.pem|*.key|*.p12|*.pfx|*id_rsa*|*id_ed25519*|*credentials*|*secret*|*.keychain*|*settings.local.json|*.stageplan)
      problems+=("$f: a file like this can hold passwords, keys or a private dance; keep it out of the repo"); continue ;;
  esac
  size=$(git cat-file -s ":$f" 2>/dev/null || echo 0)
  (( size > 50000000 )) && problems+=("$f: over 50 MB, too big for GitHub")
  [[ "$f" =~ $vendored ]] && continue
  added=$(git diff --cached -U0 -- "$f" | grep '^+' | grep -v '^+++')
  [[ -z "$added" ]] && continue
  hit() { print -r -- "$added" | grep -nE -i -- "$1" | grep -v -E -i -- "${2:-^$}" | head -3 | cut -c1-120; }
  for pat in \
    'BEGIN [A-Z ]*PRIVATE KEY' 'gh[pousr]_[A-Za-z0-9]{30,}' 'github_pat_[A-Za-z0-9_]{30,}' 'sk-(ant-|proj-)?[A-Za-z0-9_-]{20,}' \
    'AKIA[0-9A-Z]{16}' 'AIza[0-9A-Za-z_-]{35}' 'xox[abposr]-[A-Za-z0-9-]{10,}' \
    '(password|passwd|api[_-]?key|secret|token)["'"'"' ]*[:=] *["'"'"'][^"'"'"' ]{6,}'; do
    out=$(hit "$pat"); [[ -n "$out" ]] && problems+=("$f: looks like a key or password: $out")
  done
  out=$(hit '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 'noreply|example\.(com|org)|@media|@page|@license|@keyframes|@import|@font-face|@supports|@container|@layer'); [[ -n "$out" ]] && problems+=("$f: an email address: $out")
  out=$(hit '(\+?1[ .-]?)?\(?[2-9][0-9]{2}\)?[ .-][0-9]{3}[ .-][0-9]{4}\b'); [[ -n "$out" ]] && problems+=("$f: a phone number: $out")
  out=$(hit '/Users/[A-Za-z]|/home/[a-z]|C:\\Users' 'github\.com/users/'); [[ -n "$out" ]] && problems+=("$f: a path to someone's home folder: $out")
done
if (( ${#problems} )); then
  print -u2 "Not committed: this repo is public, and these look private:"; printf '  %s\n' "${problems[@]}" >&2
  print -u2 "Take them out, or if one is really fine to share, commit with --no-verify after checking it."
  exit 1
fi
exit 0
