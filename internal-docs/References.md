# References

A reference names a place rather than copying what is in it. It is what lets a method change a flat receiver, a `List` index hand back an element rather than a copy of it, and an allocator hand back memory.

## A reference is a value

`&T` is an ordinary type. A reference can be passed, stored in a field, returned, and kept in a collection:

```cronyx
flat type Counter { n: Int }

fn bump(c: &mut Counter) { c.n = c.n + 1; }

type Holder<T> { at: &T }

fn first(xs: &List<Counter>): &Counter { return &xs[0]; }

var mut c = Counter { n: 0 };
bump(&mut c);
print(c.n);                   // 1

var h = Holder { at: &c };
print(h.at.n);                // 1

var xs: List<Counter> = [Counter { n: 5 }, Counter { n: 6 }];
print(first(&xs).n);          // 5
```

A reference can outlive what it points at. Using one that does is the programmer's mistake, not something the language rules out.

A reference that existed only as a parameter, as Swift's `inout` and C#'s `ref` do, would fix methods and nothing else: `get` couldn't return one, and `Box` couldn't hold one.

## `&` takes the address of any place

A local, a field and an array element can all be referred to:

```cronyx
flat type Inner { v: Int }
flat type Outer { inner: Inner }

var c = Inner { v: 1 };
var o = Outer { inner: Inner { v: 2 } };
var arr: Array<Inner> = [Inner { v: 3 }];

var r = &c;
var s = &o.inner;
var t = &arr[0];
print(r.v);                   // 1
print(s.v);                   // 2
print(t.v);                   // 3
```

What is not a place, such as a call's answer or a literal, is given one of its own first, as a temporary: `&Counter { n: 0 }` refers to a fresh counter.

Nothing is moved to the heap behind the program's back, so a reference to a local dangles once its function returns:

```cronyx
flat type Counter { n: Int }

fn broken(): &Counter {
    var c = Counter { n: 0 };
    return &c;                // dangles
}

print(broken());
```

What outlives its function goes on the heap explicitly, in a `Box`, as in Rust:

```cronyx
flat type Counter { n: Int }

// `Box` is not built yet.
// fn made(): Box<Counter> {
//     return Box.new(Counter { n: 0 });
// }
```

There is no borrow checker, for now: nothing stops `broken` from compiling.

## `&T` reads, `&mut T` writes

A function says in its signature whether it changes what it is handed:

```cronyx
flat type Counter { n: Int }

fn total(xs: &List<Counter>): Int {
    var mut sum = 0;
    for (c in xs) { sum = sum + c.n; }
    return sum;
}
fn bump(c: &mut Counter) { c.n = c.n + 1; }

var mut c = Counter { n: 1 };
bump(&mut c);
var xs: List<Counter> = [c, Counter { n: 5 }];
print(total(&xs));            // 7
```

`mut` is a permission and nothing more. With no borrow checker, two references, `&mut` or not, may point at the same place at once.

## Read-only is deep

Everything reached through a `&T` is read-only, plain values included:

```cronyx
type Account { balance: Int }
flat type Slot { id: Int, acct: Account }

fn peek(s: &Slot) {
    // s.id = 2;              // error
    // s.acct.balance = 0;    // error: acct was reached through s
    print(s.acct.balance);
}

var slot = Slot { id: 1, acct: Account { balance: 10 } };
peek(&slot);                  // 10
```

A plain value is itself a shared reference, so read-only has to travel with it, or copying it out would undo the promise:

```cronyx
type Account { balance: Int }
flat type Slot { id: Int, acct: Account }

fn peek(s: &Slot) {
    var a = s.acct;
    // a.balance = 0;         // must be an error too
    print(a.balance);
}

peek(&Slot { id: 1, acct: Account { balance: 10 } });   // 10
```

## `mut` is part of the type, and read-only is the default

`mut T` is a writable `T`, and `T` alone is read-only, for plain types as for references:

```cronyx
type Account { balance: Int }

fn rename(a: mut Account) { a.balance = 0; }
fn show(a: Account) { print(a.balance); }

var mut a = Account { balance: 10 };
rename(a);
show(a);                      // 0
```

A `mut T` is accepted anywhere a `T` is. The reverse never happens: a fresh literal can be `mut`, and otherwise `mut` comes only from something already `mut`. So a value reached through a `&T` can't be made writable by copying it:

```cronyx
type Account { balance: Int }
flat type Slot { id: Int, acct: Account }

fn peek(s: &Slot) {
    var b = s.acct;           // Account, not mut Account
    print(b.balance);
}

peek(&Slot { id: 1, acct: Account { balance: 10 } });   // 10
```

A local is read-only unless it says otherwise. `var mut c = e` is short for `var c: mut T = e`, and it is an error when `e` isn't writable:

