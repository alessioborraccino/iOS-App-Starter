#!/bin/bash
set -euo pipefail
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export CODEX_HOME="$work/codex" CLAUDE_CONFIG_DIR="$work/claude"
cd "$work"
dev="$root/Scripts/dev"

DEVELOPER_DIR="$work/missing" "$dev" install-skills --codex
DEVELOPER_DIR="$work/missing" "$dev" install-skills --claude
DEVELOPER_DIR="$work/missing" "$dev" install-skills --dir "other skills"
for base in codex/skills claude/skills "other skills"; do
    for skill in "$root"/Skills/*; do
        [[ "$base/${skill##*/}/SKILL.md" -ef "$skill/SKILL.md" ]]
    done
done
if "$dev" install-skills --dir; then exit 1; fi
if "$dev" install-skills --claude --unknown; then exit 1; fi

claude/skills/ios-app-starter/scripts/starter create Sample "$work/Sample" --style simple --bundle-id com.example.Sample
(cd "$root" && swift -swift-version 6 Scripts/tests/CheckGuide.swift "$work/Sample")
codex/skills/ios-app-starter/scripts/starter export "$work/Sample" "$work/Development"
grep -Fxq '@AGENTS.md' Development/CLAUDE.md
codex/skills/ios-app-starter/scripts/starter export "$work/Sample" "$work/Minimal" --minimal
[[ ! -e Minimal/CLAUDE.md ]]
