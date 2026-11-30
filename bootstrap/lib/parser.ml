type error =
  { span : Source_map.Span.t
  ; message : string
  }

type state =
  { tokens : Token.token array
  ; mutable current : int
  ; mutable errors : error list (* reversed *)
  (* A `{` after a match's scrutinee opens the cases, so brace literals are
     suppressed there. Parenthesise to write one. *)
  ; mutable no_brace : bool
  }

(* The error is recorded before raising. *)
exception Parse_error

let peek s = s.tokens.(s.current)

let peek_at s ahead =
  let at = s.current + ahead in
  if at < Array.length s.tokens then s.tokens.(at) else s.tokens.(Array.length s.tokens - 1)

let previous s = s.tokens.(s.current - 1)
let is_at_end s = (peek s).Token.token_type = Token.Eof

let advance s =
  if not (is_at_end s) then s.current <- s.current + 1;
  previous s

let check s token_type = (not (is_at_end s)) && (peek s).Token.token_type = token_type

let matches s token_types =
  if List.exists (check s) token_types then Some (advance s) else None

let error s (tok : Token.token) message =
  s.errors <- { span = tok.Token.span; message } :: s.errors;
  Parse_error

let consume s token_type message =
  if check s token_type then advance s else raise (error s (peek s) message)

let consume_identifier s message =
  match (peek s).Token.token_type with
  | Token.Identifier name ->
    ignore (advance s);
    name
  | _ -> raise (error s (peek s) message)

(* `sig.Beep`: a declaration named through the module it was written in. The
   parser only records the spelling; `Loader` is what resolves the qualification,
   which is why the same helper serves `derive` and `with`. *)
let rec qualified_name s message =
  let head = consume_identifier s message in
  if check s Token.Dot
  then (
    ignore (advance s);
    head ^ "." ^ qualified_name s message)
  else head

let matches_binop s ops =

  let token_type = (peek s).Token.token_type in
  if List.mem token_type ops
  then (
    match Ast.binop_of_token token_type with
    | Some op ->
      ignore (advance s);
      Some op
    | None -> None)
  else None

(* Panic-mode recovery: skip to what looks like the start of a declaration. *)
let synchronize s =
  ignore (advance s);
  let rec loop () =
    if is_at_end s || (previous s).Token.token_type = Token.Semicolon
    then ()
    else (
      match (peek s).Token.token_type with
      | Token.Fn | Token.Var | Token.For | Token.If | Token.While | Token.Return | Token.Break | Token.Continue -> ()
      | _ ->
        ignore (advance s);
        loop ())
  in
  loop ()

(* [closer] is what a trailing comma may be followed by; without it [item]
   would run again and fail on whatever closes the list. [ends] is a list that
   has no closing token to stand behind, so a comma before it is reported as
   the comma rather than as whatever was expected in the item's place. *)
let rec comma_separated ?closer ?ends s item =
  let first = item s in
  let continues =
    match matches s [ Token.Comma ] with
    | None -> false
    | Some comma ->
      (match closer, ends with
       | Some closer, _ when check s closer -> false
       | _, Some (ends, written) when check s ends ->
         ignore (error s comma (Printf.sprintf "A trailing comma is not allowed before '%s'." written));
         false
       | _ -> true)
  in
  if continues then first :: comma_separated ?closer ?ends s item else [ first ]

(* Neither consumes the closer; every caller has its own message for it. *)
let listed_until s closer item =
  if check s closer then [] else comma_separated ~closer s item

(* ---- type annotations ---- *)

(* The loader resolves the pair; nothing after it sees a dot. *)
let qualified s name =
  if not (check s Token.Dot)
  then name
  else (
    ignore (advance s);
    name ^ "." ^ consume_identifier s "Expected a type name after '.'.")

(* `mut` is a word only where it is followed by what it qualifies, so a
   variable may still be called `mut`. *)
let mut_ahead s =
  match (peek s).Token.token_type, (peek_at s 1).Token.token_type with
  | Token.Identifier "mut", (Token.Identifier _ | Token.Left_paren | Token.Left_brace | Token.Amp | Token.Amp_amp) ->
    true
  | _ -> false

let written_mut s =
  if mut_ahead s
  then (
    ignore (advance s);
    true)
  else false

let rec type_expr s : Ast.type_expr =
  let tok = peek s in
  let sp = Ast.span_of_token tok in
  match tok.Token.token_type with
  | Token.Amp ->
    ignore (advance s);
    let mut = written_mut s in
    Ast.at sp (Ast.Ty_ref (mut, type_expr s))
  | Token.Amp_amp ->
    ignore (advance s);
    let mut = written_mut s in
    Ast.at sp (Ast.Ty_ref (false, Ast.at sp (Ast.Ty_ref (mut, type_expr s))))
  | Token.Identifier "mut" when mut_ahead s ->
    ignore (advance s);
    Ast.at sp (Ast.Ty_mut (type_expr s))
  | Token.Left_brace ->
    ignore (advance s);
    let fields = listed_until s Token.Right_brace typed_field in
    ignore (consume s Token.Right_brace "Expected '}' after record fields.");
    Ast.at sp (Ast.Ty_record fields)
  (* A projection; the loader folds it back if the name is an alias. *)
  | Token.Identifier name ->
    ignore (advance s);
    let head =
      if check s Token.Less
      then (
        ignore (advance s);
        let args = listed_until s Token.Greater type_argument in
        ignore (consume s Token.Greater "Expected '>' after type arguments.");
        Ast.at sp (Ast.Ty_app (name, args)))
      else Ast.at sp (Ast.Ty_name name)
    in
    let rec projected owner =
      if check s Token.Dot
      then (
        ignore (advance s);
        let member = consume_identifier s "Expected an associated type name after '.'." in
        let sp = Source_map.Span.join sp (Ast.span_of_token (previous s)) in
        match owner.Ast.it with
        (* `geom.Box<Int>`: an associated type takes no arguments, so this is a
           type read out of a module. *)
        | Ast.Ty_name namespace when check s Token.Less ->
          ignore (advance s);
          let args = listed_until s Token.Greater type_argument in
          ignore (consume s Token.Greater "Expected '>' after type arguments.");
          Ast.at sp (Ast.Ty_app (namespace ^ "." ^ member, args))
        | _ -> projected (Ast.at sp (Ast.Ty_assoc (owner, member))))
      else owner
    in
    projected head
  | Token.Left_paren ->
    ignore (advance s);
    let items = listed_until s Token.Right_paren spreadable in
    ignore (consume s Token.Right_paren "Expected ')' after type list.");
    if check s Token.Arrow
    then (
      ignore (advance s);
      (* The row comes first, or `<` after the arrow reads as a type argument. *)
      let row = row_annotation s in
      Ast.at sp (Ast.Ty_fn (items, type_expr s, row)))
    else Ast.at sp (Ast.Ty_tuple items)
  | _ -> raise (error s tok "Expected a type.")

(* A pack stands for a parameter list, so it is written where a type is and
   read as however many the pack holds. *)
and spreadable s : Ast.type_expr =
  let sp = Ast.span_of_token (peek s) in
  match matches s [ Token.Dot_dot_dot ] with
  | None -> type_expr s
  | Some _ -> Ast.at sp (Ast.Ty_spread (type_expr s))

(* `Output = T` says what the impl a bound reaches must have bound; anything
   else is an ordinary argument. *)
and type_argument s : Ast.type_expr =
  let tok = peek s in
  match tok.Token.token_type, (peek_at s 1).Token.token_type with
  | Token.Less, _ -> Ast.at (Ast.span_of_token tok) (Ast.Ty_row (row_annotation s))
  | Token.Identifier bound, Token.Equal ->
    let sp = Ast.span_of_token tok in
    ignore (advance s);
    ignore (advance s);
    Ast.at sp (Ast.Ty_bind (bound, type_expr s))
  | _ -> spreadable s

and typed_field s =
  let label = consume_identifier s "Expected a field name." in
  ignore (consume s Token.Colon "Expected ':' after field name.");
  label, type_expr s

and row_annotation s : (string * Ast.type_expr list) list =
  match matches s [ Token.Less ] with
  | None -> []
  | Some _ ->
    let entry s =
      let label = qualified_name s "Expected an effect name." in
      if check s Token.Less
      then (
        ignore (advance s);
        let args = listed_until s Token.Greater type_argument in
        ignore (consume s Token.Greater "Expected '>' after effect arguments.");
        label, args)
      else label, []
    in
    let labels = listed_until s Token.Greater entry in
    ignore (consume s Token.Greater "Expected '>' after effect row.");
    labels

let type_annotation s : Ast.type_expr option =
  match matches s [ Token.Colon ] with
  | Some _ -> Some (type_expr s)
  | None -> None

let static_params s : Ast.static_param list =
  match matches s [ Token.Less ] with
  | None -> []
  | Some _ ->
    let params =
      comma_separated ~closer:Token.Greater s (fun s ->
        let starts = peek s in
        let pack = matches s [ Token.Dot_dot_dot ] <> None in
        let name = consume_identifier s "Expected a static parameter name." in
        ({ Ast.sp_name = name; sp_ty = type_annotation s; sp_pack = pack }, pack, starts))
    in
    let rec check_last = function
      | (_, pack, _) :: (((_, _, after) :: _) as rest) ->
        if pack then ignore (error s after "A type pack must be the last parameter.");
        check_last rest
      | _ -> ()
    in
    check_last params;
    ignore (consume s Token.Greater "Expected '>' after static parameters.");
    List.map (fun (p, _, _) -> p) params

let type_params s : string list =
  List.map (fun (p : Ast.static_param) -> p.Ast.sp_name) (static_params s)

let pack_names (static_params : Ast.static_param list) =
  List.filter_map
    (fun (p : Ast.static_param) -> if p.Ast.sp_pack then Some p.Ast.sp_name else None)
    static_params

let declared_type_params s : Ast.type_param list =
  List.map
    (fun (p : Ast.static_param) ->
      { Ast.tp_name = p.Ast.sp_name; tp_pack = p.Ast.sp_pack; tp_ty = p.Ast.sp_ty })
    (static_params s)

let signature ?(static_params = []) ?(inline = false) s : Ast.signature =
  let returning () =
    let row = if check s Token.Less then Some (row_annotation s) else None in
    { Ast.ret = Some (type_expr s); row; static_params; inline }
  in
  match matches s [ Token.Colon ] with
  | Some _ -> returning ()
  (* The arrow belongs to a function *type*; a declaration says what it returns
     the way every other annotation does. Read it anyway, so the mistake is one
     diagnostic rather than the wreckage of parsing the rest as statements. *)
  | None when check s Token.Arrow ->
    ignore (error s (peek s) "A return type follows ':', not '->'.");
    ignore (advance s);
    returning ()
  | None -> { Ast.ret = None; row = None; static_params; inline }

(* ---- expressions ---- *)

let rec expression s : Ast.expr = assignment s

and assignment s : Ast.expr =
  let left = or_expr s in
  let target op tok =
    let value = assignment s in
    match left.Ast.it, op with
    | `Var name, None -> Ast.at left.Ast.span (`Assign (name, value))
    | `Var name, Some binop -> Ast.at left.Ast.span (`Compound (binop, name, value))
    | `Index (target, i), None ->
      Ast.at left.Ast.span (`Index_assign (target, i, value))
    | `Index (target, i), Some binop ->
      Ast.at left.Ast.span (`Compound_index (binop, target, i, value))
    | `Field (target, label), None ->
      Ast.at left.Ast.span (`Field_assign (target, label, value))
    | `Field (target, label), Some binop ->
      Ast.at left.Ast.span (`Compound_field (binop, target, label, value))
    | `Deref target, None -> Ast.at left.Ast.span (`Deref_assign (target, value))
    | `Deref target, Some binop -> Ast.at left.Ast.span (`Compound_field (binop, target, Ast.deref_label, value))
    | _ ->
      ignore (error s tok "Invalid assignment target.");
      left
  in
  match (peek s).Token.token_type with
  | Token.Equal -> target None (advance s)
  | Token.Plus_equal -> target (Some Ast.Add) (advance s)
  | Token.Minus_equal -> target (Some Ast.Sub) (advance s)
  | Token.Star_equal -> target (Some Ast.Mul) (advance s)
  | Token.Slash_equal -> target (Some Ast.Div) (advance s)
  | Token.Percent_equal -> target (Some Ast.Mod) (advance s)
  | _ -> left

