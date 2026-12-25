# xl-ulak

Typed messages between programs, for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Design

- `docs/format.md` is the specification of the bytes: a change of `writer.xl` or `reader.xl` that it does not describe is a bug.
  Released bytes never change; another format gets another first byte.
- The package knows no other format. What a format must offer is in `docs/formats.md`.
- `@ulak` and the builder have the same options, and a struct and a record have the same bytes: `test/fuzz.xl` compares them.
- The input is not trusted: compare every length with what is left before using it.
- The package name is written in `derive.xl` (`PACKAGE`) because the generated code imports it, so tests and examples import the
  package by its name.
- xlc rc.19: a generic method called from another module names no type of its own module in its signature. Generated methods
  take `self: *S`, the classes have theirs in the class body, and numbers in generated calls are typed (`1 as u32`).

## Development

```sh
test/run.sh <xlc> <stdlib dir>   # what CI runs
```
