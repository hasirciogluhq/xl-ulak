# The Ulak format, version 1

The bytes `encode` writes. The format is for two programs that both know the message: it carries field numbers and no names.
Numbers in this text are decimal, bytes are hexadecimal.

## A message

```
input   = C1 fields
fields  = field*
field   = key value
key     = varint(difference * 8 + kind)
```

- The first byte, `C1`, says "Ulak format, version 1". It never starts UTF-8 text, JSON or a MessagePack value. Another version
  will have another first byte.
- `difference` is the number of the field minus the number of the field before it in the same message, or minus 0 for the first
  one. It is at least 1: the fields are in the order of their numbers and no number comes twice. A field number is from 1 to
  536870911.
- A message ends where its bytes end.

## Values

| kind | | the value behind the key |
|---|---|---|
| 0 | varint | a varint |
| 1 | fixed 4 | 4 bytes, the lowest first |
| 2 | fixed 8 | 8 bytes, the lowest first |
| 3 | block | a varint with the length, then that many bytes |
| 4 | list | a varint with the length, then that many bytes: the kind of the elements (one byte, 0 to 3) and the elements without keys |
| 5 | zero | nothing: the varint 0, a fixed value with all bits 0, an empty block or an empty list |
| 6 | one | nothing: the varint 1 |

Kind 7 is not valid. A *varint* has seven bits of the number in each byte, the lowest bits first; the high bit is set in every
byte but the last. It has at most 10 bytes and no needless ones: `80 00` is not valid.

| type of the field | kind |
|---|---|
| `u8` to `u64` | varint |
| `i8` to `i64`, enum | varint of the zigzag number: 0, -1, 1, -2, 2 become 0, 1, 2, 3, 4 |
| the same with `fixed` | fixed 8 for the 64-bit types, else fixed 4; signed numbers in two's complement |
| `bool` | the varint 0 or 1 |
| `f32`, `f64` | fixed 4, fixed 8 (IEEE 754) |
| `String` | block, UTF-8 |
| `String` with `bytes` | block |
| message | block with its fields, without the `C1` |
| `Vec<T>` | list with the kind of `T` |

The difference between keys starts at 0 again inside a message.

## What is written

- A zero, a `false`, an empty text or list and a message without a single field in it are left out. The reader starts with them.
- They are written, as kind 5, in an `Option` that is `Some`, in a oneof and in a field with a default.
- Values 0 and 1 of a varint are written as kind 5 and 6, except in a list.

So there is one way to write a message, and equal messages have equal bytes.

## What a reader does

- A field it does not know is skipped by its kind, kept, or refused, as the message says.
- A kind that does not fit the type of the field is an error, and so is a number that does not fit its type.
- Every length is compared with what is left of the message around it before it is used.
- The input is at most 64 MiB, messages are at most 100 deep and all lists have at most 4194304 elements together. `Limits`
  changes the three.
- Bytes that are left out make no difference: a reader takes a zero that is written as kind 0.

## Changing a message

| safe | not safe |
|---|---|
| a new field with a new number | a number used again for something else: put it into `reserved` |
| a field removed | a signed type for an unsigned one |
| another name | `fixed` added or removed |
| a wider type of the same sign, `i32` to `i64` | a narrower type, unless the values fit |
| `T` to `Option<T>` and back | `T` to `Vec<T>` |
| `bool` to `u8` | |

## Example

```xlang
@ulak
struct Point {
    @field(1) x: i32
    @field(2) y: i32
    @field(4) name: Option<String>
}
```

`Point { x: 1, y: -3 }` with the name `ab`:

```
C1           version 1
08 02        field 1 (0 + 1), varint: 2 is zigzag for 1
08 05        field 2 (1 + 1), varint: 5 is zigzag for -3
13 02 61 62  field 4 (2 + 2), block of 2 bytes: "ab"
```
