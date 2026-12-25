# xl-ulak

Typed messages between programs for [xlang](https://github.com/hasirciogluhq/xlang): a server and its clients, two services, a
program and its files. *Ulak* is Turkish for courier.

[![ci](https://github.com/hasirciogluhq/xl-ulak/actions/workflows/ci.yml/badge.svg)](https://github.com/hasirciogluhq/xl-ulak/actions/workflows/ci.yml)

- A message is a struct or class with `@ulak`, or a definition made in code. Both have the same options and the same bytes.
- Nothing is looked up at run time for a struct: the code for each field is picked while the program is compiled.
- Fields go by number, so old and new programs understand each other.
- `decode` checks lengths, depth, UTF-8 and your own rules before you see a value.
- The bytes are the small [Ulak format](docs/format.md).
  [xl-proto](https://github.com/hasirciogluhq/xl-proto) writes and reads the same messages as Protobuf.

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-ulak
xl pkg install
```

It needs xlc rc.19 or newer.

## Usage

```xlang
from "std" import String, Vec, Option, Result, println
from "github.com/hasirciogluhq/xl-ulak" import ulak, encode, decode, create

@ulak(package = "app.v1")
class Address {
    @field(1) street: String
    @field(2, pattern = "^[0-9]{5}$") zip: String
}

@ulak(package = "app.v1", reserved = "6")
class User {
    @field(1) id: u64
    @field(2, min = 1, max = 64) name: String
    @field(3, value = 18, max = 150) age: i32
    @field(4) tags: Vec<String>
    @field(5) address: Option<Address>
    @skip visits: u64
}

@entry fn main() -> i32 {
    local user = create<User>()
    user.name = String("Ada")

    local bytes = encode(&user)
    switch decode<User>(&bytes) {
        case Result.Ok(u) { println("{} is {} years old", u.name.asStr(), u.age) }
        case Result.Err(p) { println("refused: {}", p.text().asStr()) }
    }
    return 0
}
```

| | |
|---|---|
| `create<T>()` | a new `T` with the defaults of its fields; `T()` has zeros |
| `encode(&v) -> String` | the bytes of `v`. It does not check the rules |
| `decode<T>(&bytes) -> Result<T, Problem>` | reads and checks a message |
| `decodeWithin<T>(&bytes, &limits)` | the same with your own `Limits` for size, depth and number of elements |
| `check(&v) -> Option<Problem>` | the first rule `v` breaks |
| `modelOf<T>() -> Catalog` | the definition of `T` and of the types in it |

A `Problem` has a `kind`, the `path` of the field, a `message` and the `offset` in the input. `text()` puts them into one line:
`address.zip: must match ^[0-9]{5}$`.

## Fields

A field has `@field(number)`, `@oneof(numbers)`, `@unknown` or `@skip`. One without any is an error, so none is forgotten.

| type | |
|---|---|
| `i8` to `i64`, `u8` to `u64`, `f32`, `f64`, `bool`, `String` | a zero or empty value takes no bytes |
| another type with `@ulak` | a message or an enum |
| `Option<T>` | tells a missing value from a zero |
| `Option<Box<T>>` | a message inside itself |
| `Vec<T>` | a list. A list in a list needs a message between them |

| option of `@field` | |
|---|---|
| `name = "e_mail"` | the name in problems and in other formats |
| `value = 18` | the value when the field is not in the input. It will also be spelled `default = 18` once xlc takes that word |
| `min = 1`, `max = 64` | of a number; of the characters of a text; of the elements of a list. A fraction is written as text: `min = "0.5"` |
| `pattern = "^[a-z]+$"` | a regular expression ([std/regex](https://hasirciogluhq.github.io/xlang-docs/std/regex/)) for a text or each text of a list |
| `bytes` | the `String` holds any bytes, not UTF-8 text |
| `fixed` | always 4 or 8 bytes: shorter for numbers that are mostly large |
| `deprecated` | noted in the definition |
| `map`, `zigzag`, `expanded` | only matter for Protobuf |

| option of `@ulak` | |
|---|---|
| `name = "Person"`, `package = "app.v1"` | the full name, `app.v1.Person` |
| `reserved = "6, 10-19"` | numbers that must not be used again |
| `unknown = error` | refuses a field the message does not have. Without it, and without an `@unknown` field, it is dropped |

A mistake in the options is an error of the compiler at the attribute.

### Enums

```xlang
@ulak(package = "app.v1")
enum State: i32 {
    Open = 0
    Paid = 1
}
```

A number without a member stays as it is, so a value from a newer program survives. Give a `switch` a `default`.

### One of several

An enum with payloads is a oneof. The field that holds it has a number for each member with a payload, in their order, and the
first member is the empty one:

```xlang
@ulak
enum Contact {
    None
    Email(String)
    Phone(u64)
}

@ulak
class Person {
    @field(1) name: String
    @oneof(2, 3) contact: Contact
}
```

`@ulak(bytes = "Raw", zigzag = "Delta, Shift")` on the enum gives `bytes`, `fixed` and `zigzag` to the members it names. A payload
with type parameters needs a name of its own with xlc rc.19: `type Next = Box<Person>` and `Later(Next)`.

### Unknown fields

A program that reads a message, changes it and sends it on can keep the fields it does not know:

```xlang
@ulak
class Person {
    @field(1) name: String
    @unknown rest: Unknown
}
```

## Definitions in code

The attribute makes these calls for you. Write them yourself when the definition is only known at run time:

```xlang
local catalog = Catalog()
catalog.add(Ulak("User").package("app.v1")
    .field(1, "id", u64Type())
    .field(2, "name", stringType().min(1).max(64))
    .field(3, "age", i32Type().default(18).max(150))
    .field(4, "tags", listType(stringType()))
    .reserve(6, 6)
    .build())

local user = Record(&catalog, "app.v1.User")
user.set("id", 7)
user.push("tags", "admin")
local bytes = encodeRecord(&user)
```

| | |
|---|---|
| types | `i8Type()` to `u64Type()`, `f32Type()`, `f64Type()`, `boolType()`, `stringType()`, `bytesType()`, `namedType("Address")`, `listType(t)` |
| options of a type | `min`, `max`, `pattern`, `default`, `optional`, `list`, `oneof("group")`, `fixed`, `zigzag`, `expanded`, `map`, `deprecated` |
| `Ulak(name)` | `package`, `field`, `member(1, "Paid")` for an enum, `reserve(low, high)`, `unknown(UnknownRule.Keep)`, `build` |
| `Catalog` | `add`, `find(fullName)`, `check()` for names that lead nowhere |
| `Record` | `set`, `push`, `get`, `has`, `clear`, and `int`, `uint`, `real`, `flag`, `text` to read a field |
| | `encodeRecord`, `decodeRecord(&catalog, name, &bytes)`, `decodeRecordWithin`, `checkRecord` |

`build` and `Record` panic on a mistake of the program: a number used twice, a field that does not exist.

## Changing a message

Add a field with a new number, or remove one and put its number into `reserved`. Never give a number to something else.
[docs/format.md](docs/format.md#changing-a-message) lists what else is safe.

## Good to know

- A type with `@ulak` needs no `init` with parameters: `decode` makes it with `T()`.
- The types of a message may live in different modules. Import `ulak` in each one that uses it.
- [docs/formats.md](docs/formats.md) says how to add a format of your own.

## Development

```bash
test/run.sh <xlc> <stdlib dir>   # what CI runs: the tests in src, examples, a short round of the fuzzer
```

| | |
|---|---|
| `src/derive.xl` | `@ulak` |
| `src/types.xl`, `src/codec.xl` | the types a field can have, and how each goes through a format |
| `src/writer.xl`, `src/reader.xl`, `src/buffer.xl` | the Ulak format |
| `src/check.xl`, `src/problem.xl`, `src/unknown.xl` | rules, errors, unknown fields |
| `src/model.xl`, `src/record.xl`, `src/message.xl` | definitions; records; `encode` and `decode` |

CI runs the tests on Linux (x86-64, arm64) and Windows x86-64 with the newest `xlc` and stdlib releases. The macOS build is only
type-checked for now.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`. Merging its release pull request writes `CHANGELOG.md`, tags
the commit and creates the GitHub release.

## License

Apache 2.0
