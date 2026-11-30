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
## Flat Types
I want to start this plan with flat types since those are the simplest types to calculate. Their sizes are known at compile time making things fast to compute.
```cx
flat type Point {
	a: Int,
	b: Int,
}
```