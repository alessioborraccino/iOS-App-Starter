#!/bin/bash
set -euo pipefail

# Preserve the example package's relative dependency on the repository root.
work=$(mktemp -d "$PWD/.scene-tests.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
package="$work/Modules"
mkdir -p "$package/.swiftpm/xcode"
cp -R Example/Modules/{Sources,Tests,Package.swift,Package.resolved,Pokedex.xctestplan} "$package/"
cp -R Example/Modules/.swiftpm/xcode/xcshareddata "$package/.swiftpm/xcode/"
HOME_FOR_INSTALL="$work/home"
HOME="$HOME_FOR_INSTALL" Scripts/dev templates
HOME="$HOME_FOR_INSTALL" Scripts/dev templates
templates="$HOME_FOR_INSTALL/Library/Developer/Xcode/Templates/File Templates/iOS App Starter"
plutil -lint "$templates"/*/TemplateInfo.plist

swift build --product StarterCLI
tool="$(swift build --show-bin-path)/StarterCLI"
args=(PokemonFavorites --module PokedexHome --package "$package")
scene="$package/Sources/PokedexHome/Scenes/PokemonFavorites"
tests="$package/Tests/PokedexHomeTests"
"$tool" generate scene "${args[@]}" --dry-run --json > "$work/plan.json"
[[ $(plutil -extract files json -o - "$work/plan.json" | grep -o '.swift"' | wc -l) -eq 6 ]]
[[ ! -e "$scene" ]]
if "$tool" generate scene ../Invalid --module PokedexHome --package "$package"; then exit 1; fi
if "$tool" generate scene Favorites --module Missing --package "$package"; then exit 1; fi
collision="$tests/PokemonFavoritesInteractorTests.swift"
echo sentinel > "$collision"
if "$tool" generate scene "${args[@]}"; then exit 1; fi
[[ ! -e "$scene" && $(cat "$collision") == sentinel ]]
rm "$collision"
"$tool" generate scene "${args[@]}"
if "$tool" generate scene "${args[@]}"; then exit 1; fi
"$tool" generate scene PokemonSelection --module PokedexHome --package "$package" --style detail
for file in "$templates"/*/*.swift; do
    product=PokemonFavorites
    if [[ $file == */Detail\ Scene* ]]; then product=PokemonSelection; fi
    name=$(basename "$file" | sed "s/___FILEBASENAME___/$product/")
    folder="$package/Sources/PokedexHome/Scenes/$product"
    if [[ $name == *Tests.swift ]]; then folder="$tests"; fi
    sed -e "s/___VARIABLE_productName___/$product/g" -e 's/___VARIABLE_moduleName___/PokedexHome/g' "$file" | diff - "$folder/$name"
done
xcrun swift format lint --strict --configuration .swift-format "$scene"/*.swift "$package/Sources/PokedexHome/Scenes/PokemonSelection"/*.swift "$tests"/Pokemon{Favorites,Selection}*.swift
swift run --quiet StarterCLI lint tests "$tests"
cd "$package"
xcodebuild -scheme PokedexModules-Package -testPlan Pokedex \
    -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro,OS=27.3}" -only-testing:PokedexHomeTests test
