#!/bin/bash
set -euo pipefail
generator=Skills/ios-app-starter/scripts/starter
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/Example App"
package="$app/Modules"
manifest="$package/Package.swift"
repository=Skills/ios-starter-repository/scripts/add-repository
service=Skills/ios-starter-service/scripts/add-service

expect_failure() {
    if "$@"; then
        echo "Expected failure from $*" >&2
        exit 1
    fi
}

create_workspace() {
    "$generator" create Sample "$app" --bundle-id com.example.Sample --style simple
    "$generator" create Sample "$work/Replica" --bundle-id com.example.Sample --style simple
    diff -r "$app" "$work/Replica"
    cmp Skills/ios-app-starter/assets/PrivacyInfo.xcprivacy "$app/Sample/PrivacyInfo.xcprivacy"
    swift -swift-version 6 Scripts/tests/CheckGuide.swift "$app"
    expect_failure Skills/ios-starter-testing/scripts/test-target "$app" MissingTests
    expect_failure "$generator" create Sample "$app"
}

check_features() {
    "$generator" add-feature "$app" About --style medium
    "$generator" add-feature "$app" Detail --style full
    grep -Fq '.library(name: .navigation)' "$manifest"
    "$generator" add-feature "$app" ItemDetails --style detail
    navigation="$package/Sources/SampleNavigation/RootView.swift"
    grep -Fq '@State private var itemDetailsSelection: ItemDetailsScreen.Context?' "$navigation"
    grep -Fq '.navigationDestination(item: $itemDetailsSelection)' "$navigation"
    grep -Fq 'itemDetailsSelection = itemDetailsConfigurator.makeContext(for: 1)' "$navigation"
    grep -Fq 'homeConfigurator.makeScreen()' "$navigation"
    grep -Fq 'Text("Reset", bundle: .module)' "$package/Sources/SampleAbout/Scenes/About/AboutScreen.swift"
    grep -Fq '"Reset"' "$package/Sources/SampleAbout/Localizable.xcstrings"
    for feature in About Detail ItemDetails; do
        grep -Fq "${feature}Screen.navigationLabel" "$navigation"
        grep -Fq "navigationLabel: Text { Text(\"$feature\", bundle: .module)" "$package/Sources/Sample$feature/Scenes/$feature/${feature}Screen.swift"
    done
    for feature in Home About Detail ItemDetails; do
        grep -Fq "static let sample$feature = Self(rawValue: \"Sample$feature\")" "$manifest"
        grep -Fq ".module(.sample$feature)" "$manifest"
        grep -Fq ".testTarget(for: .sample$feature)" "$manifest"
    done
    expect_failure "$generator" add-feature "$app" About
}