```cronyx
type Account { balance: Int }
flat type Slot { id: Int, acct: Account }
flat type Counter { n: Int }

var mut c = Counter { n: 0 };
c.n = 1;
print(c.n);                   // 1

var d = Counter { n: 0 };
// d.n = 1;                   // error: d is read-only

fn peek(s: &Slot) {
    // var mut b = s.acct;    // error: s.acct is read-only
}
```

`mut` is the only flag, as in Rust: it allows both writing what a variable holds and giving the variable another value. A plain `var` can do neither:

```cronyx
var n = 0;
// n = n + 1;                 // error: n is not mut
var mut m = 0;
m = m + 1;
print(m);                     // 1
```

## Reaching through a reference

A field, a method call and an index go through a reference on their own. The whole value is `r.*`, which reads it or, as the target of an assignment, replaces it:

```cronyx
flat type Counter { n: Int }

fn bump(c: &mut Counter) { c.n = c.n + 1; }
fn reset(c: &mut Counter) { c.* = Counter { n: 0 }; }
fn copy_out(c: &Counter): Counter { return c.*; }

var mut c = Counter { n: 5 };
bump(&mut c);
print(c.n);                   // 6
var copy = copy_out(&c);
reset(&mut c);
print(c.n);                   // 0
print(copy.n);                // 6
```

`.*` is postfix, so it chains left to right: `a.b.*.c`.

A `match` reads its scrutinee through a reference too, and then binds references into the payload rather than copies of it, as Rust's default binding modes do: through a `&T` each binding is a `&` to its part, through a `&mut T` a `&mut`, so a write through the binding changes the matched value in place. A value matched directly still binds copies:

```cronyx
flat type Pair { a: Int, b: Int }
flat type Slot { Full(Pair), Empty }

var mut s = Slot.Full(Pair { a: 1, b: 2 });
match &mut s {
    Slot.Full(p) => { p.a = 9; }   // p: &mut Pair, so s changes
    Slot.Empty => {}
}
print(s);                     // Full(Pair { a: 9, b: 2 })
```

A reference is printed and compared as what it refers to: `print(&n)` prints `n`, and `&a == &b` compares `a` and `b`.

## Never null

Every `&T` points at something. Absence is `Option<&T>`:

```cronyx
flat type Counter { n: Int }

fn find(xs: &List<Counter>, n: Int): Option<&Counter> {
    for (var mut i = 0; i < xs.len(); i += 1) {
        if (xs[i].n == n) { return Option.Some(&xs[i]); }
    }
    return Option.None;
}

var xs: List<Counter> = [Counter { n: 5 }, Counter { n: 3 }];
match find(&xs, 3) {
    Option.Some(c) => print(c.n),       // 3
    Option.None => print("none"),
}
match find(&xs, 4) {
    Option.Some(c) => print(c.n),
    Option.None => print("none"),       // none
}
```

`None` can be stored as address 0, so `Option<&T>` stays one word.

## Method receivers

A method takes its receiver as `self`, `mut self`, `&self` or `&mut self`, and a call takes the reference itself:

```cronyx
flat type Counter { n: Int }

impl Counter {
    fn get(&self): Int { return self.n; }
    fn bump(&mut self) { self.n = self.n + 1; }
}

var mut c = Counter { n: 0 };
c.bump();                     // Counter.bump(&mut c)
print(c.get());               // 1
```

`&self` is short for `self: &Self`, and `&mut self` for `self: &mut Self`.

`mut self` is a writable copy of a flat receiver, but the shared object itself for a plain one: `List.push(mut self)` changes the caller's list, while a flat type's `mut self` method never changes the caller's value.

## Indexing returns references

```cronyx
// The stdlib's declarations, in std/core/Ops:
// trait Index<Idx> { fn get(&self, at: Idx): &Output; }
// trait IndexMut<Idx>: Index<Idx> { fn get_mut(&mut self, at: Idx): &mut Output; }
// trait Slice<Idx> { fn slice(&self, at: Idx): Output; }

flat type Point { x: Int, y: Int }

var mut xs: List<Point> = [Point { x: 1, y: 2 }];
var p = xs[0];                // through get: a copy
xs[0].x = 5;                  // through get_mut: in place
xs[0].y += 10;
print(p.x);                   // 1
print(xs[0].x);               // 5
print(xs[0].y);               // 12
```

`xs[i]` read as a value goes through `get`, so it gives a copy of a flat element and the shared object for a plain one. `xs[i].x = 5` and `xs[i] = v` go through `get_mut` and write in place, and `xs[i] += v` calls `get_mut` once, reading and writing through what it answers. A method taking `&mut self` or `mut self`, called on an element as `xs[i].bump()`, reaches it through `get_mut` too. There is no `set`: assigning to an element is a write through `get_mut`. A `List` element is then a place, as an `Array` element already is.

A range index, `xs[a:b]`, goes through `Slice` instead, and answers with a copy by value: a range finds a new value, not a place.
