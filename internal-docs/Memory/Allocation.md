Goals:
1) Allocation by effect, cleaner than zig with stateful allocators and stateless allocators
2) All allocations are explicit in post-processed code
## Alloc Trait
This is the trait for allocation in cronyx
```cx
trait Alloc {
	fn alloc(self, len: Int, align: Int): Option<Ptr>;
    fn free(self, ptr: Ptr, len: Int, align: Int);
    fn resize(self, ptr: Ptr, len: Int, align: Int, new_len: Int): Bool;
    fn remap(self, ptr: Ptr, len: Int, align: Int, new_len: Int): Option<Ptr>;
}
```
## Allocation Convienience
```cx
inline fn alloc<T>(allocator: Alloc, num: Int): Option<Ptr<T>>
```
## Every allocation is a call in the processed code

Source may hide an allocation; the code after metaprocessing (`--dump-code`) may not. Every allocation there is a call to an `Alloc` operation or to Cronyx code that performs one. No pass after metaprocessing allocates on its own.

A plain `type` is still heap allocated by default, as a Java object is, and a `flat type` lives in place, as a Rust value does, reaching the heap only through a `Box` or another heap structure. The rule changes what a plain literal becomes, not where it lives:

```cronyx
type Point { x: int, y: int }

fn origin(): <Alloc> Point {
    Point { x: 0, y: 0 }
}

let p = origin();
```

processes to:

```cronyx
type Point { x: int, y: int }

fn origin(): <Alloc> Point {
    new(Point.fields { x: 0, y: 0 })
}

let p = origin();
```

`Point.fields` is the flat record every plain type has (spelling open), and a plain `Point` is a pointer to one. `Alloc` reaches the row through the call to `new`, as any effect does.

## Flat types

A flat literal allocates nothing, so it is the same before and after metaprocessing: it lives in the frame or inside whatever holds it. A frame is not an allocation; the rule is about `Alloc`.

A flat value reaches the heap only inside something that already allocates explicitly:

```cronyx
flat type FlatPoint { x: int, y: int }
type Shape { corner: FlatPoint }

let s = Shape { corner: FlatPoint { x: 1, y: 2 } };
let mut ps: mut List<FlatPoint> = [];
ps.push(FlatPoint { x: 1, y: 2 });
let b = Box.new(FlatPoint { x: 1, y: 2 });
```

The `Shape` record holds the point inside the one `new` its literal becomes, `List`'s own code calls `Alloc` to grow, and `Box` is a library type whose `new` is an ordinary call.

**A trait object takes a pointer, never a flat value.** The coercion to a trait object is inserted by the checker, after metaprocessing, so it cannot be what allocates. It only pairs a pointer with a table, which a plain value already is; a flat value has to be put behind one first:

```cronyx
trait Speaker { fn speak(self): unit; }
flat type Azalea { petals: int }
impl Speaker for Azalea { fn speak(self) { print("..."); } }

let a = Azalea { petals: 5 };
var s: Speaker = Box.new(a);
var t: Speaker = &a;
```

`Box.new(a)` allocates where it is written; `&a` allocates nothing and dangles once `a`'s frame returns. `var s: Speaker = a;` is an error. There is no `box` keyword: `Box` is a type a program names, and a recursive flat type uses the same pointers, `Box<Node>` or `Option<&Node>`.

## `new` (draft)

This is a draft and may change.

```cronyx
fn new<T>(fields: T.fields): <Alloc> T {
    match create<T.fields>() {
        Option.Some(p) => {
            p.* = fields;
            ptr_cast(p)
        }
        Option.None => out_of_memory(),
    }
}
```

