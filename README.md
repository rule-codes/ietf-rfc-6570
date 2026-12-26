# ietf-rfc-6570

Use this package when you build URIs from URI templates such as /users/{id}{?page,sort}, as found in API descriptions and link relations.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-6570", branch: "main")`
- `.product(name: "IETF RFC 6570", package: "ietf-rfc-6570")`
- `.product(name: "IETF RFC 6570 Standard Library Integration", package: "ietf-rfc-6570")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 6570` (library)
- `IETF RFC 6570 Standard Library Integration` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_6570

- `IETF.RFC.6570` (enum)
- `IETF.RFC.6570.Error` (enum)
- `IETF.RFC.6570.Modifier` (enum)
- `IETF.RFC.6570.Operator` (enum)
- `IETF.RFC.6570.Template` (struct)
- `IETF.RFC.6570.Template.Matcher` (struct)
- `IETF.RFC.6570.Template.Matcher.Error` (enum)
- `IETF.RFC.6570.Variable` (enum)

## Left out

- The grammar rules that section 1.5 takes from other documents: other packages', [ietf-rfc-5234](https://github.com/rule-codes/ietf-rfc-5234), [ietf-rfc-3986](https://github.com/rule-codes/ietf-rfc-3986) and [ietf-rfc-3987](https://github.com/rule-codes/ietf-rfc-3987).
- The overview, the design notes, the advice on Unicode normalization and security, and the hints of appendix A (sections 1.1, 1.3, 1.4, 1.6 and 4): they ask nothing that code can carry out.
- Not done yet: some templates that the grammar does not allow are accepted, and an error does not always say where the template is wrong (sections 2.1, 2.3, 2.4.1 and 3), [rule-codes/Issues#345](https://github.com/rule-codes/Issues/issues/345).
