# sml-rbtree

[![CI](https://github.com/sjqtentacles/sml-rbtree/actions/workflows/ci.yml/badge.svg)](https://github.com/sjqtentacles/sml-rbtree/actions/workflows/ci.yml)

Persistent functional maps and sets backed by red-black trees, in pure Standard
ML — O(log n) `insert`, `find`, and `remove`, with ordered enumeration.

Keys are **polymorphic**: every operation that compares keys takes an explicit
`cmp : 'k * 'k -> order`, so one library serves int keys, string keys, or any
ordered type without functors. Trees are **persistent** (copy-on-write at the
node level): every `insert`/`remove` returns a new tree and never mutates its
argument, so old versions stay valid.

No dependencies, no FFI, no threads, no clock, no randomness: the same inputs
always produce the same outputs under **MLton** and **Poly/ML**.

- **`Rbtree`** — an ordered map: `insert`, `find`, `member`, `remove`,
  `fromList`, `toList`, `keys`, `values` (all ascending by key).
- **`Rbtree.Set`** — an ordered set modelled as a map to unit.

Insertion uses Okasaki's red-black `balance`; deletion uses the functional
double-black / negative-black rebalancing of Germane & Might, so the tree stays
balanced and ordered across arbitrary delete sequences.

## API

```sml
structure Rbtree : sig
  type ('k, 'v) map
  val empty    : ('k, 'v) map
  val isEmpty  : ('k, 'v) map -> bool
  val size     : ('k, 'v) map -> int
  val insert   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> 'v -> ('k, 'v) map
  val find     : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> 'v option
  val member   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> bool
  val remove   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> ('k, 'v) map
  val fromList : ('k * 'k -> order) -> ('k * 'v) list -> ('k, 'v) map
  val toList   : ('k, 'v) map -> ('k * 'v) list   (* ascending by key *)
  val keys     : ('k, 'v) map -> 'k list
  val values   : ('k, 'v) map -> 'v list
  structure Set : sig
    type 'k set
    val empty    : 'k set
    val isEmpty  : 'k set -> bool
    val size     : 'k set -> int
    val insert   : ('k * 'k -> order) -> 'k set -> 'k -> 'k set
    val member   : ('k * 'k -> order) -> 'k set -> 'k -> bool
    val remove   : ('k * 'k -> order) -> 'k set -> 'k -> 'k set
    val fromList : ('k * 'k -> order) -> 'k list -> 'k set
    val toList   : 'k set -> 'k list                (* ascending, deduplicated *)
  end
end
```

The same `cmp` must be used for the lifetime of a tree (mixing comparisons gives
unspecified results, exactly as for a hand-rolled binary search tree).

## Example

```sml
val ic = Int.compare
val m  = Rbtree.fromList ic [(5,50),(3,30),(8,80),(1,10)]
val [1,3,5,8] = Rbtree.keys m              (* ascending *)
val SOME 80   = Rbtree.find ic m 8
val m'        = Rbtree.remove ic m 8       (* persistent: m is unchanged *)
val [1,3,5]   = Rbtree.keys m'

val s = Rbtree.Set.fromList ic [3,1,4,1,5,9,2,6]
val [1,2,3,4,5,6,9] = Rbtree.Set.toList s  (* sorted, deduplicated *)
```

Running [`examples/demo.sml`](examples/demo.sml) with `make example` prints:

```
Int map, inserting keys 5,3,8,1,9,2,7 (value = key*10):
  keys (sorted)   = [1,2,3,5,7,8,9]
  values          = [10,20,30,50,70,80,90]
  find 8          = 80
  member 4        = false
  remove 8; keys  = [1,2,3,5,7,9]
  original kept   = [1,2,3,5,7,8,9]

String-keyed dictionary (word -> length), 'apple' inserted twice:
  size            = 5
  keys (sorted)   = [apple,banana,cherry,fig,pear]
  lengths         = [5,6,6,3,4]

Int set from [3,1,4,1,5,9,2,6,5,3,5]:
  elements        = [1,2,3,4,5,6,9]
  size            = 7
  member 9 / 7    = true / false
```

## Build & test

Requires [MLton](http://mlton.org/) and/or [Poly/ML](https://polyml.org/).

```sh
make test        # build + run the suite under MLton
make test-poly   # run the suite under Poly/ML
make all-tests   # both
make example     # build + run the demo
make clean
```

## Installing with smlpkg

```sh
smlpkg add github.com/sjqtentacles/sml-rbtree
smlpkg sync
```

Reference `lib/github.com/sjqtentacles/sml-rbtree/rbtree.mlb` from your own
`.mlb` (MLton / MLKit), or feed `sources.mlb` to `tools/polybuild` (Poly/ML).

## Layout

```
sml.pkg                                       smlpkg manifest
Makefile                                      MLton + Poly/ML targets
.github/workflows/ci.yml                      CI: MLton + Poly/ML
lib/github.com/sjqtentacles/sml-rbtree/
  rbtree.sig     RBTREE signature
  rbtree.sml     Rbtree map + Set implementation
  sources.mlb    ordered source list
  rbtree.mlb     public basis
examples/
  demo.sml       map + set walkthrough
test/
  harness.sml    shared assertion harness
  test.sml       map/set vectors, scrambled 1..100 (54 checks)
  entry.sml / main.sml
tools/polybuild  Poly/ML build wrapper
```

## Tests

54 deterministic checks. A map is built from a scrambled permutation of
`1..100` (`i |-> i*37 mod 101`) and cross-checked against plain sorted lists:
ascending enumeration, `find`/`member` agreeing with the source set, persistent
`insert`/overwrite, `remove` of every odd then of every key (ordering and size
preserved at each step), interleaved insert/remove, a string-keyed dictionary,
and the `Set` layer (dedup, membership, large round-trip). Run `make all-tests`
to verify identical output under both compilers.

## License

MIT. See [LICENSE](LICENSE).
