# Adding a format

A format is two classes. The code `@ulak` writes and the one for records call their methods, so a message that works with the Ulak
format works with yours. `writer.xl` and `reader.xl` are the example; `xl-proto` is another one.

`n` is the number of the field, 0 for an element of a list. `o` holds the options of the field: `ALWAYS`, `ZIGZAG`, `FIXED`,
`BYTES`, `EXPANDED`. A zero that is left out never reaches the writer.

## The writer

```xlang
fn field<T>(self, n: u32, p: *T, o: u32) { ulakPut(self, n, p, o) }
fn int(self, n: u32, v: i64, bits: u32, o: u32)
fn uint(self, n: u32, v: u64, bits: u32, o: u32)
fn enumNumber(self, n: u32, v: i32)
fn flag(self, n: u32, v: bool)
fn float(self, n: u32, bits: u32)               // the bits of an f32
fn double(self, n: u32, bits: u64)
fn block(self, n: u32, s: *String)              // text or bytes
fn open(self, n: u32) -> Frame                  // a message inside; Frame is a struct of your own
fn close(self, f: *Frame, leaveOut: bool)       // leaveOut: write nothing at all for an empty message
fn list(self, n: u32, shape: Shape, o: u32) -> Frame
fn closeList(self, f: *Frame)
fn keep(self, u: *Unknown)                      // called before the fields
fn finish(self)                                 // called after the fields of the whole message, and by close
```

## The reader

```xlang
fn field<T>(self, p: *T, o: u32) -> bool { return ulakGet(self, p, o) }
fn fresh<T>(self, p: *T) -> T { return ulakFresh(p) }
number: u32                                     // the field `next` found
failed: bool
fn next(self) -> bool                           // false at the end of the message and after a failure
fn accept(self, shape: Shape) -> bool           // false: the value was skipped, or the decode has failed
fn int(self, bits: u32, o: u32) -> i64
fn uint(self, bits: u32, o: u32) -> u64
fn enumNumber(self) -> i32
fn flag(self) -> bool
fn fixed4(self) -> u32
fn fixed8(self) -> u64
fn block(self, s: *String, text: bool)
fn open(self) -> Frame
fn close(self, f: *Frame)                       // puts `number` back
fn list(self, shape: Shape) -> Frame
fn item(self, f: *Frame) -> bool                // goes to the next element
fn skip(self)
fn keep(self, u: *Unknown)
fn refuse(self)                                 // unknown = error
fn trace(self, name: str)                       // after a failure: the name of the field around it
```

After a failure every method returns zero or false. `number` stays the field that failed until `trace` was called.