check_repositories() {
    args=("$app" Item --module SampleAbout --url https://api.example.com/items --list --field id:Int --field name:String)
    "$repository" "${args[@]}" --dry-run
    [[ ! -e "$package/Sources/SampleAbout/ItemRepository.swift" ]]
    "$repository" "${args[@]}"
    expect_failure "$repository" "${args[@]}"
    "$repository" "$app" Profile --module SampleAbout --url https://api.example.com/profile --field isActive:Bool --field 'score:Double?'
    grep -Fq 'dependencies: [.core, .ui, .networking]' "$manifest"
    grep -Fq '.testTarget(for: .sampleAbout, dependencies: [.core, .networking])' "$manifest"
}

check_services() {
    expect_failure "$service" "$app" Missing --module SampleAbout
    "$service" "$app" Item --module SampleAbout --dry-run
    [[ ! -e "$package/Sources/SampleAbout/ItemService.swift" ]]
    "$service" "$app" Item --module SampleAbout
    expect_failure "$service" "$app" Item --module SampleAbout
    "$service" "$app" Profile --module SampleAbout
    grep -q 'class ItemServiceMock' "$package/Sources/SampleAbout/Mocks.generated.swift"
    grep -q 'class ProfileServiceMock' "$package/Sources/SampleAbout/Mocks.generated.swift"
}

check_mock_freshness() {
    expect_failure "$repository" "$app" Invalid --module SampleAbout --url https://api.example.com/bad --field 'class:String'
    [[ ! -e "$package/Sources/SampleAbout/InvalidRepository.swift" ]]
    mock="$package/Sources/SampleAbout/Mocks.generated.swift"
    echo '// stale' >> "$mock"
    expect_failure swift run GenerateMocks --package "$package" --check
    swift run GenerateMocks --package "$package"
    Scripts/dev lint --package "$package"
}

check_launch_assets() {
    diff -r Skills/ios-app-starter/assets/AppIcon.icon "$app/Sample/AppIcon.icon"
    launch="$app/Configuration/Launch.plist"
    assets="$app/Sample/Assets.xcassets"
    mark=$(plutil -extract UILaunchScreen.UIImageName raw "$launch")
    background=$(plutil -extract UILaunchScreen.UIColorName raw "$launch")
    [[ -s "$assets/$mark.imageset/$mark.svg" ]]
    [[ $(plutil -extract colors.1.appearances.0.value raw "$assets/$background.colorset/Contents.json") == dark ]]
}

verify_workspace() {
    host_sdk=$(xcrun --sdk macosx --show-sdk-path)
    SDKROOT="$host_sdk" Skills/ios-starter-testing/scripts/test-target "$app" SampleHomeTests 2>&1 | tee "$work/focused.log"
    SDKROOT="$host_sdk" "$app/Scripts/verify" 2>&1 | tee "$work/verify.log"
    if grep -F '[-Wincompatible-sysroot]' "$work/focused.log" "$work/verify.log"; then
        echo "The host SDK leaked into a simulator build." >&2
        exit 1
    fi
}

verify_exports() {
    submission="$work/Reviewer Copy"
    "$generator" export "$app" "$submission"
    expect_failure "$generator" export "$app" "$submission"
    [[ -f "$submission/Packages/Starter/Sources/Core/PrivacyInfo.xcprivacy" ]]
    [[ -f "$submission/AGENTS.md" && -d "$submission/Packages/Starter/Tools" ]]
    for skill in Skills/ios-*; do
        [[ -f "$submission/.agents/skills/${skill##*/}/SKILL.md" ]]
        [[ -f "$submission/Packages/Starter/$skill/SKILL.md" ]]
    done
    [[ ! -e "$submission/Modules/Sources/SampleHome/Scenes/Home/HomeInteractor.swift" ]]
    [[ -f "$submission/Modules/Sources/SampleAbout/Scenes/About/AboutViewModel.swift" ]]
    [[ -f "$submission/Modules/Sources/SampleDetail/Scenes/Detail/DetailInteractor.swift" ]]
    mv "$submission" "$work/Moved"
    local_generator="$work/Moved/Packages/Starter/Skills/ios-app-starter/scripts/starter"
    "$local_generator" add-feature "$work/Moved" Favorites --style medium
    grep -q 'favoritesConfigurator.makeScreen()' "$work/Moved/Modules/Sources/SampleNavigation/RootView.swift"
    "$work/Moved/Scripts/verify"
    minimal="$work/Minimal"
    "$local_generator" export "$work/Moved" "$minimal" --minimal
    [[ ! -e "$minimal/AGENTS.md" && ! -e "$minimal/CLAUDE.md" && ! -e "$minimal/.agents" ]]
    [[ ! -e "$minimal/Packages/Starter/Tools" && ! -e "$minimal/Packages/Starter/Skills" ]]
    [[ ! -e "$minimal/Packages/Starter/Sources/AppLogging" ]]
    [[ -f "$minimal/Modules/Sources/SampleFavorites/Scenes/Favorites/FavoritesScreen.swift" ]]
    "$minimal/Scripts/verify"
}

create_workspace
check_features
check_repositories
check_services
check_mock_freshness
check_launch_assets
verify_workspace
verify_exports