- `create<T.fields>()` is the typed wrapper over `Alloc.alloc` ([Pointers and Permissions](Pointers%20and%20Permissions.md#allocation)), giving an `Option<&mut T.fields>`.
- `ptr_cast(p)` costs nothing: a plain `Point` is the pointer to its record, a `mut Point` is the `&mut`, and a read-only `Point` is the `&`, so deep `mut` already gives plain types their permissions.
- Out of memory aborts, as Java's `OutOfMemoryError` does; a literal cannot return an `Option`. Code that wants to handle it calls `create` itself.
- `new` does not record which allocator served it. Freeing is the handler's business: an arena frees everything when its `run` ends, and `__root` never frees.

**Open: one generic `new`, or one per type.** The generic version needs `T.fields`, a type-level projection from a plain type to its record, and a bound saying `T` is plain. The alternative is that a `type` declaration generates its own constructor, which needs neither:

```cronyx
fn Point.new(fields: Point.fields): <Alloc> Point {
    match create<Point.fields>() {
        Option.Some(p) => { p.* = fields; ptr_cast(p) }
        Option.None => out_of_memory(),
    }
}
```
### Example List
```
type List<T, A: Alloc> {
	fn add(item: T) {
		// probably done with a backing array but add sometimes allocs new memory
		var pt = alloc<T>(); //whatever this looks like 
	}
}
```
Note: alloc() is used like an effect but its statically typed to the List. The reason is because there might be stateful allocators like arena where you actually need the reference to the allocator. So the example under arena allocation needs to look something like:

```
type List<SomeType, ArenaAllocator> {
	var arenaAllocator: ArenaAllocator;
	
	fn add(item: T) {
		var pt = arenaAllocator.alloc<SomeType>();
	}
}
```

Where arenaAllocator is actually added as a reference onto the type itself.

HOWEVER - if you use a stateless allocator it becomes something just like:
```
type List<SomeType, GeneralAllocator> {
	fn add(item: T) {
		var pt = generalAlloc<SomeType>();
	}
}
```
Since the general allocator is stateless.

### One definition for both

The two `List`s above are one. A structure always holds its allocator in a field, and a stateless allocator is an empty `flat type`, so the field takes no bytes:

```cronyx
trait Alloc {
    fn alloc(self, len: int, align: int): Option<&[*]mut byte>;
    fn free(self, block: &[*]mut byte, len: int, align: int): unit;
}

flat type General {}
type Arena { buf: &[*]mut byte, cap: int, used: int }

type List<T, Al: Alloc> {
    items: &[*]mut T, len: int, cap: int,
    alloc: Al,
    fn push(self: mut List<T, Al>, item: T) { let block = self.alloc.alloc(...); ... }
}
```

In the instance the walk emits for `List<int, General>`, `alloc` is zero bytes and `self.alloc.alloc(...)` is a direct call, the `generalAlloc` above. In `List<int, &mut Arena>` it is the pointer to the arena, the `arenaAllocator` field above. Zig gets the same choice only by splitting `ArrayList` from `ArrayListUnmanaged`, and pays an indirect call through its `Allocator` even when the allocator has no state.

### An effect operation is a trait method with the receiver left out

`Alloc` is a trait, and a handler of it is a value of a type implementing it. Calling the operation `alloc(...)` calls the method on the handler in scope; a structure holds its handler in a field and calls the method on that:

```cronyx
trait Alloc {
    fn alloc(self, len: int, align: int): Option<&[*]mut byte>;
    fn free(self, block: &[*]mut byte, len: int, align: int): unit;

    fn create<T>(self): Option<&mut T> { ... self.alloc(sizeof(T), alignof(T)) ... }
}

fn origin(): <Alloc> Point {
    let p = create<Point.fields>();
    ...
}

type List<T, Al: Alloc> {
    items: &[*]mut T, len: int, cap: int,
    alloc: Al,

    fn push(self: mut List<T, Al>, item: T) {
        let block = self.alloc.alloc(...);
        ...
    }
}
```

`create`, `destroy` and the other typed helpers are provided methods of the trait, written once: `create<T>()` in an `<Alloc>` function and `self.alloc.create<T>()` in a structure are the same code with a different receiver. `push` performs no effect, so its row has no `Alloc`, which is true — the caller's allocator plays no part in it.

The effect means whoever is in scope; the field means the one the structure was made with, and nothing turns one into the other. Wrapping each method's body in a `run` handled by `self.alloc` was the alternative, and it costs a `run` per method and a silent fall back to the caller's allocator in any method that leaves it out. The price is that a helper written as an `<Alloc>` function cannot be reused inside a structure as it is: it becomes a method of the trait, or takes the allocator as a parameter.

This will also apply to funcitons. Stateful allocators (or more generally effects), need to thread their params through the function, kind of like how zig just passes an Alloc pointer everywhere. But stateless allocators simply can just statically inline the appropriate function call. 

# How does an `<Alloc>` function build a List?

The doc says the allocator lives in a field, List<T, Al: Alloc>, and that "nothing turns one into the other." But the flat-types section writes this:

```cx
let mut ps: mut List<FlatPoint> = [];
ps.push(FlatPoint { x: 1, y: 2 });
```
List has only one type argument there, and [] gives no allocator. Inside an effectful function the gap gets wider:
```cx
fn names(): <Alloc> List<String, ???> {
    let mut xs = [];        // which value goes in xs.alloc?
    xs.push("a");
    xs
}
```

