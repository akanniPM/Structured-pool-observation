#!/usr/bin/env bash
set -euo pipefail

MODE=""
OUTPUT_PATH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --output_path)
      OUTPUT_PATH="$2"
      shift 2
      ;;
    base|new)
      MODE="$1"
      shift
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$MODE" ]]; then
  echo "Usage: $0 <base|new> [--output_path <path>]" >&2
  exit 1
fi

ARGS=(run --reporter=default --passWithNoTests)
if [[ -n "$OUTPUT_PATH" ]]; then
  ARGS+=(--reporter=junit --outputFile="$OUTPUT_PATH")
fi

case "$MODE" in
  base)
    exec pnpm exec vitest "${ARGS[@]}" --testTimeout=15000 --retry=2 --exclude 'test/new/**' test
    ;;
  new)
    mkdir -p test/new
    exec pnpm exec vitest "${ARGS[@]}" \
      --no-file-parallelism \
      --retry=3 \
      --testTimeout=30000 \
      --dir test/new
    ;;
esac
