(* rbtree.sml - persistent red-black maps/sets.

   Insertion: Okasaki, "Red-Black Trees in a Functional Setting".
   Deletion : Germane & Might, "Deletion: The curse of the red-black tree",
              using double-black (BB) and negative-black (NB) colours plus a
              double-black empty leaf (EE) that is bubbled up and discharged. *)

structure Rbtree :> RBTREE =
struct

  datatype color = R | B | BB | NB
  datatype ('k, 'v) tree =
      E                                            (* black empty leaf *)
    | EE                                           (* double-black empty leaf *)
    | T of color * ('k, 'v) tree * ('k * 'v) * ('k, 'v) tree

  type ('k, 'v) map = ('k, 'v) tree

  val empty = E
  fun isEmpty E = true | isEmpty _ = false

  fun size E = 0
    | size EE = 0
    | size (T (_, l, _, r)) = 1 + size l + size r

  (* ---- colour arithmetic for deletion ---- *)
  fun redden (T (_, a, x, b)) = T (R, a, x, b)
    | redden t = t

  fun isDoubleBlack EE = true
    | isDoubleBlack (T (BB, _, _, _)) = true
    | isDoubleBlack _ = false

  fun blacker R = B
    | blacker B = BB
    | blacker NB = R
    | blacker BB = BB

  fun redderT E = E
    | redderT EE = E
    | redderT (T (R, a, x, b))  = T (NB, a, x, b)
    | redderT (T (B, a, x, b))  = T (R, a, x, b)
    | redderT (T (BB, a, x, b)) = T (B, a, x, b)
    | redderT (T (NB, a, x, b)) = T (NB, a, x, b)

  (* Okasaki balance, extended with double-black and negative-black cases. *)
  fun balance (B, T (R, T (R, a, x, b), y, c), z, d) = T (R, T (B, a, x, b), y, T (B, c, z, d))
    | balance (B, T (R, a, x, T (R, b, y, c)), z, d) = T (R, T (B, a, x, b), y, T (B, c, z, d))
    | balance (B, a, x, T (R, T (R, b, y, c), z, d)) = T (R, T (B, a, x, b), y, T (B, c, z, d))
    | balance (B, a, x, T (R, b, y, T (R, c, z, d))) = T (R, T (B, a, x, b), y, T (B, c, z, d))
    (* double black collapsing to black *)
    | balance (BB, T (R, T (R, a, x, b), y, c), z, d) = T (B, T (B, a, x, b), y, T (B, c, z, d))
    | balance (BB, T (R, a, x, T (R, b, y, c)), z, d) = T (B, T (B, a, x, b), y, T (B, c, z, d))
    | balance (BB, a, x, T (R, T (R, b, y, c), z, d)) = T (B, T (B, a, x, b), y, T (B, c, z, d))
    | balance (BB, a, x, T (R, b, y, T (R, c, z, d))) = T (B, T (B, a, x, b), y, T (B, c, z, d))
    (* negative-black rotations: discharge an NB sibling *)
    | balance (BB, a, x, T (NB, T (B, b, y, c), z, (d as T (B, _, _, _)))) =
        T (B, T (B, a, x, b), y, balance (B, c, z, redden d))
    | balance (BB, T (NB, (a as T (B, _, _, _)), x, T (B, b, y, c)), z, d) =
        T (B, balance (B, redden a, x, b), y, T (B, c, z, d))
    | balance (color, a, x, b) = T (color, a, x, b)

  fun blacken E = E
    | blacken EE = E
    | blacken (T (_, l, x, r)) = T (B, l, x, r)

  (* ---- lookup ---- *)
  fun find cmp t k =
    let
      fun go E = NONE
        | go EE = NONE
        | go (T (_, l, (k', v), r)) =
            (case cmp (k, k') of
                 LESS => go l
               | GREATER => go r
               | EQUAL => SOME v)
    in go t end

  fun member cmp t k = Option.isSome (find cmp t k)

  (* ---- insertion (Okasaki) ---- *)
  fun insert cmp t k v =
    let
      fun ins E = T (R, E, (k, v), E)
        | ins EE = EE
        | ins (T (c, a, (k', v'), b)) =
            (case cmp (k, k') of
                 LESS => balance (c, ins a, (k', v'), b)
               | GREATER => balance (c, a, (k', v'), ins b)
               | EQUAL => T (c, a, (k, v), b))
    in blacken (ins t) end

  (* ---- deletion (Germane & Might) ---- *)
  fun bubble c l x r =
    if isDoubleBlack l orelse isDoubleBlack r
    then balance (blacker c, redderT l, x, redderT r)
    else balance (c, l, x, r)

  fun maxElem (T (_, _, x, E)) = x
    | maxElem (T (_, _, _, r)) = maxElem r
    | maxElem _ = raise Fail "rbtree: maxElem of empty"

  fun removeNode (T (R, E, _, E)) = E
    | removeNode (T (B, E, _, E)) = EE
    | removeNode (T (B, E, _, T (R, a, x, b))) = T (B, a, x, b)
    | removeNode (T (B, T (R, a, x, b), _, E)) = T (B, a, x, b)
    | removeNode (T (c, l, _, r)) =
        let val m = maxElem l in bubble c (removeMax l) m r end
    | removeNode _ = raise Fail "rbtree: removeNode"

  and removeMax (t as T (_, _, _, E)) = removeNode t
    | removeMax (T (c, l, x, r)) = bubble c l x (removeMax r)
    | removeMax _ = raise Fail "rbtree: removeMax of empty"

  fun remove cmp t k =
    let
      fun del E = E
        | del EE = EE
        | del (node as T (c, l, (k', v), r)) =
            (case cmp (k, k') of
                 LESS => bubble c (del l) (k', v) r
               | GREATER => bubble c l (k', v) (del r)
               | EQUAL => removeNode node)
    in blacken (del t) end

  (* ---- conversions ---- *)
  fun toList t =
    let
      fun go (E, acc) = acc
        | go (EE, acc) = acc
        | go (T (_, l, x, r), acc) = go (l, x :: go (r, acc))
    in go (t, []) end

  fun keys t = List.map #1 (toList t)
  fun values t = List.map #2 (toList t)

  fun fromList cmp xs =
    List.foldl (fn ((k, v), t) => insert cmp t k v) empty xs

  (* ---- set layer (map to unit) ---- *)
  structure Set =
  struct
    type 'k set = ('k, unit) tree

    val mInsert = insert
    val mMember = member
    val mRemove = remove
    val mSize   = size
    val mKeys   = keys
    val mIsEmpty = isEmpty

    val empty = E
    fun isEmpty s = mIsEmpty s
    fun size s = mSize s

    fun insert cmp s k = mInsert cmp s k ()
    fun member cmp s k = mMember cmp s k
    fun remove cmp s k = mRemove cmp s k

    fun toList s = mKeys s
    fun fromList cmp xs = List.foldl (fn (k, s) => insert cmp s k) empty xs
  end
end
