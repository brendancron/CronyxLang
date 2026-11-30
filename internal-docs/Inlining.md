Lets look at the following method:
```cx
print("hello, world");
```

Today it builds a handler record for one call:
```cx
fn print#0(value, ev#h) {
    ev#h.Console.write(Out, str(value) + "\n");
}

fn __root#0(main) {
    var hv = { write: (to, text) => { match to { Out => __write_out(text), Err => __write_err(text) } } };
    main({ Console: hv });
}

__root#0((ev#h) => { print#0("hello, world", ev#h); });
```
A record holding a closure, passed through `main` and `print`, then read twice to make the call. But only one handler of `Console` exists, so where `write` goes is decided before the program runs. It should be:
```cx
fn print#0(value) {
    __write_out(str(value) + "\n");
}

print#0("hello, world");
```

# The handler is part of the key
The walk already makes an instance per key, and it knows which `run` binds each effect around every call it reaches. So the handler becomes part of the key: `print` under the root's handler and `print` under a test's capturing handler are two instances, each calling its own `write`.
```cx
run<Unit> {
    print("captured");
} handle<Console> {
    fn write(to, text) { out.push(text); }
}
print("to the terminal");
```
`print#0` calls the root's `write`; `print#1` calls this run's. Neither takes a record.

# Which calls go direct
A call goes direct when the walk can name the handler that answers it. Three outcomes:

## Direct and inlined
The handler is known, and its method reads nothing but its parameters and top-level names. The method becomes an ordinary function, the call names it, and a small one is inlined with its constant arguments folded.
```cx
handle<Console> {
    fn write(to, text) { match to { Stream.Out => { __write_out(text); } Stream.Err => { __write_err(text); } } }
}
```
`write(Out, text)` becomes `__write_out(text)`.

## Direct with its environment
The handler is known, but its method reads something of the run's: a local, or the fields of a handler value.
```cx
var out: List<String> = [];
run<Unit> { print("a"); } handle<Console> { fn write(to, text) { out.push(text); } }
```
The instance of `print` is placed inside the run's scope, as an instance whose key holds a local type is placed beside that type, so it reads `out` directly: no record, no closure. A named handler with fields (`run { … } with counter`) is called as its type's method with the value as `self`, so only the value is passed, not a record of closures.

## Kept as evidence
The walk cannot name the handler, so the call reads it from the record as today:
- **A function value.** A lambda or a function passed as an argument performs its effects wherever it is eventually called, which the walk does not know where it is created.
  ```cx
  fn twice(f: () -> <Console> Unit) { f(); f(); }
  ```
  `f`'s calls of `write` stay evidence. `twice` itself is keyed by the handler around its call, so a `print` written in `twice`'s own body still goes direct.
- **A handler chosen at run time.** A handler passed in as a value, or picked by a condition, is a value the walk has not seen.
- **A trait object.** A call through `dyn` is evidence by construction.

# What it costs
A function reached under several handlers is several instances: more code, the same trade Zig's `comptime` and Rust's generics make, and only where handlers actually differ. Recursion under one handler is one instance.

The evidence record exists only where some call in the function is kept as evidence. A function whose every call went direct takes no `ev#h`.

# Inlining a trait
```cx
trait SomeTrait {
	fn someFunc(): Unit;
}

type Regular impl SomeTrait {
	fn someFunc() {
		print("Normally Invoked");
	}
}

type Inlined impl SomeTrait {
	inline fn someFunc() {
		print("This gets inlined");
	}
}

Regular.someFunc();
Inlined.someFunc();
```
