#!/bin/zsh
# Runs tests.html in Chrome without opening a window and prints each result.
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
cd "$(dirname "$0")"
deno run --quiet --allow-net=127.0.0.1 --allow-run --allow-read --allow-write --allow-env run-tests.ts "$@"
