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

claude/skills/ios-app-starter/scripts/starter create app Sample "$work/Sample" --style simple --bundle-id com.example.Sample
(cd "$root" && swift -swift-version 6 Scripts/tests/CheckGuide.swift "$work/Sample")
codex/skills/ios-app-starter/scripts/starter export "$work/Sample" "$work/Development"
grep -Fxq '@AGENTS.md' Development/CLAUDE.md
mkdir -p Sample/Modules/.agents/skills Sample/Modules/.codex
touch Sample/Modules/.agents/skills/SKILL.md Sample/Modules/.codex/config.toml
fixture=Modules/Sources/SampleHome/MarkerText.swift
cat > "Sample/$fixture" <<'SWIFT'
private let markerText = """
// Feature links
/// @mocked
"""
SWIFT
codex/skills/ios-app-starter/scripts/starter export "$work/Sample" "$work/Submission" --submission
[[ ! -e Submission/CLAUDE.md && ! -e Submission/Modules/.agents && ! -e Submission/Modules/.codex ]]
cmp "Sample/$fixture" "Submission/$fixture"
[[ -f Sample/Modules/.codex/config.toml ]]
grep -Fq '// Feature targets' Development/Modules/Package.swift
if grep -Fq '// Feature targets' Submission/Modules/Package.swift; then exit 1; fi
codex/skills/ios-app-starter/scripts/starter export "$work/Sample" "$work/Legacy" --minimal
diff -r Submission Legacy
