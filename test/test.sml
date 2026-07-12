(* Tests for sml-rbtree: persistent red-black maps and sets.

   Reference behaviour is cross-checked against plain sorted lists: a tree built
   from a scrambled permutation of 1..100 must enumerate in ascending order,
   lookups must agree with membership in the source list, and deletions must
   preserve both ordering and size. *)

structure Tests =
struct
  open Harness

  structure M = Rbtree
  structure S = Rbtree.Set

  val ic = Int.compare
  val sc = String.compare

  (* deterministic permutation of 1..100: i |-> (i*37 mod 101), a bijection
     on {1..100} because 37 is coprime to the prime 101. *)
  val perm = List.tabulate (100, fn i => ((i + 1) * 37) mod 101)
  val sorted100 = List.tabulate (100, fn i => i + 1)

  fun isSorted ic xs =
    case xs of
        [] => true
      | [_] => true
      | a :: (rest as b :: _) => (ic (a, b) = LESS) andalso isSorted ic rest

  fun runAll () =
    let
      val () = section "Map: empty"
      val e : (int, int) M.map = M.empty
      val () = checkBool "isEmpty empty" (true, M.isEmpty e)
      val () = checkInt "size empty" (0, M.size e)
      val () = checkBool "find in empty" (false, Option.isSome (M.find ic e 5))
      val () = checkIntList "toList empty" ([], M.keys e)

      val () = section "Map: small insert / find / overwrite"
      val m0 = M.insert ic e 2 20
      val m1 = M.insert ic m0 1 10
      val m2 = M.insert ic m1 3 30
      val () = checkInt "size 3" (3, M.size m2)
      val () = checkBool "isEmpty false" (false, M.isEmpty m2)
      val () = checkIntList "keys ascending" ([1,2,3], M.keys m2)
      val () = checkIntList "values by key" ([10,20,30], M.values m2)
      val () = checkInt "find 1" (10, valOf (M.find ic m2 1))
      val () = checkInt "find 3" (30, valOf (M.find ic m2 3))
      val () = checkBool "find absent" (false, Option.isSome (M.find ic m2 9))
      val () = checkBool "member 2" (true, M.member ic m2 2)
      val () = checkBool "member 9" (false, M.member ic m2 9)
      val m2b = M.insert ic m2 2 222
      val () = checkInt "overwrite value" (222, valOf (M.find ic m2b 2))
      val () = checkInt "overwrite keeps size" (3, M.size m2b)
      val () = checkInt "persistent: original kept" (20, valOf (M.find ic m2 2))

      val () = section "Map: bulk insert (scrambled 1..100)"
      val big = M.fromList ic (List.map (fn k => (k, k * k)) perm)
      val () = checkInt "size 100" (100, M.size big)
      val () = checkIntList "keys sorted 1..100" (sorted100, M.keys big)
      val () = checkBool "keys strictly ascending" (true, isSorted ic (M.keys big))
      val () = checkBool "values follow keys (squares)"
                 (true, M.values big = List.map (fn k => k * k) sorted100)
      val () = checkBool "all present" (true, List.all (fn k => M.member ic big k) sorted100)
      val () = checkBool "find value k*k" (true, List.all (fn k => M.find ic big k = SOME (k*k)) sorted100)
      val () = checkBool "absent below" (false, M.member ic big 0)
      val () = checkBool "absent above" (false, M.member ic big 101)

      val () = section "Map: remove (persistence, ordering, size)"
      val odds = List.filter (fn k => k mod 2 = 1) sorted100
      val evens = List.filter (fn k => k mod 2 = 0) sorted100
      val noOdds = List.foldl (fn (k, t) => M.remove ic t k) big odds
      val () = checkInt "size after removing 50 odds" (50, M.size noOdds)
      val () = checkIntList "remaining are evens, sorted" (evens, M.keys noOdds)
      val () = checkBool "removed odds absent" (true, List.all (fn k => not (M.member ic noOdds k)) odds)
      val () = checkBool "evens still present" (true, List.all (fn k => M.member ic noOdds k) evens)
      val () = checkInt "original tree unchanged after removes" (100, M.size big)
      val () = checkBool "remove absent is no-op" (true,
                 M.keys (M.remove ic noOdds 7) = M.keys noOdds)

      val () = section "Map: remove everything"
      val drained = List.foldl (fn (k, t) => M.remove ic t k) big perm
      val () = checkBool "drained isEmpty" (true, M.isEmpty drained)
      val () = checkInt "drained size 0" (0, M.size drained)
      val () = checkIntList "drained toList empty" ([], M.keys drained)

      val () = section "Map: interleaved insert/remove keeps order"
      val step1 = M.fromList ic (List.map (fn k => (k, k)) [5,3,8,1,9,2,7,4,6,0])
      val step2 = M.remove ic step1 3
      val step3 = M.remove ic step2 8
      val step4 = M.insert ic step3 10 100
      val step5 = M.remove ic step4 0
      val () = checkIntList "interleaved keys sorted" ([1,2,4,5,6,7,9,10], M.keys step5)
      val () = checkBool "interleaved sorted invariant" (true, isSorted ic (M.keys step5))
      val () = checkInt "interleaved size" (8, M.size step5)

      val () = section "Map: string-keyed dictionary"
      val words = ["pear","apple","fig","banana","cherry","date","apple"]
      val dict = M.fromList sc (List.map (fn w => (w, String.size w)) words)
      val () = checkInt "dict size (apple deduped)" (6, M.size dict)
      val () = checkStringList "dict keys sorted"
                 (["apple","banana","cherry","date","fig","pear"], M.keys dict)
      val () = checkInt "dict apple len" (5, valOf (M.find sc dict "apple"))
      val () = checkInt "dict fig len" (3, valOf (M.find sc dict "fig"))
      val () = checkBool "dict missing word" (false, M.member sc dict "grape")
      val dict2 = M.remove sc dict "banana"
      val () = checkStringList "dict after remove banana"
                 (["apple","cherry","date","fig","pear"], M.keys dict2)

      val () = section "Set: basics and dedup"
      val s0 = S.fromList ic [3,1,4,1,5,9,2,6,5,3,5]
      val () = checkBool "set isEmpty false" (false, S.isEmpty s0)
      val () = checkInt "set size deduped" (7, S.size s0)
      val () = checkIntList "set toList sorted unique" ([1,2,3,4,5,6,9], S.toList s0)
      val () = checkBool "set member 9" (true, S.member ic s0 9)
      val () = checkBool "set member 7" (false, S.member ic s0 7)
      val s1 = S.insert ic s0 7
      val () = checkIntList "set after insert 7" ([1,2,3,4,5,6,7,9], S.toList s1)
      val () = checkInt "set insert dup no growth" (7, S.size (S.insert ic s0 4))
      val s2 = S.remove ic s1 1
      val () = checkIntList "set after remove 1" ([2,3,4,5,6,7,9], S.toList s2)
      val () = checkBool "set empty" (true, S.isEmpty S.empty)

      val () = section "Set: large round trip"
      val sbig = S.fromList ic perm
      val () = checkInt "set size 100" (100, S.size sbig)
      val () = checkIntList "set sorted 1..100" (sorted100, S.toList sbig)
      val () = checkBool "set all members" (true, List.all (fn k => S.member ic sbig k) sorted100)

      val () = section "properties (sml-check)"

      val smallInt = Check.choose (~500, 500)
      val genPair = Check.tuple2 (smallInt, smallInt)
      val genList = Check.listOf genPair

      fun showPair (k, v) = "(" ^ Int.toString k ^ "," ^ Int.toString v ^ ")"
      fun showPairList xs = "[" ^ String.concatWith "," (List.map showPair xs) ^ "]"
      fun showIntList xs = "[" ^ String.concatWith "," (List.map Int.toString xs) ^ "]"

      fun dedupKeys ks =
        List.foldr
          (fn (k, acc) => if List.exists (fn k' => k' = k) acc then acc else k :: acc)
          [] ks

      (* insert-then-find returns the inserted value. *)
      val () =
        Harness.check "prop: insert-then-find returns the inserted value"
          (case Check.quickCheck
                  (Check.forAll
                     (Check.tuple3 (genList, smallInt, smallInt))
                     (fn (xs, k, v) => showPairList xs ^ " k=" ^ Int.toString k
                                        ^ " v=" ^ Int.toString v)
                     (fn (xs, k, v) =>
                        let val t = M.fromList ic xs
                            val t' = M.insert ic t k v
                        in M.find ic t' k = SOME v end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* remove-then-find returns NONE, whether or not the key was present. *)
      val () =
        Harness.check "prop: remove-then-find returns NONE"
          (case Check.quickCheck
                  (Check.forAll
                     (Check.tuple2 (genList, smallInt))
                     (fn (xs, k) => showPairList xs ^ " k=" ^ Int.toString k)
                     (fn (xs, k) =>
                        let val t = M.fromList ic xs
                            val t' = M.remove ic t k
                        in M.find ic t' k = NONE end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* keys built from any insert list come back in strictly ascending
         order (the red-black in-order-traversal invariant). *)
      val () =
        Harness.check "prop: keys are strictly ascending"
          (case Check.quickCheck
                  (Check.forAll genList showPairList
                     (fn xs => isSorted ic (M.keys (M.fromList ic xs)))) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* inserting a set of distinct keys yields a map of exactly that size. *)
      val () =
        Harness.check "prop: size after inserting N distinct keys = N"
          (case Check.quickCheck
                  (Check.forAll (Check.listOf smallInt) showIntList
                     (fn ks =>
                        let val distinct = dedupKeys ks
                            val t = M.fromList ic (List.map (fn k => (k, k)) distinct)
                        in M.size t = List.length distinct end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* re-inserting the same key with a different value overwrites in
         place: the size doesn't grow and the new value wins. *)
      val () =
        Harness.check "prop: insert on an existing key overwrites, not duplicates"
          (case Check.quickCheck
                  (Check.forAll
                     (Check.tuple2 (genList, Check.tuple3 (smallInt, smallInt, smallInt)))
                     (fn (xs, (k, v1, v2)) =>
                        showPairList xs ^ " k=" ^ Int.toString k
                        ^ " v1=" ^ Int.toString v1 ^ " v2=" ^ Int.toString v2)
                     (fn (xs, (k, v1, v2)) =>
                        let val t = M.fromList ic xs
                            val t1 = M.insert ic t k v1
                            val t2 = M.insert ic t1 k v2
                        in M.find ic t2 k = SOME v2
                           andalso M.size t2 = M.size t1
                        end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* remove then reinsert round-trips to the new value. *)
      val () =
        Harness.check "prop: remove-then-reinsert round-trips"
          (case Check.quickCheck
                  (Check.forAll
                     (Check.tuple3 (genList, smallInt, smallInt))
                     (fn (xs, k, v) => showPairList xs ^ " k=" ^ Int.toString k
                                        ^ " v=" ^ Int.toString v)
                     (fn (xs, k, v) =>
                        let val t = M.fromList ic xs
                            val t1 = M.remove ic t k
                            val t2 = M.insert ic t1 k v
                        in M.find ic t2 k = SOME v end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)

      (* Set.toList is always sorted and duplicate-free, and matches the
         de-duplicated input list. *)
      val () =
        Harness.check "prop: Set.fromList toList is sorted, deduped, and complete"
          (case Check.quickCheck
                  (Check.forAll (Check.listOf smallInt) showIntList
                     (fn ks =>
                        let val s = S.fromList ic ks
                            val distinctSorted =
                              let
                                fun ins x [] = [x]
                                  | ins x (y :: ys) =
                                      if x = y then y :: ys
                                      else if ic (x, y) = LESS then x :: y :: ys
                                      else y :: ins x ys
                              in List.foldl (fn (k, acc) => ins k acc) [] ks end
                        in S.toList s = distinctSorted end)) of
               Check.Passed _ => true
             | Check.Failed _ => false)
    in
      Harness.run ()
    end

  val run = runAll
end
