#!/bin/bash
# Sum the token usage of one Claude Code session. Usage: tokens.sh <session-id>
jq -s '[.[] | select(.message.usage.output_tokens != null) | .message] | unique_by(.id) | {
  model: (map(.model) | unique | map(select(. != "<synthetic>")) | join(",")),
  input: (map(.usage.input_tokens) | add),
  output: (map(.usage.output_tokens) | add),
  cache_read: (map(.usage.cache_read_input_tokens) | add),
  cache_write: (map(.usage.cache_creation_input_tokens) | add)
}' "$HOME"/.claude/projects/*/"$1".jsonl