and or_expr s : Ast.expr =
  let rec loop left =
    match matches s [ Token.Pipe_pipe ] with
    | Some _ ->
      let right = and_expr s in
      loop (Ast.at left.Ast.span (`Or (left, right)))
    | None -> left
  in
  loop (and_expr s)

and and_expr s : Ast.expr =
  let rec loop left =
    match matches s [ Token.Amp_amp ] with
    | Some _ ->
      let right = equality s in
      loop (Ast.at left.Ast.span (`And (left, right)))
    | None -> left
  in
  loop (equality s)

and binary_level s ops next : Ast.expr =
  let rec loop left =
    match matches_binop s ops with
    | Some op ->
      let right = next s in
      loop (Ast.at left.Ast.span (`Binop (op, left, right)))
    | None -> left
  in
  loop (next s)

and equality s : Ast.expr =
  binary_level s [ Token.Bang_equal; Token.Equal_equal ] comparison

and comparison s : Ast.expr =
  binary_level
    s
    [ Token.Greater; Token.Greater_equal; Token.Less; Token.Less_equal ]
    bit_or

and bit_or s : Ast.expr = binary_level s [ Token.Pipe ] bit_xor
and bit_xor s : Ast.expr = binary_level s [ Token.Caret ] bit_and
and bit_and s : Ast.expr = binary_level s [ Token.Amp ] shift

(* `<<` and `>>` are two tokens written touching, because `>>` is also the end
   of `List<List<Int>>`, and only the parser knows which it is reading. *)
and shift s : Ast.expr =
  let touching (a : Token.token) (b : Token.token) =
    match Source_map.Span.view a.Token.span, Source_map.Span.view b.Token.span with
    | Source_map.Span.Located a, Source_map.Span.Located b -> a.line = b.line && b.col = a.col + 1
    | _ -> false
  in
  let doubled kind =
    let a = peek s and b = peek_at s 1 in
    a.Token.token_type = kind && b.Token.token_type = kind && touching a b
  in
  let rec loop left =
    let op =
      if doubled Token.Less then Some Ast.Shl else if doubled Token.Greater then Some Ast.Shr else None
    in
    match op with
    | Some op ->
      ignore (advance s);
      ignore (advance s);
      let right = term s in
      loop (Ast.at left.Ast.span (`Binop (op, left, right)))
    | None -> left
  in
  loop (term s)

and term s : Ast.expr = binary_level s [ Token.Minus; Token.Plus ] factor
and factor s : Ast.expr = binary_level s [ Token.Slash; Token.Star; Token.Percent ] unary

