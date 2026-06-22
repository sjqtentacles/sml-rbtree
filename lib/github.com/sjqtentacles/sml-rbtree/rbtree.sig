(* rbtree.sig

   Persistent functional maps and sets backed by red-black trees, in pure
   Standard ML.

   Keys are polymorphic: every operation that needs to compare keys takes an
   explicit comparison `cmp : 'k * 'k -> order`. The same `cmp` must be used
   for the lifetime of a tree (mixing comparisons gives unspecified results,
   just like a hand-rolled binary search tree). Maps and sets are *persistent*:
   every `insert`/`remove` returns a new tree and never mutates its argument,
   so old versions remain valid. No FFI, threads, clock or randomness: the same
   inputs always produce the same outputs under MLton and Poly/ML.

   Insertion uses Okasaki's red-black `balance`; deletion uses the functional
   double-black / negative-black rebalancing of Germane & Might, so the tree
   stays balanced (and ordering is preserved) across arbitrary delete sequences. *)

signature RBTREE =
sig
  (* ---- ordered map from 'k to 'v ---- *)
  type ('k, 'v) map

  val empty    : ('k, 'v) map
  val isEmpty  : ('k, 'v) map -> bool
  val size     : ('k, 'v) map -> int

  (* insert k|->v; an existing binding for k is overwritten. *)
  val insert   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> 'v -> ('k, 'v) map
  val find     : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> 'v option
  val member   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> bool
  (* remove k; a no-op if k is absent. *)
  val remove   : ('k * 'k -> order) -> ('k, 'v) map -> 'k -> ('k, 'v) map

  val fromList : ('k * 'k -> order) -> ('k * 'v) list -> ('k, 'v) map
  val toList   : ('k, 'v) map -> ('k * 'v) list     (* ascending by key *)
  val keys     : ('k, 'v) map -> 'k list            (* ascending *)
  val values   : ('k, 'v) map -> 'v list            (* by ascending key *)

  (* ---- ordered set, modelled as a map to unit ---- *)
  structure Set :
  sig
    type 'k set

    val empty    : 'k set
    val isEmpty  : 'k set -> bool
    val size     : 'k set -> int

    val insert   : ('k * 'k -> order) -> 'k set -> 'k -> 'k set
    val member   : ('k * 'k -> order) -> 'k set -> 'k -> bool
    val remove   : ('k * 'k -> order) -> 'k set -> 'k -> 'k set

    val fromList : ('k * 'k -> order) -> 'k list -> 'k set
    val toList   : 'k set -> 'k list                 (* ascending, deduplicated *)
  end
end
