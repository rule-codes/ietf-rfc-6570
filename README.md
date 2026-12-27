# ietf-rfc-6570

An independent implementation of IETF RFC 6570. Not affiliated with, endorsed by or certified by the IETF.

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
- `IETF.RFC.6570.Error` (struct)
- `IETF.RFC.6570.Error.Reason` (enum)
- `IETF.RFC.6570.Modifier` (enum)
- `IETF.RFC.6570.Operator` (enum)
- `IETF.RFC.6570.Template` (struct)
- `IETF.RFC.6570.Template.Diagnosis` (struct)
- `IETF.RFC.6570.Template.Matcher` (struct)
- `IETF.RFC.6570.Template.Matcher.Error` (enum)
- `IETF.RFC.6570.Variable` (enum)

## Left out

- Sections 1.1, 1.3 and 1.4: advice that code cannot carry out. They say what templates are for, how they were designed and where they fall short, and ask nothing of a program.
- Section 1.5 and the rules `ALPHA`, `DIGIT`, `HEXDIG`, `pct-encoded`, `unreserved`, `reserved`, `gen-delims`, `sub-delims`, `ucschar` and `iprivate`: in another package: rule-codes/ietf-rfc-5234, rule-codes/ietf-rfc-3986 and rule-codes/ietf-rfc-3987, from which the section takes these rules
- Section 1.6: advice that code cannot carry out. It asks the one who gives a value to normalise it before expansion; that a prefix counts code points is section 2.4.1.
- Section 4: advice that code cannot carry out. It warns those who write templates and choose values, and names no check for the expansion.
- Appendix A: advice that code cannot carry out. It holds hints for an implementation and says itself that it is not normative.
