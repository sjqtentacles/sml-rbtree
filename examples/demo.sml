(* demo.sml - persistent red-black map and set walkthrough. Deterministic:
   identical output on every run and under both compilers. *)

structure M = Rbtree
structure S = Rbtree.Set

val ic = Int.compare
val sc = String.compare

fun intList xs = "[" ^ String.concatWith "," (List.map Int.toString xs) ^ "]"
fun strList xs = "[" ^ String.concatWith "," xs ^ "]"

(* int-keyed map from a scrambled insertion order *)
val () = print "Int map, inserting keys 5,3,8,1,9,2,7 (value = key*10):\n"
val m = M.fromList ic (List.map (fn k => (k, k * 10)) [5,3,8,1,9,2,7])
val () = print ("  keys (sorted)   = " ^ intList (M.keys m) ^ "\n")
val () = print ("  values          = " ^ intList (M.values m) ^ "\n")
val () = print ("  find 8          = " ^ Int.toString (valOf (M.find ic m 8)) ^ "\n")
val () = print ("  member 4        = " ^ Bool.toString (M.member ic m 4) ^ "\n")
val m' = M.remove ic m 8
val () = print ("  remove 8; keys  = " ^ intList (M.keys m') ^ "\n")
val () = print ("  original kept   = " ^ intList (M.keys m) ^ "\n")

val () = print "\nString-keyed dictionary (word -> length), 'apple' inserted twice:\n"
val dict = M.fromList sc (List.map (fn w => (w, String.size w))
             ["pear","apple","fig","banana","cherry","apple"])
val () = print ("  size            = " ^ Int.toString (M.size dict) ^ "\n")
val () = print ("  keys (sorted)   = " ^ strList (M.keys dict) ^ "\n")
val () = print ("  lengths         = " ^ intList (M.values dict) ^ "\n")

val () = print "\nInt set from [3,1,4,1,5,9,2,6,5,3,5]:\n"
val s = S.fromList ic [3,1,4,1,5,9,2,6,5,3,5]
val () = print ("  elements        = " ^ intList (S.toList s) ^ "\n")
val () = print ("  size            = " ^ Int.toString (S.size s) ^ "\n")
val () = print ("  member 9 / 7    = " ^ Bool.toString (S.member ic s 9)
                ^ " / " ^ Bool.toString (S.member ic s 7) ^ "\n")
