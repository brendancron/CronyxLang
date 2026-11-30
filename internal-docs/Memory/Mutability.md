# Mutability: open decision

Read-only by default is being built (stage 2 of [References](../References.md)), and it has run into a rule about processed code. This note lays out the conflict so it can be decided. Stage 2 is paused until it is.

## The conflict

Three rules have been chosen, and they can't all hold:

1. **All processed Cronyx is valid Cronyx**, meaning the same thing. `--dump-code` output compiles again as source.
2. **`mut` isn't in the processed code.** It is meaningful only during metaprocessing, is stripped as a cleanup step at prune, and may later graduate to an annotation.
3. **Read-only is the default** (the Rust model), so `mut` *grants* permission to write.

Stripping something that grants a permission turns legal writes into illegal ones:

```cronyx
// source
var mut c = Counter { n: 0 };
c.n = 1;

// processed, mut stripped
var c = Counter { n: 0 };
c.n = 1;                      // invalid: c is read-only by default
```

The second program isn't the first one with a detail removed. Under the language's own rules it's a different program, and an invalid one, which breaks rule 1.

The general point: **an annotation can only be stripped safely if it restricts.** Removing a restriction leaves a program that is valid and behaves the same, because the restriction was only checked, never relied on. Removing a grant breaks the program.

## What building it showed

The checker is mostly built, and the fixture migration is about half done. One finding bears on the decision.

With plain types shared, read-only by default needs `mut` to travel with every plain value, or copying a value out of a read-only path makes it writable:

```cronyx
fn peek(s: &Slot) {
    var a = s.acct;           // a plain value: the same Account as s.acct
    a.balance = 0;            // has to be an error
}
```

Enforced strictly, that also has to cover a value being *stored*. Putting a read-only value into a fresh record or a list would otherwise let it come back out writable:

```cronyx
fn launder(a: Account): mut Account {
    var mut box = Holder { acct: a };   // a is read-only
    return box.acct;                    // comes back writable
}
```

The strict rule made ordinary code impossible to write: building a tree out of existing nodes, or filtering one list into another. So the implementation lets a fresh literal or collection accept read-only values, and that reopens the hole above. Closing it properly needs `mut` inside type arguments (`List<mut T>`), which was ruled out.

## Options

### A. Keep the read-only default; `mut` stays in the processed code

Drops rule 2. `mut` is part of the core language and the processed code carries it, so a dump compiles again as written. It can still graduate to an annotation later, but that annotation also stays in the processed code.

```cronyx
fn total(xs: &List<Counter>): Int { ... }   // read-only by default
fn bump(c: &mut Counter) { c.n = c.n + 1; }
var mut c = Counter { n: 0 };
```

- Rust's model, as decided so far. Signatures promise "won't write" by default.
- The laundering hole stays open, or needs `mut` in type arguments to close.
- The migration is the large one already half done: `var mut` on every local that is written or reassigned.

### B. Writable by default; read-only is an annotation, stripped at prune

Drops rule 3. A value is writable unless it is marked read-only, and that marker is what metaprocessing checks and strips. Stripping a restriction leaves a valid program that does the same thing, so rules 1 and 2 both hold.

```cronyx
fn total(xs: &readonly List<Counter>): Int { ... }   // promises not to write
fn bump(c: &Counter) { c.n = c.n + 1; }               // writable by default
var c = Counter { n: 0 };
c.n = 1;                                              // no marker needed
```

- It fits "only meaningful during metaprocessing" and "graduate it to an annotation": the annotation is a restriction a metaprocessing pass checks, which processed code never needs.
- There is no laundering problem. A read-only marker restricts only the reference it is written on, as C's `const` does.
- It reverses three decisions: the read-only default, `&T` versus `&mut T` (it becomes `&readonly T` versus `&T`), and explicit `var mut`.
- A signature promises "won't write" only where someone wrote the marker.
- The migration is small: existing code is already written as if everything were writable.
- The spelling is open: `readonly T`, `const T`, `@readonly`, or something else.

### C. Processed code is compiled with the `mut` check off

Weakens rule 1: the same text would mean one thing as source and another as processed code. Already ruled out.

## State of the build

- **Stage 1 (references):** built and passing on branch `references`.
- **Stage 2 (read-only by default):** paused. The checker is mostly built. The migration is about half done: around 46 stdlib files and 131 fixtures partly converted, and the suite doesn't pass. Under A it continues. Under B most of it is reverted and the checker is turned around to check the read-only marker instead.
- **Folded into stage 2, and kept either way:** the `Slice` trait, `match` binding references through a `&`/`&mut`, and `r.* += v` evaluating `r` once.
- **Queued after stage 2, and kept either way:** the run-time dangling-reference check.
