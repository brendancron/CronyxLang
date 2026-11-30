# Implicit `main` playground

The entry file's top-level statements are the body of `fn main(): Int`, the program's entry point. The interpreter calls `main` and exits with what it returns: `0`, unless a top-level `return` says otherwise. The handlers for the system effects the program performs go inside `main`, so nothing is left at the top level. Tick **processed** on a block to see it.

A top-level `var` is a local of `main`. Every `fn` stays a declaration of the program, so a function can't read a top-level variable: pass it in, or write a lambda at the top level, which is inside `main` and captures as any lambda does.

Edit the examples freely.

## A function can't read a top-level `var`

**Example 1**

```cronyx
var count = 0;
fn inc() { count = count + 1; }
fn twice() { inc(); inc(); }
fn square(x: Int): Int { return x * x; }
twice();
print(square(count));
```

Fails: `'count' is a variable of the top level, local to it, so a function cannot read it; pass it in as an argument.`, at the read in `inc`. Today this prints `4`.

## Pass it in

**Example 2**

```cronyx
fn inc(count: Int): Int { return count + 1; }
fn twice(count: Int): Int { return inc(inc(count)); }
fn square(x: Int): Int { return x * x; }
var count = 0;
count = twice(count);
print(square(count));
```

Prints `4`.

## Or capture it with a top-level lambda

**Example 3**

```cronyx
var count = 0;
var inc = () => { count = count + 1; };
var twice = () => { inc(); inc(); };
fn square(x: Int): Int { return x * x; }
twice();
print(square(count));
```

Prints `4`.

## The top level sets the exit code

**Example 4**

```cronyx
print("leaving with 3");
return 3;
```

Prints `leaving with 3` and exits `3` (the runner shows the code in its status line). Its processed code is the whole program:

```text
fn main(): Int {
    __write_out(("leaving with 3" + "\n"));
    return 3;
}
```

`return 0` is added only when the end of the top level can be reached. Today this fails: `Expected Unit, got Int`.

## Functions called from outside `main` still work

Functions are declarations, so a deriver, a helper a `meta` block calls, and an `impl` calling an entry function all work as they do today.

**Example 5**

```cronyx
trait Named { fn type_name(self): String; }

type Cat;

fn derive(shape: TypeShape) for Named {
    match shape {
        TypeShape.Product(t, _, _) => {
            var label = str(t);
            gen impl Named for t { fn type_name(self): String { return label; } }
        }
        _ => {}
    }
}

derive Named for Cat;
var cat = Cat;
print(cat.type_name());
```

Prints `Cat`.

**Example 6**

```cronyx
type Bag { items: Array<Int> }

fn biggest(xs: Array<Int>): Int {
    var best = xs[0];
    for (x in xs) { if (x > best) { best = x; } }
    return best;
}

impl Bag { fn max(self): Int { return biggest(self.items); } }

print(Bag { items: [3, 9, 4] }.max());
```

Prints `9`.

## Fixed: a nested function that performs a control effect

A function nested inside another one can now throw, abort, suspend and take a handler, and still sees the enclosing function's locals:

**Example 7**

```cronyx
trait Error { @abort fn throw<T>(msg: String): T; }

fn outer() {
    fn risky(bad: Bool): Int {
        if (bad) { return throw("failed"); }
        return 1;
    }
    run<Unit> {
        print(risky(false));
        print(risky(true));
    } handle<Error> {
        fn throw(m) { print("caught " + m); }
    }
}
outer();
```

Prints `1`, then `caught failed`. The CPS transform's converted copy of `risky` is placed inside `outer`, next to the original, rather than at the top level; tick **processed** to see it. Before the fix this failed with `'risky' is not a declaration`.

## A note when a top-level `var` is shadowed

A function can't see the top level's variables, so a name it reads resolves to whatever else declares it.

**Example 8**

```cronyx
import "std/io/Console";

var write = 2;
fn twice(): Int { return write * 2; }
print(twice());
```

Fails: `No operator * for (Stream, String) -> <Console> Unit and Int`, at `write` in `twice`: it is Console's `write` function there, not the variable. The error stays, with a note after it:

```text
  note: 'write' here is std/io/Console's `write`. The top-level variable 'write' is local to the top level, so a function cannot read it.
```

## User defines main
```cx
fn main(): Int {
	print("hello world!");
	return 0;
}
```

## Your own `main`

When the entry file declares `fn main`, that is the entry point: no `main` is generated, and the top-level statements don't run, as an imported file's don't. `main` returns `Int` (the exit code) or `Unit` (exit `0`), runs under the same handlers as a generated one, and any other signature is an error.

**Example 9**

```cronyx
print("not run");

fn main(): Int {
    print("hello world!");
    return 0;
}
```

Prints `hello world!` only: `print("not run")` is a top-level statement beside a written `main`, so it doesn't run.

## Fixed: writing a file and calling `exit` in one program

**Example 10**

```cronyx
import { Exit } from "std/os/Process";
import { write_text } from "std/fs/File";

write_text("x.txt", "x");
exit(6);
```

Writes `x.txt` and exits `6`. It used to fail with `'__root' is declared inline, but this call cannot be inlined: its types are not settled.` Writing a file makes the program async, so it runs under `block_on`; an unused copy of `block_on` was left in the program with a type nothing ever decided, which stopped `__root` from being inlined.
