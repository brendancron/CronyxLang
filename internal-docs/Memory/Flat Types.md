# Flat Types

Cronyx has two kinds of type.

- A plain `type` is shared when it is passed around, like a Java object.
- A `flat type` is copied, like a Rust value. Assigning it, passing it, or returning it makes a copy.

```cronyx
type Point { x: Int, y: Int }
var a = Point { x: 1, y: 2 };
var b = a;
b.x = 99;
print(a.x);       // 99: b and a are the same value

flat type FlatPoint { x: Int, y: Int }
var c = FlatPoint { x: 1, y: 2 };
var d = c;
d.x = 99;
print(c.x);       // 1: d is a copy
```

`flat` is a modifier on `type`, so it applies to sum types as well as records:

```cronyx
flat type Token { Num(Int), Plus, Minus }
```

## Copies happen at every boundary

```cronyx
flat type Counter { n: Int }

fn bump(c: Counter): Counter {
    var c2 = c;
    c2.n = c2.n + 1;
    return c2;
}

var c = Counter { n: 0 };
var d = bump(c);
print(c.n);       // 0
print(d.n);       // 1
```

## Nesting

A flat value inside a flat value is part of it, so copying the outer value copies the inner one. A flat value inside a plain value is shared along with the plain value that holds it.

```cronyx
flat type Inner { v: Int }
flat type Outer { inner: Inner }

var o = Outer { inner: Inner { v: 1 } };
var p = o;
p.inner.v = 2;
print(o.inner.v);   // 1
```

## What a flat type can hold

Every field must have a size known at compile time.

| Field                                                         | Why its size is fixed                                       |
| ------------------------------------------------------------- | ----------------------------------------------------------- |
| `Int`, `Float`, `Bool`, `Char`, `Byte`, `Unit`                | Primitives                                                  |
| Another flat type, with no cycle                              | The sum of its own fields                                   |
| Any plain type, including `String`, `List<T>` and `Option<T>` | Held as a shared reference: one word, whatever is behind it |
| Closures and trait objects                                    | Fixed-size handles                                          |
| A type parameter, as in `flat type Pair<T> { a: T, b: T }`    | Known once `T` is                                           |

What it can't hold is a cycle made only of flat types:

```cronyx
flat type Node { next: Node }           // error: itself
flat type A { b: B }
flat type B { a: A }                    // error: through another flat type
flat type Wrap<T> { v: T }
flat type Loop { w: Wrap<Loop> }        // error: through a generic, caught at instantiation
```

A flat type can still refer to itself through a plain type, which supplies the indirection:

```cronyx
flat type Node { value: Int, next: Option<Node> }
flat type Tree { value: Int, children: List<Tree> }
```

So the check is cycle detection over flat fields only. A plain type ends every path.

Methods and impls on a flat type work as they do on a plain type.

## Without references

Until Cronyx has references, there is no way to name a place rather than copy it, which has three consequences.

A method gets a copy of `self`, so it can't change the receiver:

```cronyx
flat type Counter { n: Int }
impl Counter {
    fn bump(self) { self.n = self.n + 1; }
}

var c = Counter { n: 0 };
c.bump();
print(c.n);   // 0
```

Indexing a `List` calls `Index.get`, which returns a copy, so a write through the index is lost:

```cronyx
var xs: List<FlatPoint> = [FlatPoint { x: 1, y: 2 }];
xs[0].x = 99;
print(xs[0].x);   // 1
```

A built-in `Array` is indexed directly rather than through a method, so its element is a place and the write lands in the array:

```cronyx
var arr: Array<FlatPoint> = [FlatPoint { x: 1, y: 2 }];
arr[0].x = 99;
print(arr[0].x);  // 99
```

So a flat value can be changed in place only through a variable, a field path such as `o.inner.v = 2`, or an `Array` element. To change a `List` element, read it, change the copy, and store it back with `xs[0] = p`.

A flat value can't be used as a trait object, since a trait object needs something to point at:

```cronyx
trait Speaker { fn speak(self): Unit; }
impl Speaker for FlatPoint { fn speak(self) { print("..."); } }

var s: Speaker = FlatPoint { x: 1, y: 2 };   // error
```

Rust solves the first two with `&mut self` and `IndexMut`, both of which hand back a reference, and Cronyx will do the same once it has references.
