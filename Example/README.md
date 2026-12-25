# Pokédex

Browse Pokémon, search by name or type, and save a personal collection. The app uses SwiftUI, SwiftData and the [PokéAPI REST API](https://pokeapi.co/docs/v2).

## Reviewer setup

Open [Pokedex.xcworkspace](Pokedex.xcworkspace) in Xcode 27.3. Select the **Pokedex** scheme and an iPhone 18 Pro simulator running iOS 27.2. Press **⌘R** to run or **⌘U** to test. Use the workspace so Xcode can see the seven Swift package test targets. SwiftPM needs internet access on first resolution. No API key or signing team is required on the simulator.

## Try it

1. Open Search from the empty collection and search for **Bulbasaur**. Filter by Grass and open the detail screen.
2. Save it, return to Search and check that the results are still there. Open Home to see the saved Pokémon.
3. Switch to German in Settings. Search for **Bisasam** and check that the same Pokémon is bookmarked. Relaunch to check that the collection and preferences persist.

## Code walkthrough

The app entry point in [PokedexApp.swift](Pokedex/PokedexApp.swift) displays [AppView](Modules/Sources/PokedexNavigation/AppView.swift). Its shared [AppInteractor](Modules/Sources/PokedexNavigation/AppInteractor.swift) configures image caching and opens the SwiftData store once before displaying the tabs. This project uses iOS App Starter. In the submission, `Packages/Starter` contains the reusable libraries. Files named `Mocks.generated.swift` are generated. The app target links one navigation product. The [Modules package](Modules/Package.swift) declares the feature dependencies.

- [Search](Modules/Sources/PokedexSearch/Scenes/PokemonSearch) shows the event flow. The screen reports events, the interactor coordinates debounce, cancellation and pagination, and the presenter updates the observable view model. Failed pagination keeps the loaded results available for retry.
- [Pokémon service](Modules/Sources/PokedexFeature/PokemonService.swift) combines repository responses with cached details. A page contains up to 20 results. Each batch runs up to six requests concurrently. A failed detail request leaves the name and ID visible.
- [Navigation](Modules/Sources/PokedexNavigation/PokedexTabView.swift) keeps independent selections for Home and Search. Both reuse the same Detail screen. Wider layouts can show both panes.
- [Settings](Modules/Sources/PokedexSettings/Scenes/PokemonSettings/PokemonSettingsScreen.swift) binds both pickers to [PokemonSettingsViewModel](Modules/Sources/PokedexSettings/Scenes/PokemonSettings/PokemonSettingsViewModel.swift), which loads and saves preferences. English, German and Italian are supported.

## Tradeoffs

Bookmarks persist locally. Artwork and uncached details need a network connection. Name search uses bundled [PokéAPI labels](https://github.com/PokeAPI/pokeapi/tree/master/data/v2/csv), so new entries can appear in live browsing before local search. Type filters fetch the selected types and combine their members locally.

Tests in [Modules/Tests](Modules/Tests) use fixtures and isolated storage. Run `Scripts/verify` from this folder to run both test schemes, build Release and validate an unsigned device archive. The two schemes use the same [test plan](Modules/Pokedex.xctestplan).

## Artwork and names

This is an unofficial educational example. Artwork loads remotely. Pokémon and related artwork belong to their respective rights holders. [Pokémon Support](https://support.pokemon.com/hc/en-us/articles/360000634094-Can-I-use-Pok%C3%A9mon-images-or-materials) asks developers to avoid associating its intellectual property with their projects. API access does not establish permission to publish the artwork or branding. Replace the names, imagery and data with authorized material before distributing a derivative app.
