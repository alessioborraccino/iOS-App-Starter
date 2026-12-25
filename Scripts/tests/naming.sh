#!/bin/bash
set -euo pipefail

fixtures=$(mktemp -d)
trap 'rm -rf "$fixtures"' EXIT
cat > "$fixtures/Valid.swift" <<'SWIFT'
struct Status {
    enum CodingKeys: String, CodingKey { case name }
    var isWide = true
    let hasItems = count > 0
    var loadFailed = false
    var selectedIDs: Set<String>
    let summariesByID: [Int: Summary]
    let query: [String: String]
    let artwork = optionalImage.map { Image(uiImage: $0) }
    let fileURL: URL
    func contains(_ id: String) -> Bool { selectedIDs.contains(id) }
}
struct StatusTests {}
SWIFT
swift run --quiet StarterCLI lint names "$fixtures"
cat > "$fixtures/Invalid.swift" <<'SWIFT'
struct Records {
    var wide = true
    var visible: Bool?
    let selected = ids.contains(id)
    let compact = width < 100
    let bookmark: [Bookmark]
    let entryByID: Dictionary<Int, Entry>
    let collapsed = Set<String>()
    let adaptedUrlRequest: URLRequest
    func load(cached: Bool) {}
}
SWIFT
if output=$(swift run --quiet StarterCLI lint names "$fixtures" 2>&1); then
    echo "Expected naming diagnostics" >&2
    exit 1
fi
for name in Records wide visible selected compact bookmark entryByID collapsed adaptedUrlRequest cached; do
    grep -Fq "'$name'" <<< "$output" || { echo "Missing diagnostic for $name" >&2; exit 1; }
done