and unary s : Ast.expr =
  match (peek s).Token.token_type with
  | Token.Amp ->
    let tok = advance s in
    let mut = written_mut s in
    Ast.at (Ast.span_of_token tok) (`Ref (mut, unary s))
  | Token.Amp_amp ->
    let tok = advance s in
    let sp = Ast.span_of_token tok in
    let mut = written_mut s in
    Ast.at sp (`Ref (false, Ast.at sp (`Ref (mut, unary s))))
  | _ ->
  match Ast.unop_of_token (peek s).Token.token_type with
  | Some op ->
    let tok = advance s in
    let right = unary s in
    Ast.at (Ast.span_of_token tok) (`Unop (op, right))
  | None -> postfix s

(* These yield the updated value, so `++x` and `x++` would mean the same thing;
   only the postfix spelling is accepted. *)
and postfix s : Ast.expr =
  let one tok = Ast.at (Ast.span_of_token tok) (`Int 1) in
  let rec loop left =
    let step op tok =
      match left.Ast.it with
      | `Var name -> loop (Ast.at left.Ast.span (`Compound (op, name, one tok)))
      | `Index (target, i) ->
        loop (Ast.at left.Ast.span (`Compound_index (op, target, i, one tok)))
      | `Field (target, label) ->
        loop (Ast.at left.Ast.span (`Compound_field (op, target, label, one tok)))
      | `Deref target -> loop (Ast.at left.Ast.span (`Compound_field (op, target, Ast.deref_label, one tok)))
      | _ ->
        ignore (error s tok "Invalid increment target.");
        left
    in
    match (peek s).Token.token_type with
    | Token.Plus_plus -> step Ast.Add (advance s)
    | Token.Minus_minus -> step Ast.Sub (advance s)
    | _ -> left
  in
  loop (call s)

and call s : Ast.expr =
  let rec loop callee =
    match (peek s).Token.token_type with
    | Token.Left_paren ->
      ignore (advance s);
      loop (finish_call s callee)
    (* `f { it * 2 }` — the parentheses a call would need are what the braces
       stand in for, so there is nothing between the callee and the lambda. *)
    | Token.Left_brace when starts_fields s ->
      ignore (advance s);
      loop (Ast.at callee.Ast.span (`New (type_path s callee, record_fields s)))
    | Token.Left_brace when empty_fields s callee ->
      ignore (advance s);
      ignore (advance s);
      loop (Ast.at callee.Ast.span (`New (type_path s callee, [])))
    | Token.Left_brace when not s.no_brace && callable callee ->
      loop (Ast.at callee.Ast.span (`Call (callee, trailing_lambda s [])))
    | Token.Left_bracket ->
      ignore (advance s);
      let index = index_or_range s in
      ignore (consume s Token.Right_bracket "Expected ']' after index.");
      loop (Ast.at callee.Ast.span (`Index (callee, index)))
    | Token.Less ->
      (match static_arguments s with
       | Some static_args when starts_fields s ->
         ignore (advance s);
         loop
           (Ast.at
              callee.Ast.span
              (`New_generic (type_path s callee, static_args, record_fields s)))
       | Some static_args when check s Token.Left_paren ->
         ignore (advance s);
         loop
           (Ast.at
              callee.Ast.span
              (`Static_call (callee, static_args, arguments s)))
       | Some static_args -> Ast.at callee.Ast.span (`Static_ref (callee, static_args))
       | None -> callee)
    | Token.Dot ->
      ignore (advance s);
      (match (peek s).Token.token_type with
       | Token.Int n ->
         ignore (advance s);
         loop (Ast.at callee.Ast.span (`Tuple_get (callee, n)))
       | Token.Star ->
         ignore (advance s);
         loop (Ast.at callee.Ast.span (`Deref callee))
       | _ ->
         let label =
           match (peek s).Token.token_type with
           | Token.Identifier name -> name
           | _ -> raise (error s (peek s) "Expected a field after '.'.")
         in
         ignore (advance s);
         (match matches s [ Token.Left_paren ] with
          (* Only a variant takes fields after a dot; `T.V(x)` and `T.V` look
             like a call and a field until the checker knows `T`. *)
          | None when starts_fields s ->
            let ty = type_path s callee in
            ignore (advance s);
            loop (Ast.at callee.Ast.span (`New_variant (ty, label, Ast.P_fields (record_fields s))))
          | Some _ ->
            loop
              (Ast.at
                 callee.Ast.span
                 (`Method_call (callee, label, label, trailing_lambda s (arguments s), None)))
          (* `x.m { it }` is the method, not a field holding a function: with
             parentheses there is no field to reach, so braces agree. *)
          | None when check s Token.Left_brace && not s.no_brace ->
            loop
              (Ast.at
                 callee.Ast.span
                 (`Method_call (callee, label, label, trailing_lambda s [], None)))
          | None -> loop (Ast.at callee.Ast.span (`Field (callee, label)))))
    | _ -> callee
  in
  loop (primary s)

(* `{ name:` opens fields and nothing else: a block starts with no such
   statement, and a lambda's parameters end in an arrow. So it needs no
   [no_brace], and `match Point { x: 1 } { … }` reads. *)
and starts_fields s =
  check s Token.Left_brace
  && (match (peek_at s 1).Token.token_type with
      | Token.Identifier _ -> true
      | _ -> false)
  && (peek_at s 2).Token.token_type = Token.Colon

(* `Empty {}` has no `name:` to tell it from a call with an empty block, so a
   capitalized name decides, as it does for every type a program declares. *)
and empty_fields s (callee : Ast.expr) =
  let capitalized name = String.length name > 0 && Char.uppercase_ascii name.[0] = name.[0] && name.[0] <> '_' in
  check s Token.Left_brace
  && (peek_at s 1).Token.token_type = Token.Right_brace
  &&
  match callee.Ast.it with
  | `Var name | `Field ({ Ast.it = `Var _; _ }, name) -> capitalized name
  | _ -> false

and type_path s (callee : Ast.expr) =
  match callee.Ast.it with
  | `Var ty -> ty
  | `Field ({ Ast.it = `Var m; _ }, ty) -> m ^ "." ^ ty
  | _ -> raise (error s (peek s) "Expected a type name before the fields.")

(* `f<Int>(x)` and `a < b > (c)` are the same shape, so this is accepted only
   when a call or fields follow, or what follows ends the expression, which no
   comparison can; position and errors are put back otherwise. *)
and static_arguments ?(operand = false) s : Ast.expr Ast.static_arg list option =
  let start = s.current
  and errors = s.errors in
  let restore () =
    s.current <- start;
    s.errors <- errors;
    None
  in
  match
    ignore (advance s);
    let args =
      comma_separated ~closer:Token.Greater s (fun s ->
        let start = s.current
        and errors = s.errors in
        let as_value () =
          s.current <- start;
          s.errors <- errors;
          (* Below comparison, or the closing '>' reads as an operator. *)
          Ast.St_value (term s)
        in
        match type_expr s with
        | t when check s Token.Comma || check s Token.Greater -> Ast.St_type t
        | _ -> as_value ()
        | exception Parse_error -> as_value ())
    in
    if check s Token.Greater
    then (
      ignore (advance s);
      Some args)
    else None
  with
  | Some args when check s Token.Left_paren || starts_fields s -> Some args
  | Some args when operand && check s Token.Right_paren -> Some args
  | Some args
    when (not operand)
         && List.mem
              (peek s).Token.token_type
              Token.[ Semicolon; Comma; Right_paren; Right_bracket; Right_brace ] -> Some args
  | _ -> restore ()
  | exception Parse_error -> restore ()

(* Assumes the '(' has been consumed; consumes the closing ')'. *)
and arguments s : Ast.expr list =
  let argument s =
    let starts = peek s in
    let sp = Ast.span_of_token starts in
    match matches s [ Token.Dot_dot_dot ] with
    | None -> expression s, false, starts
    | Some _ -> Ast.at sp (`Spread (expression s)), true, starts
  in
  let args = listed_until s Token.Right_paren argument in
  let rec check_last = function
    | (_, spread, _) :: (((_, _, after) :: _) as rest) ->
      if spread then ignore (error s after "A spread must be the last argument.");
      check_last rest
    | _ -> ()
  in
  check_last args;
  ignore (consume s Token.Right_paren "Expected ')' after arguments.");
  List.map (fun (a, _, _) -> a) args

(* Only a name or something already called can take one, so `if x { … }` and a
   record literal keep their braces. *)
and callable (e : Ast.expr) =
  match e.Ast.it with
  | `Var _ | `Call _ | `Method_call _ | `Static_call _ -> true
  | _ -> false

(* `{ x, y -> … }` names the parameters; anything else leaves how many there are
   to the type it is passed to. Read by lookahead, since a body may legitimately
   start with a name. *)
and trailing_params s : Ast.param list option =
  let rec names acc at =
    match (peek_at s at).Token.token_type with
    (* The arrow is what names parameters, so it needs one, and a comma promises
       another. A lambda taking none is written without either. Reaching an arrow
       here means one of the two was broken: nothing has been read yet, or a
       comma was. *)
    | Token.Arrow ->
      ignore
        (error
           s
           (peek_at s at)
           (if acc = []
            then "Expected a parameter name before '->'."
            else "Expected a parameter name after ','."));
      Some (List.rev acc)
    | Token.Identifier name ->
      (match (peek_at s (at + 1)).Token.token_type with
       | Token.Arrow -> Some (List.rev ({ Ast.name; ty = None; implicit = false } :: acc))
       | Token.Comma -> names ({ Ast.name; ty = None; implicit = false } :: acc) (at + 2)
       | _ -> None)
    | _ -> None
  in
  match names [] 0 with
  | None -> None
  | Some params ->
    let rec skip () =
      if (peek s).Token.token_type = Token.Arrow
      then ignore (advance s)
      else (
        ignore (advance s);
        skip ())
    in
    skip ();
    Some params

(* `f(xs) { it * 2 }` — a block after a call is a function value passed last.
   Unnamed parameters stay unresolved here: only the expected type knows whether
   there are none or the one `it` stands for. *)
and trailing_lambda s args : Ast.expr list =
  if not (check s Token.Left_brace && not s.no_brace)
  then args
  else (
    let sp = Ast.span_of_token (peek s) in
    ignore (advance s);
    let params =
      match trailing_params s with
      | Some params -> params
      | None -> [ { Ast.name = "it"; ty = None; implicit = true } ]
    in
    (* An expression filling the braces exactly is the value; anything else
       is a body. Telling them apart takes trying. *)
    let mark = s.current
    and errors = s.errors in
    let restore () =
      s.current <- mark;
      s.errors <- errors;
      block s
    in
    let body =
      match expression s with
      | value when check s Token.Right_brace ->
        ignore (advance s);
        [ { Ast.it = `Return (Some value); span = value.Ast.span; ann = () } ]
      | _ -> restore ()
      | exception Parse_error -> restore ()
    in
    args
    @ [ Ast.at sp (`Lambda (params, { Ast.ret = None; row = None; static_params = []; inline = false }, body)) ])

and finish_call s callee : Ast.expr =
  Ast.at callee.Ast.span (`Call (callee, trailing_lambda s (arguments s)))

(* Assumes the '{' has been consumed; consumes the closing '}'. *)
and record_fields s : (string * Ast.expr) list =
  let field s =
    let label = consume_identifier s "Expected a field name." in
    ignore (consume s Token.Colon "Expected ':' after field name.");
    label, expression s
  in
  let fields = listed_until s Token.Right_brace field in
  ignore (consume s Token.Right_brace "Expected '}' after fields.");
  fields

(* Slicing is indexing by a `Range` rather than an `Int`, and which entry that
   reaches is the type's business. Either bound may be left out. *)
and index_or_range s : Ast.expr =
  let sp = Ast.span_of_token (peek s) in
  let range variant args =
    let payload = if args = [] then Ast.P_none else Ast.P_tuple args in
    Ast.at sp (`New_variant ("core.Range", variant, payload))
  in
  if check s Token.Colon
  then (
    ignore (advance s);
    if check s Token.Right_bracket
    then range "All" []
    else range "To" [ expression s ])
  else (
    let first = expression s in
    if not (check s Token.Colon)
    then first
    else (
      ignore (advance s);
      if check s Token.Right_bracket
      then range "From" [ first ]
      else range "Between" [ first; expression s ]))

and starts_lambda s =
  let depth = ref 0
  and at = ref s.current
  and answer = ref false
  and looking = ref true in
  while !looking do
    (match s.tokens.(!at).Token.token_type with
     | Token.Left_paren -> incr depth
     | Token.Right_paren ->
       decr depth;
       if !depth = 0
       then (
         answer := s.tokens.(!at + 1).Token.token_type = Token.Fat_arrow;
         looking := false)
     | Token.Eof -> looking := false
     | _ -> ());
    incr at
  done;
  !answer

and lambda s sp : Ast.expr =
  ignore (consume s Token.Left_paren "Expected '(' before parameters.");
  let params = parameters s in
  ignore (consume s Token.Fat_arrow "Expected '=>' after parameters.");
  let body =
    if check s Token.Left_brace
    then (
      ignore (advance s);
      block s)
    else (
      let e = expression s in
      [ { Ast.it = `Return (Some e); span = e.Ast.span; ann = () } ])
  in
  Ast.at sp (`Lambda (params, { Ast.ret = None; row = None; static_params = []; inline = false }, body))

and primary s : Ast.expr =
  let tok = peek s in
  let sp = Ast.span_of_token tok in
  match tok.Token.token_type with
  | Token.Int n ->
    ignore (advance s);
    Ast.at sp (`Int n)
  | Token.Float n ->
    ignore (advance s);
    Ast.at sp (`Float n)
  | Token.String str ->
    ignore (advance s);
    Ast.at sp (`Str (Utf8.decode str))
  | Token.Char c ->
    ignore (advance s);
    Ast.at sp (`Char c)
  | Token.True ->
    ignore (advance s);
    Ast.at sp (`Bool true)
  | Token.False ->
    ignore (advance s);
    Ast.at sp (`Bool false)
  | Token.Identifier name ->
    ignore (advance s);
    Ast.at sp (`Var name)
  | Token.Run ->
    ignore (advance s);
    run_expr s sp
  | Token.Match ->
    ignore (advance s);
    let scrutinee, cases = match_cases s in
    Ast.at sp (`Match_expr (scrutinee, cases))
  | Token.Typeof ->
    ignore (advance s);
    ignore (consume s Token.Left_paren "Expected '(' after 'typeof'.");
    let e = expression s in
    ignore (consume s Token.Right_paren "Expected ')' after typeof operand.");
    Ast.at sp (`Typeof e)
  | Token.Declof ->
    ignore (advance s);
    ignore (consume s Token.Left_paren "Expected '(' after 'declof'.");
    let first = peek s in
    let head =
      Ast.at
        (Ast.span_of_token first)
        (`Var (consume_identifier s "Expected the name of a declaration after 'declof('."))
    in
    let rec qualified (e : Ast.expr) =
      if check s Token.Dot
      then (
        ignore (advance s);
        qualified (Ast.at e.Ast.span (`Field (e, consume_identifier s "Expected a name after '.'."))))
      else e
    in
    let operand = qualified head in
    let static_args = if check s Token.Less then static_arguments ~operand:true s else None in
    ignore (consume s Token.Right_paren "Expected ')' after the declof operand.");
    Ast.at sp (`Declof (operand, static_args))
  | Token.Meta ->
    ignore (advance s);
    if not (check s Token.Left_brace)
    then raise (error s (peek s) "A meta block standing as a value is written in braces: meta { … }.");
    ignore (advance s);
    Ast.at sp (`Meta_expr (block s))
  | Token.Code ->
    ignore (advance s);
    (match (peek s).Token.token_type with
     | Token.Left_paren ->
       ignore (advance s);
       let e = expression s in
       ignore (consume s Token.Right_paren "Expected ')' after the captured expression.");
       Ast.at sp (`Code e)
     | Token.Left_brace ->
       ignore (advance s);
       Ast.at sp (`Code_stmts (block s))
     | _ ->
       let at = peek s in
       (match declaration s with
        | Some ({ Ast.it =
                    ( `Fn _ | `Type_decl _ | `Trait_decl _ | `Impl_decl _ | `Type_members _
                    | `Trait_members _ | `Attributed _ | `Import _ | `Global_import _ )
                ; _
                } as d) -> Ast.at sp (`Code_decl d)
        | _ ->
          raise
            (error
               s
               at
               "Expected '(' and an expression, '{' and statements, or a declaration after 'code'.")))
  | Token.Left_brace when not s.no_brace ->
    ignore (advance s);
    Ast.at sp (`Record_lit (record_fields s))
  | Token.Left_bracket ->
    ignore (advance s);
    let items = listed_until s Token.Right_bracket expression in
    ignore (consume s Token.Right_bracket "Expected ']' after collection items.");
    Ast.at sp (`Collection_lit items)
  | Token.Left_paren when starts_lambda s -> lambda s sp
  (* After [starts_lambda], so `() => ...` is still a lambda. *)
  | Token.Left_paren when (peek_at s 1).Token.token_type = Token.Right_paren ->
    ignore (advance s);
    ignore (advance s);
    Ast.at sp `Unit
  | Token.Left_paren ->
    ignore (advance s);
    let saved = s.no_brace in
    s.no_brace <- false;
    let first = expression s in
    s.no_brace <- saved;
    (* A comma is what makes it a tuple; otherwise no node survives the parens. *)
    if check s Token.Comma
    then (
      let rec rest () =
        match matches s [ Token.Comma ] with
        | Some _ when not (check s Token.Right_paren) ->
          let item = expression s in
          item :: rest ()
        | _ -> []
      in
      let items = first :: rest () in
      ignore (consume s Token.Right_paren "Expected ')' after tuple.");
      Ast.at sp (`Tuple items))
    else (
      ignore (consume s Token.Right_paren "Expected ')' after expression.");
      first)
  | _ -> raise (error s tok "Expected an expression.")

(* ---- statements ---- *)

(* A `derive` is read by the metaprocessor before anything records an
   attribute, and an `import` names nothing to hang one on. *)
and attachable (s : Ast.stmt) =
  match s.Ast.it with
  | `Fn _ | `Type_decl _ | `Type_members _ | `Trait_decl _ | `Trait_members _ | `Impl_decl _ | `Var_decl _ -> true
  | _ -> false

and declaration s : Ast.stmt option =
  try
    let tok = peek s in
    let sp = Ast.span_of_token tok in
    match tok.Token.token_type with
    | Token.Fn | Token.Identifier "inline" when is_fn_ahead s ->
      let inline = inline_fn s in
      (* Registration is by `for Trait`, so every deriver is free to be called
         `derive` — a keyword, hence read here. *)
      let read_name s =
        match matches s [ Token.Derive ] with
        | Some _ -> "derive"
        | None -> consume_identifier s "Expected function name."
      in
      let before_body s name =
        match matches s [ Token.For ] with
        | None -> name
        | Some _ -> Ast.deriver_name (consume_identifier s "Expected a trait name after 'for'.")
      in
      Some (fn_decl ~inline ~read_name ~before_body s sp)
    | Token.Var ->
      ignore (advance s);
      Some (var_decl s sp)
    | Token.Type ->
      ignore (advance s);
      Some (type_decl s sp Ast.Plain)
    | Token.Identifier "flat" when (peek_at s 1).Token.token_type = Token.Type ->
      ignore (advance s);
      ignore (advance s);
      Some (type_decl s sp Ast.Flat)
    | Token.At | Token.Doc _ ->
      let list = attributes s in
      (match declaration s with
       | None -> None
       | Some inner ->
         if not (attachable inner)
         then
           raise
             (error
                s
                tok
                (match tok.Token.token_type with
                 | Token.Doc _ -> "A doc comment belongs to a declaration."
                 | _ -> "An attribute belongs to a declaration."));
         Some (Ast.at sp (`Attributed (list, inner))))
    | Token.Trait ->
      ignore (advance s);
      Some (trait_decl s sp)
    | Token.Impl ->
      ignore (advance s);
      Some (impl_decl s sp)
    | Token.Import ->
      ignore (advance s);
      Some (import_decl s sp)
    (* `global` means something only before `import`, so it stays a name. *)
    | Token.Identifier "global" when (peek_at s 1).Token.token_type = Token.Import ->
      ignore (advance s);
      ignore (advance s);
      Some (import_decl ~global:true s sp)
    | Token.Defer ->
      ignore (advance s);
      (match declaration s with
       | Some inner -> Some (Ast.at sp (`Defer inner))
       | None -> None)
    | Token.Derive ->
      ignore (advance s);
      let traits =
        comma_separated
          ~ends:(Token.For, "for")
          s
          (fun s -> qualified_name s "Expected a trait name.")
      in
      ignore (consume s Token.For "Expected 'for' after the traits to derive.");
      let target = qualified_name s "Expected the type to derive for." in
      ignore (consume s Token.Semicolon "Expected ';' after a derive.");
      Some (Ast.at sp (`Derive (traits, target)))
    | Token.Meta ->
      ignore (advance s);
      (* Braces are a block of statements, not part of the form: `meta` runs
         whatever follows it, one statement or many. *)
      if check s Token.Fn
      then raise (error s tok "'meta fn' no longer exists; use static parameters and a meta block.")
      else if check s Token.Left_brace
      then (
        ignore (advance s);
        Some (Ast.at sp (`Meta (block s))))
      else (
        match declaration s with
        | Some inner -> Some (Ast.at sp (`Meta [ inner ]))
        | None -> None)
    | Token.Gen ->
      ignore (advance s);
      (match declaration s with
       | Some inner -> Some (Ast.at sp (`Gen inner))
       | None -> None)
    | _ -> Some (statement s)
  with
  | Parse_error ->
    synchronize s;
    None

and type_arguments s : Ast.type_expr list =
  match matches s [ Token.Less ] with
  | None -> []
  | Some _ ->
    let args = listed_until s Token.Greater type_argument in
    ignore (consume s Token.Greater "Expected '>' after type arguments.");
    args

(* [packs] are the names the enclosing `<>` declared as packs, so `...Args`
   collects into the tuple the pack stands for while `...Int` collects into an
   array. *)
and parameters ?(packs = []) s : Ast.param list =
  (* Each is kept with the token it started at, so a parameter that should not
     be there is reported where it stands. *)
  let parameter s =
    let starts = peek s in
    let sp = Ast.span_of_token starts in
    let receiver =
      match (peek s).Token.token_type, (peek_at s 1).Token.token_type, (peek_at s 2).Token.token_type with
      | Token.Amp, Token.Identifier "self", _ -> Some (fun t -> Ast.Ty_ref (false, Ast.at sp t))
      | Token.Amp, Token.Identifier "mut", Token.Identifier "self" -> Some (fun t -> Ast.Ty_ref (true, Ast.at sp t))
      | Token.Identifier "mut", Token.Identifier "self", _ -> Some (fun t -> Ast.Ty_mut (Ast.at sp t))
      | _ -> None
    in
    match receiver with
    | Some written ->
      while not (check s (Token.Identifier "self")) do
        ignore (advance s)
      done;
      ignore (advance s);
      { Ast.name = "self"; ty = Some (Ast.self_type sp written); implicit = false }, starts
    | None ->
    let name = consume_identifier s "Expected parameter name." in
    let ty =
      match matches s [ Token.Colon ] with
      | None -> None
      | Some _ ->
        let sp = Ast.span_of_token (peek s) in
        (match matches s [ Token.Dot_dot_dot ] with
         | None -> Some (type_expr s)
         | Some _ ->
           let inner = type_expr s in
           (match inner.Ast.it with
            | Ast.Ty_name name when List.mem name packs ->
              Some (Ast.at sp (Ast.Ty_variadic (Ast.at sp (Ast.Ty_spread inner))))
            | _ -> Some (Ast.at sp (Ast.Ty_variadic inner))))
    in
    { Ast.name; ty; implicit = false }, starts
  in
  let params = listed_until s Token.Right_paren parameter in
  let rec check_last = function
    | ((p : Ast.param), _) :: (((_, after) :: _) as rest) ->
      (* Anything after a variadic has no boundary to be collected up to. *)
      (match p.Ast.ty with
       | Some { Ast.it = Ast.Ty_variadic _; _ } ->
         ignore (error s after "A variadic parameter must be the last one.")
       | _ -> ());
      check_last rest
    | _ -> ()
  in
  check_last params;
  ignore (consume s Token.Right_paren "Expected ')' after parameters.");
  List.map fst params

(* `inline` means something only before `fn`, so it stays a name. *)
and is_fn_ahead s =
  match (peek s).Token.token_type, (peek_at s 1).Token.token_type with
  | Token.Fn, _ | Token.Identifier "inline", Token.Fn -> true
  | _ -> false

and inline_fn s =
  let inline =
    match (peek s).Token.token_type with
    | Token.Identifier "inline" ->
      ignore (advance s);
      true
    | _ -> false
  in
  ignore (consume s Token.Fn "Expected 'fn'.");
  inline

and fn_decl
  ?(inline = false)
  ?(read_name = fun s -> consume_identifier s "Expected function name.")
  ?(before_body = fun _ name -> name)
  s
  sp
  : Ast.stmt
  =
  let name = read_name s in
  let static_params = static_params s in
  ignore (consume s Token.Left_paren "Expected '(' after function name.");
  let params = parameters ~packs:(pack_names static_params) s in
  let signature = signature ~static_params ~inline s in
  let name = before_body s name in
  ignore (consume s Token.Left_brace "Expected '{' before function body.");
  Ast.at sp (`Fn (name, params, signature, block s))

and var_decl s sp : Ast.stmt =
  if check s Token.Left_paren
  then (
    let names = binder s "Expected variable name." in
    ignore (consume s Token.Equal "A destructuring 'var' must be initialized.");
    let init = expression s in
    ignore (consume s Token.Semicolon "Expected ';' after variable declaration.");
    Ast.at sp (`Var_tuple (names, init)))
  else (
  let mut_at = peek s in
  let mut = written_mut s in
  let name = consume_identifier s "Expected variable name." in
  let ty = type_annotation s in
  (* `var mut c = e` is `var c: mut _ = e`, the type left to inference. *)
  let ty =
    if not mut
    then ty
    else (
      let sp = Ast.span_of_token mut_at in
      let held = Option.value ty ~default:(Ast.at sp (Ast.Ty_name Ast.inferred_type)) in
      Some (Ast.at sp (Ast.Ty_mut held)))
  in
  let init =
    match matches s [ Token.Equal ] with
    | Some _ -> Some (expression s)
    | None -> None
  in
  ignore (consume s Token.Semicolon "Expected ';' after variable declaration.");
  Ast.at sp (`Var_decl (name, ty, init)))

(* `(a, b)` takes a tuple apart where a name would stand. Only names inside:
   a binder has to bind, so a nested pattern that could fail to match is not
   one — `Some(x)` belongs in a `match`. *)
and binder s message : Ast.binder =
  match matches s [ Token.Left_paren ] with
  | None -> [ consume_identifier s message ]
  | Some _ ->
    let names =
      comma_separated ~closer:Token.Right_paren s (fun s -> consume_identifier s message)
    in
    ignore (consume s Token.Right_paren "Expected ')' after the names.");
    if List.length names < 2
    then raise (error s (peek s) "A destructuring binder takes two names or more.");
    names

(* `(a, b) in` rather than a parenthesised expression. *)
and binder_ahead s =
  let rec look at =
    match (peek_at s at).Token.token_type with
    | Token.Identifier _ ->
      (match (peek_at s (at + 1)).Token.token_type with
       | Token.Comma -> look (at + 2)
       | Token.Right_paren ->
         (match (peek_at s (at + 2)).Token.token_type with
          | Token.Identifier "in" -> true
          | _ -> false)
       | _ -> false)
    | _ -> false
  in
  look 1

(* Assumes the '{' has been consumed; consumes the closing '}'. *)
and block s : Ast.stmt list =
  let rec loop acc =
    if check s Token.Right_brace || is_at_end s
    then List.rev acc
    else (
      match declaration s with
      | Some st -> loop (st :: acc)
      | None -> loop acc)
  in
  let body = loop [] in
  ignore (consume s Token.Right_brace "Expected '}' after block.");
  body

and statement s : Ast.stmt =
  let tok = peek s in
  let sp = Ast.span_of_token tok in
  match tok.Token.token_type with
  | Token.For ->
    ignore (advance s);
    for_stmt s sp
  | Token.If ->
    ignore (advance s);
    if_stmt s sp
  | Token.While ->
    ignore (advance s);
    while_stmt s sp
  | Token.Return ->
    ignore (advance s);
    return_stmt s sp
  | Token.Break ->
    ignore (advance s);
    ignore (consume s Token.Semicolon "Expected ';' after 'break'.");
    Ast.at sp `Break
  | Token.Continue ->
    ignore (advance s);
    ignore (consume s Token.Semicolon "Expected ';' after 'continue'.");
    Ast.at sp `Continue
  | Token.Run ->
    ignore (advance s);
    run_stmt s sp
  | Token.Match ->
    ignore (advance s);
    match_stmt s sp
  | Token.Left_brace ->
    ignore (advance s);
    Ast.at sp (`Block (block s))
  | _ -> expr_stmt s sp

and expr_stmt s sp : Ast.stmt =
  let e = expression s in
  ignore (consume s Token.Semicolon "Expected ';' after expression.");
  Ast.at sp (`Expr e)

and if_stmt s sp : Ast.stmt =
  ignore (consume s Token.Left_paren "Expected '(' after 'if'.");
  let cond = expression s in
  ignore (consume s Token.Right_paren "Expected ')' after if condition.");
  let then_branch = statement s in
  let else_branch =
    match matches s [ Token.Else ] with
    | Some _ -> Some (statement s)
    | None -> None
  in
  Ast.at sp (`If (cond, then_branch, else_branch))

and while_stmt s sp : Ast.stmt =
  ignore (consume s Token.Left_paren "Expected '(' after 'while'.");
  let cond = expression s in
  ignore (consume s Token.Right_paren "Expected ')' after while condition.");
  Ast.at sp (`While (cond, statement s))

and for_stmt s sp : Ast.stmt =
  ignore (consume s Token.Left_paren "Expected '(' after 'for'.");
  (* `in` is not a keyword, so the two forms are told apart by lookahead. *)
  let iterates =
    s.current + 1 < Array.length s.tokens
    &&
    match (peek s).Token.token_type, s.tokens.(s.current + 1).Token.token_type with
    | Token.Identifier _, Token.Identifier "in" -> true
    | Token.Left_paren, Token.Identifier _ -> binder_ahead s
    | _ -> false
  in
  if iterates
  then (
    let name = binder s "Expected a loop variable." in
    ignore (advance s);
    let iterable = expression s in
    ignore (consume s Token.Right_paren "Expected ')' after the iterable.");
    Ast.at sp (`For_in (name, iterable, statement s)))
  else (
  let init =
    let tok = peek s in
    match tok.Token.token_type with
    | Token.Semicolon ->
      ignore (advance s);
      None
    | Token.Var ->
      ignore (advance s);
      Some (var_decl s (Ast.span_of_token tok))
    | _ -> Some (expr_stmt s (Ast.span_of_token tok))
  in
  let cond = if check s Token.Semicolon then None else Some (expression s) in
  ignore (consume s Token.Semicolon "Expected ';' after loop condition.");
  let step = if check s Token.Right_paren then None else Some (expression s) in
  ignore (consume s Token.Right_paren "Expected ')' after for clauses.");
  Lower.c_for sp init cond step (statement s))

(* Matched by text, so neither becomes a word a program cannot use. *)
and import_decl ?(global = false) s sp : Ast.stmt =
  let text tok =
    match tok.Token.token_type with
    | Token.String path -> path
    | _ -> raise (error s tok "Expected a quoted path.")
  in
  let decl =
    if check s Token.Left_brace
    then (
      ignore (advance s);
      let names =
        comma_separated ~closer:Token.Right_brace s (fun s ->
          consume_identifier s "Expected an imported name.")
      in
      ignore (consume s Token.Right_brace "Expected '}' after the imported names.");
      (match (peek s).Token.token_type with
       | Token.Identifier "from" -> ignore (advance s)
       | _ -> raise (error s (peek s) "Expected 'from' after the imported names."));
      Ast.Selective (names, text (advance s)))
    else (
      let path = text (advance s) in
      match (peek s).Token.token_type with
      | Token.Identifier "as" ->
        ignore (advance s);
        Ast.Aliased (path, consume_identifier s "Expected a name after 'as'.")
      | _ ->
        (match String.length path >= 2 && String.sub path (String.length path - 2) 2 = "/*" with
         | true -> Ast.Wildcard (String.sub path 0 (String.length path - 2))
         | false -> Ast.Qualified path))
  in
  ignore (matches s [ Token.Semicolon ]);
  Ast.at sp (if global then `Global_import decl else `Import decl)

and trait_decl s sp : Ast.stmt =
  let name = consume_identifier s "Expected a trait name." in
  let params = type_params s in
  let supers =
    match matches s [ Token.Colon ] with
    | None -> []
    | Some _ ->
      let rec loop acc =
        let super = consume_identifier s "Expected a trait name after ':'." in
        let acc = (super, type_arguments s) :: acc in
        match matches s [ Token.Comma ] with
        | Some _ -> loop acc
        | None -> List.rev acc
      in
      loop []
  in
  ignore (consume s Token.Left_brace "Expected '{' after the trait name.");
  let metas = ref [] in
  let rec loop assoc acc =
    if check s Token.Right_brace || is_at_end s
    then List.rev assoc, List.rev acc
    else if check s Token.Meta
    then (
      Option.iter (fun m -> metas := m :: !metas) (declaration s);
      loop assoc acc)
    else (
      (* Before the dispatch, so an associated type carries what was written
         above it as a method already did. *)
      let attrs = attributes s in
      if check s Token.Type
      then (
        ignore (advance s);
        let bound = consume_identifier s "Expected an associated type name." in
        ignore (consume s Token.Semicolon "Expected ';' after an associated type.");
        loop ({ Ast.ad_name = bound; ad_attrs = attrs } :: assoc) acc)
      else (
      ignore (consume s Token.Fn "Expected a method signature.");
      let method_name = consume_identifier s "Expected a method name." in
      let static_params = static_params s in
      ignore (consume s Token.Left_paren "Expected '(' after the method name.");
      let params = parameters ~packs:(pack_names static_params) s in
      let signature = signature ~static_params s in
      ignore (consume s Token.Semicolon "Expected ';' after a method signature.");
      loop
        assoc
        ({ Ast.ms_name = method_name
         ; ms_params = params
         ; ms_signature = signature
         ; ms_attrs = attrs
         }
         :: acc)))
  in
  let assoc, methods = loop [] [] in
  ignore (consume s Token.Right_brace "Expected '}' after the trait body.");
  let decl =
    Ast.at
      sp
      (`Trait_decl
        (name, params, { Ast.tb_super = supers; tb_assoc = assoc; tb_methods = methods }))
  in
  match List.rev !metas with
  | [] -> decl
  | metas -> Ast.at sp (`Trait_members (decl, metas))

and impl_decl s sp : Ast.stmt =
  let first = consume_identifier s "Expected a type or trait name after 'impl'." in
  (* What follows the first name is the trait's arguments when a `for` comes
     after it, and the type's own parameters otherwise. *)
  let written = type_arguments s in
  let trait, type_name, params =
    match matches s [ Token.For ] with
    | Some _ ->
      let name = consume_identifier s "Expected a type name after 'for'." in
      Some (first, written), name, declared_type_params s
    | None ->
      ( None
      , first
      , List.map
          (fun (t : Ast.type_expr) ->
            match t.Ast.it with
            | Ast.Ty_name n -> { Ast.tp_name = n; tp_pack = false; tp_ty = None }
            | Ast.Ty_spread { Ast.it = Ast.Ty_name n; _ } ->
              { Ast.tp_name = n; tp_pack = true; tp_ty = None }
            | _ ->
              ignore (error s (peek s) "Expected a type parameter name.");
              { Ast.tp_name = ""; tp_pack = false; tp_ty = None })
          written )
  in
  ignore (consume s Token.Left_brace "Expected '{' after the impl header.");
  let rec loop assoc acc =
    if check s Token.Right_brace || is_at_end s
    then List.rev assoc, List.rev acc
    else (
      let attrs = attributes s in
      if check s Token.Type
      then (
        ignore (advance s);
        let bound = consume_identifier s "Expected an associated type name." in
        ignore (consume s Token.Equal "Expected '=' after an associated type name.");
        let value = type_expr s in
        ignore (consume s Token.Semicolon "Expected ';' after an associated type.");
        loop ({ Ast.as_name = bound; as_ty = value; as_attrs = attrs } :: assoc) acc)
      else loop assoc (method_def s attrs :: acc))
  in
  let assoc, methods = loop [] [] in
  ignore (consume s Token.Right_brace "Expected '}' after the methods.");
  Ast.at sp (`Impl_decl (trait, type_name, params, { Ast.ib_assoc = assoc; ib_methods = methods }))

and method_def s attrs : (Ast.stmt, unit) Ast.method_def =
  let inline = if is_fn_ahead s then inline_fn s else raise (error s (peek s) "Expected a method.") in
  let method_name = consume_identifier s "Expected a method name." in
  let static_params = static_params s in
  ignore (consume s Token.Left_paren "Expected '(' after the method name.");
  let params = parameters ~packs:(pack_names static_params) s in
  let signature = signature ~static_params ~inline s in
  ignore (consume s Token.Left_brace "Expected '{' before the method body.");
  { Ast.md_name = method_name
  ; md_params = params
  ; md_signature = signature
  ; md_body = block s
  ; md_ann = ()
  ; md_attrs = attrs
  }

(* Arguments are literals rather than expressions: an attribute is data a
   deriver reads, so there is nothing to evaluate and no stage that could. *)
and attributes s =
  let rec loop acc =
    let tok = peek s in
    let sp = Ast.span_of_token tok in
    match tok.Token.token_type with
    | Token.Doc (text, _) ->
      ignore (advance s);
      loop ({ Ast.a_name = Ast.doc_attr; a_args = [ Ast.A_str text ]; a_span = sp } :: acc)
    | Token.At ->
      ignore (advance s);
      let name = consume_identifier s "Expected an attribute name." in
      let args =
        match matches s [ Token.Left_paren ] with
        | None -> []
        | Some _ ->
          let args =
            if check s Token.Right_paren
            then []
            else comma_separated ~closer:Token.Right_paren s attribute_arg
          in
          ignore (consume s Token.Right_paren "Expected ')' after attribute arguments.");
          args
      in
      loop ({ Ast.a_name = name; a_args = args; a_span = sp } :: acc)
    | _ -> List.rev acc
  in
  loop []

and attribute_arg s =
  let tok = peek s in
  match tok.Token.token_type with
  | Token.String text ->
    ignore (advance s);
    Ast.A_str text
  | Token.Int value ->
    ignore (advance s);
    Ast.A_int value
  | Token.Float value ->
    ignore (advance s);
    Ast.A_float value
  | Token.True ->
    ignore (advance s);
    Ast.A_bool true
  | Token.False ->
    ignore (advance s);
    Ast.A_bool false
  | Token.Minus ->
    ignore (advance s);
    let tok = peek s in
    (match tok.Token.token_type with
     | Token.Int value ->
       ignore (advance s);
       Ast.A_int (-value)
     | Token.Float value ->
       ignore (advance s);
       Ast.A_float (-.value)
     | _ -> raise (error s tok "An attribute argument must be a literal."))
  | _ -> raise (error s tok "An attribute argument must be a literal.")

and type_decl s sp layout : Ast.stmt =
  let name = consume_identifier s "Expected a type name." in
  let params = declared_type_params s in
  (* Each trait named stands among the members as an impl with no methods,
     until [Metaprocess.implemented_in_types] hands each its own. *)
  let implemented =
    match matches s [ Token.Impl ] with
    | None -> []
    | Some _ ->
      let rec traits acc =
        let at = Ast.span_of_token (peek s) in
        let trait = consume_identifier s "Expected a trait name after 'impl'." in
        let args = type_arguments s in
        let acc =
          Ast.at at (`Impl_decl (Some (trait, args), name, params, { Ast.ib_assoc = []; ib_methods = [] }))
          :: acc
        in
        if Option.is_some (matches s [ Token.Comma ]) then traits acc else List.rev acc
      in
      traits []
  in
  if implemented = [] && Option.is_some (matches s [ Token.Semicolon ])
  then Ast.at sp (`Type_decl (name, params, Ast.T_fields [], layout))
  else (
  ignore (consume s Token.Left_brace "Expected '{' after type name.");
  (* The first member keyword ends the fields: `meta` and `fn` start no field,
     and the attributes and doc comment over a member are read with it. *)
  let member_ahead () =
    let rec past_args k =
      match (peek_at s k).Token.token_type with
      | Token.Right_paren -> k + 1
      | Token.Eof -> k
      | _ -> past_args (k + 1)
    in
    let rec at k =
      match (peek_at s k).Token.token_type with
      | Token.Doc _ -> at (k + 1)
      | Token.At when (peek_at s (k + 2)).Token.token_type = Token.Left_paren -> at (past_args (k + 3))
      | Token.At -> at (k + 2)
      | Token.Meta | Token.Fn -> true
      | Token.Identifier "inline" -> (peek_at s (k + 1)).Token.token_type = Token.Fn
      | _ -> false
    in
    at 0
  in
  let rec loop fields variants =
    if check s Token.Right_brace || is_at_end s || member_ahead ()
    then List.rev fields, List.rev variants
    else (
      let attrs = attributes s in
      let label = consume_identifier s "Expected a field or variant name." in
      match (peek s).Token.token_type with
      | Token.Colon ->
        if variants <> []
        then ignore (error s (peek s) "A type declares fields or variants, not both.");
        ignore (advance s);
        let ty = type_expr s in
        ignore (matches s [ Token.Comma ]);
        loop ({ Ast.f_name = label; f_ty = ty; f_attrs = attrs } :: fields) variants
      | _ ->
        if fields <> []
        then ignore (error s (peek s) "A type declares fields or variants, not both.");
        let variant_params = type_params s in
        let payload =
          match (peek s).Token.token_type with
          | Token.Left_paren ->
            ignore (advance s);
            let items = comma_separated ~closer:Token.Right_paren s type_expr in
            ignore (consume s Token.Right_paren "Expected ')' after variant payload.");
            Ast.P_tuple items
          | Token.Left_brace ->
            ignore (advance s);
            let rec named acc =
              if check s Token.Right_brace
              then List.rev acc
              else (
                let l = consume_identifier s "Expected a field name." in
                ignore (consume s Token.Colon "Expected ':' after field name.");
                let t = type_expr s in
                ignore (matches s [ Token.Comma ]);
                named ((l, t) :: acc))
            in
            let fields = named [] in
            ignore (consume s Token.Right_brace "Expected '}' after variant fields.");
            Ast.P_fields fields
          | _ -> Ast.P_none
        in
        (* `-> Expr<Int>` says what this constructor builds, rather than the
           type applied to its own parameters. *)
        let result =
          match matches s [ Token.Arrow ] with
          | Some _ -> Some (type_expr s)
          | None -> None
        in
        ignore (matches s [ Token.Comma ]);
        loop
          fields
          ({ Ast.v_name = label
           ; v_params = variant_params
           ; v_payload = payload
           ; v_result = result
           ; v_attrs = attrs
           }
           :: variants))
  in
  let fields, variants = loop [] [] in
  let rec members acc =
    if check s Token.Right_brace || is_at_end s
    then List.rev acc
    else (
      match declaration s with
      | Some d -> members (d :: acc)
      | None -> members acc)
  in
  let members = members [] in
  ignore (consume s Token.Right_brace "Expected '}' after type body.");
  let body = if variants <> [] then Ast.T_variants variants else Ast.T_fields fields in
  let decl = Ast.at sp (`Type_decl (name, params, body, layout)) in
  match implemented @ members with
  | [] -> decl
  | members -> Ast.at sp (`Type_members (decl, members)))

and handler_clauses s : Ast.stmt Ast.handler_clause list =
  let rec loop acc =
    match (peek s).Token.token_type with
    | Token.Handle when (peek_at s 1).Token.token_type = Token.Less ->
      ignore (advance s);
      ignore (advance s);
      let handled = type_expr s in
      ignore (consume s Token.Greater "Expected '>' after the handled trait.");
      ignore (consume s Token.Left_brace "Expected '{' after 'handle<…>'.");
      let rec methods acc =
        if check s Token.Right_brace || is_at_end s
        then List.rev acc
        else (
          let attrs = attributes s in
          methods (method_def s attrs :: acc))
      in
      let defs = methods [] in
      ignore (consume s Token.Right_brace "Expected '}' after the handler's methods.");
      loop (Ast.Handle (handled, defs) :: acc)
    | Token.With ->
      ignore (advance s);
      loop (Ast.Named (qualified_name s "Expected a handler name.") :: acc)
    | _ -> List.rev acc
  in
  let handlers = loop [] in
  if handlers = []
  then ignore (error s (peek s) "Expected 'handle' or 'with' after a run block.");
  handlers

(* The same construct as one standing where a value is wanted; nothing reads
   the answer. *)
and run_stmt s sp : Ast.stmt =
  let it =
    match run_expr s sp with
    | { Ast.it = `Run_expr (ret, body, handlers); _ } as e ->
      { e with Ast.it = `Run_expr (ret, { Ast.vb_stmts = unread_block body; vb_value = None }, handlers) }
    | e -> e
  in
  (* `with` takes a terminator; `handle` closes with its own brace. *)
  ignore (matches s [ Token.Semicolon ]);
  Ast.at sp (`Expr it)

(* The opening brace is already consumed. An expression the closing brace
   follows directly is the block's value; with a `;` it is a statement. *)
and valued_block s : (Ast.expr, Ast.stmt) Ast.valued_block =
  let rec loop acc =
    if check s Token.Right_brace || is_at_end s
    then (
      ignore (consume s Token.Right_brace "Expected '}' after block.");
      { Ast.vb_stmts = List.rev acc; vb_value = None })
    else (
      let mark = s.current
      and errors = s.errors in
      let statement () =
        s.current <- mark;
        s.errors <- errors;
        match declaration s with
        | Some st -> loop (st :: acc)
        | None -> loop acc
      in
      match expression s with
      | value when check s Token.Right_brace ->
        ignore (advance s);
        { Ast.vb_stmts = List.rev acc; vb_value = Some value }
      | _ -> statement ()
      | exception Parse_error -> statement ())
  in
  loop []

and run_expr s sp : Ast.expr =
  let ret =
    match matches s [ Token.Less ] with
    | None ->
      ignore (error s (peek s) "Expected '<' after 'run': a run writes the type it answers, as in 'run<Unit> { … }'.");
      None
    | Some _ ->
      let t = type_expr s in
      ignore (consume s Token.Greater "Expected '>' after the run's type.");
      Some t
  in
  ignore (consume s Token.Left_brace "Expected '{' after 'run<…>'.");
  let body = valued_block s in
  let handlers = handler_clauses s in
  Ast.at sp (`Run_expr (ret, body, handlers))

and match_stmt s sp : Ast.stmt =
  let scrutinee, cases = match_cases s in
  Ast.at sp (`Match (scrutinee, List.map (fun (p, b) -> p, unread_block b) cases))

(* A block whose value nothing reads. A `match` ending it is a statement, or its
   arms would have to agree on a value nothing reads. *)
and unread_block (b : (Ast.expr, Ast.stmt) Ast.valued_block) : Ast.stmt list =
  let as_stmt (v : Ast.expr) : Ast.stmt =
    match v.Ast.it with
    | `Match_expr (scrutinee, cases) ->
      Ast.at v.Ast.span (`Match (scrutinee, List.map (fun (p, b) -> p, unread_block b) cases))
    | _ -> Ast.at v.Ast.span (`Expr v)
  in
  b.Ast.vb_stmts @ Option.to_list (Option.map as_stmt b.Ast.vb_value)

(* An arm is a braced block or a bare expression, which a comma ends. *)
and match_cases s =
  let saved = s.no_brace in
  s.no_brace <- true;
  let scrutinee = expression s in
  s.no_brace <- saved;
  ignore (consume s Token.Left_brace "Expected '{' after the matched value.");
  let rec loop acc =
    if check s Token.Right_brace || is_at_end s
    then List.rev acc
    else (
      let pattern =
        match (peek s).Token.token_type with
        | Token.Identifier "_" ->
          ignore (advance s);
          Ast.Pat_wild
        | _ ->
          let ty = consume_identifier s "Expected a pattern." in
          ignore (consume s Token.Dot "Expected '.' after the type name.");
          let ty, variant =
            let next = consume_identifier s "Expected a variant name." in
            (* `geom.Shape.Circle`: the last name is the variant. *)
            if check s Token.Dot
            then (
              ignore (advance s);
              ty ^ "." ^ next, consume_identifier s "Expected a variant name.")
            else ty, next
          in
          let payload =
            match (peek s).Token.token_type with
            | Token.Left_paren ->
              ignore (advance s);
              let items =
                comma_separated ~closer:Token.Right_paren s (fun s ->
                  consume_identifier s "Expected a binding name.")
              in
              ignore (consume s Token.Right_paren "Expected ')' after bindings.");
              Ast.P_tuple items
            | Token.Left_brace ->
              ignore (advance s);
              let rec named acc =
                if check s Token.Right_brace
                then List.rev acc
                else (
                  let n = consume_identifier s "Expected a field name." in
                  ignore (matches s [ Token.Comma ]);
                  named ((n, n) :: acc))
              in
              let fields = named [] in
              ignore (consume s Token.Right_brace "Expected '}' after bindings.");
              Ast.P_fields fields
            | _ -> Ast.P_none
          in
          Ast.Pat_variant (ty, variant, payload)
      in
      ignore (consume s Token.Fat_arrow "Expected '=>' after a pattern.");
      let body =
        if Option.is_some (matches s [ Token.Left_brace ])
        then valued_block s
        else { Ast.vb_stmts = []; vb_value = Some (expression s) }
      in
      ignore (matches s [ Token.Comma ]);
      loop ((pattern, body) :: acc))
  in
  let cases = loop [] in
  ignore (consume s Token.Right_brace "Expected '}' after match cases.");
  scrutinee, cases

and return_stmt s sp : Ast.stmt =
  let value = if check s Token.Semicolon then None else Some (expression s) in
  ignore (consume s Token.Semicolon "Expected ';' after return value.");
  Ast.at sp (`Return value)

(* A doc comment at the very top of a file, with a blank line under it, is about
   the file: a module has no declaration to hang its prose on, and this is the
   shape someone writes anyway. Everywhere else a blank line means nothing and
   the comment attaches to the declaration below, so the only cost of writing
   one is the line between them -- and a doc comment attached to nothing at all
   is still the diagnostic it was. *)
let parse_unit (tokens : Token.token list) : (Ast.program * string option, error list) result =
  let s = { tokens = Array.of_list tokens; current = 0; errors = []; no_brace = false } in
  let doc =
    match (peek s).Token.token_type with
    | Token.Doc (text, true) ->
      ignore (advance s);
      Some text
    | _ -> None
  in
  let rec loop acc =
    if is_at_end s
    then List.rev acc
    else (
      match declaration s with
      | Some st -> loop (st :: acc)
      | None -> loop acc)
  in
  let program = loop [] in
  match s.errors with
  | [] -> Ok (program, doc)
  | errors -> Error (List.rev errors)

let parse tokens = Result.map fst (parse_unit tokens)
