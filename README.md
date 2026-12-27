# llms-txt

Use this package when you publish or read an /llms.txt file, the Markdown overview of a site for language models proposed at llmstxt.org (v2).

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/llms-txt", branch: "main")`
- `.product(name: "Llms Txt", package: "llms-txt")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Llms Txt` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Llms_Txt

- `Llmstxt` (enum)
- `Llmstxt.File` (struct)
- `Llmstxt.File.Error` (enum)
- `Llmstxt.Link` (struct)
- `Llmstxt.Link.Error` (enum)
- `Llmstxt.Section` (struct)
