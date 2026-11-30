(* An invented annotation is wrong silently, so each node is checked against its
   children. Local: no environment, and a `Var` is taken at its word. *)

type error =
  { span : Ast.span
  ; message : string
  }

exception Failed of error

let fail span fmt =
  Printf.ksprintf (fun message -> raise (Failed { span; message })) fmt

let expect span what expected actual =
  if expected <> actual
  then (
    let expected' = Types.string_of_ty expected
    and actual' = Types.string_of_ty actual in
    if String.equal expected' actual'
    then
      fail
        span
        "%s should be %s but is annotated a type that prints the same and differs in \
         what printing leaves out, such as which variable a row is open in."
        what
        expected'
    else fail span "%s should be %s but is annotated %s." what expected' actual')

(* Set for the program the walk finished, whose types name copies; a meta
   block's is checked as the walk left it. *)
let copies = ref false

let listed names =
  match names with
  | [] -> "nothing"
  | names -> String.concat ", " (List.map (Printf.sprintf "'%s'") names)

let element span (t : Types.ty) =
  match t with
  | Types.Named (name, [ elem ]) when String.equal name Types.array_name -> elem
  | other -> fail span "An array is annotated %s." (Types.string_of_ty other)

let fields_of (t : Types.ty) =
  let named t = if !copies then Types.copied t else t in
  match t with
  | Types.Record fields -> Some fields
  | Types.Named (name, args) -> Some (List.map (fun (l, t) -> l, named t) (Types.named_fields name args))
  | _ -> None

(* Processed code is monomorphic, but for what the walk keeps generic on
   purpose: a parametric instance's own parameters, what nothing reads, and
   anything inside an effect's arguments. *)
let monomorphic span (t : Types.ty) =
  let allowed id =
    Hashtbl.mem Types.declared_params id
    || Hashtbl.mem Typecheck.unobservable id
  in
  let rec ty (t : Types.ty) =
    match t with
    | Types.Generic id when not (allowed id) ->
      fail span "This is annotated %s, which is still generic." (Types.string_of_ty t)
    | (Types.Named (n, _ :: _) | Types.Sum (n, _ :: _))
      when !copies && Hashtbl.mem Types.generic_types n && Types.closed t ->
      fail span "This is annotated %s, which names the generic type rather than its copy." (Types.string_of_ty t)
    | Types.Tuple ts | Types.Pack ts | Types.Named (_, ts) | Types.Sum (_, ts) -> List.iter ty ts
    | Types.Spread t -> ty t
    | Types.Record fields -> List.iter (fun (_, t) -> ty t) fields
    | Types.Fn (ps, r, _) ->
      List.iter ty ps;
      ty r
    | _ -> ()
  in
  ty t

(* A function performing an effect takes its evidence last, which no type
   writes. *)
let evidence (t : Types.ty) =
  match t with
  | Types.Fn (_, _, { Types.labels = _ :: _; _ }) -> 1
  | _ -> 0

let rec expr (e : Ast.resolved_expr) : unit =
  let span = e.Ast.span
  and ann = e.Ast.ann in
  monomorphic span ann;
  match e.Ast.it with
  | `Unit -> expect span "A unit literal" Types.Unit ann
  | `Int _ -> expect span "An int literal" Types.Int ann
  | `Float _ -> expect span "A float literal" Types.Float ann
  | `Str _ -> expect span "A string literal" Types.Str ann
  | `Name _ -> expect span "A name" Types.name ann
  | `Bytes _ -> expect span "Embedded bytes" (Types.array Types.Byte) ann
  | `Char _ -> expect span "A char literal" Types.Chr ann
  | `Bool _ -> expect span "A bool literal" Types.Bool ann
  | `Var _ -> ()
  | `Assign (_, v) ->
    expr v;
    expect span "An assignment" v.Ast.ann ann
  | `Unop ((Ast.Neg | Ast.Bit_not), a) ->
    expr a;
    expect span "A negation" a.Ast.ann ann
  | `Unop (Ast.Not, a) ->
    expr a;
    expect a.Ast.span "The operand of '!'" Types.Bool a.Ast.ann;
    expect span "A negation" Types.Bool ann
  | `Binop (op, a, b) ->
    expr a;
    expr b;
    (* A shift's amount is a count whatever is being shifted. *)
    (match op with
     | Ast.Shl | Ast.Shr -> expect b.Ast.span "A shift's amount" Types.Int b.Ast.ann
     | _ -> expect b.Ast.span "Both operands" a.Ast.ann b.Ast.ann);
    (match op with
     | Ast.Add | Ast.Sub | Ast.Mul | Ast.Div | Ast.Mod | Ast.Bit_and | Ast.Bit_or | Ast.Bit_xor
     | Ast.Shl | Ast.Shr ->
       expect span "An arithmetic result" a.Ast.ann ann
     | Ast.Equal | Ast.Not_equal | Ast.Less | Ast.Less_equal | Ast.Greater
     | Ast.Greater_equal -> expect span "A comparison" Types.Bool ann)
  | `And (a, b) | `Or (a, b) ->
    expr a;
    expr b;
    expect a.Ast.span "The operand of a logical operator" Types.Bool a.Ast.ann;
    expect b.Ast.span "The operand of a logical operator" Types.Bool b.Ast.ann;
    expect span "A logical operator" Types.Bool ann
  | `Ref (_, target) ->
    expr target;
    expect span "A reference" (Types.reference target.Ast.ann) ann
  | `Deref target ->
    expr target;
    expect target.Ast.span "What '.*' reads" (Types.reference ann) target.Ast.ann
  | `Deref_assign (target, v) ->
    expr target;
    expr v;
    expect target.Ast.span "What '.*' writes" (Types.reference v.Ast.ann) target.Ast.ann;
    expect span "An assignment" v.Ast.ann ann
  | `Tuple items ->
    List.iter expr items;
    expect
      span
      "A tuple"
      (Types.Tuple (List.map (fun (i : Ast.resolved_expr) -> i.Ast.ann) items))
      ann
  | `Record_lit fields ->
    List.iter (fun (_, v) -> expr v) fields;
    let actual =
      List.sort compare (List.map (fun (l, (v : Ast.resolved_expr)) -> l, v.Ast.ann) fields)
    in
    (match fields_of ann with
     | Some declared ->
       if declared <> actual
       then
         fail
           span
           "A record literal is annotated %s but its fields are %s."
           (Types.string_of_ty ann)
           (Types.string_of_ty (Types.Record actual))
     | None -> fail span "A record literal is annotated %s." (Types.string_of_ty ann))
  | `Field (target, label) ->
    expr target;
    (match fields_of target.Ast.ann with
     | Some fields ->
       (match List.assoc_opt label fields with
        | Some ty -> expect span "A field" ty ann
        | None -> fail span "A record has no field '%s'." label)
     | None ->
       fail target.Ast.span "Taking a field of %s." (Types.string_of_ty target.Ast.ann))
  | `Field_assign (target, label, v) ->
    expr target;
    expr v;
    (match fields_of target.Ast.ann with
     | Some fields ->
       (match List.assoc_opt label fields with
        | Some ty ->
          expect v.Ast.span "An assigned field" ty v.Ast.ann;
          expect span "A field assignment" ty ann
        | None -> fail span "A record has no field '%s'." label)
     | None ->
       fail target.Ast.span "Taking a field of %s." (Types.string_of_ty target.Ast.ann))
  | `Tuple_get (target, index) ->
    expr target;
    (match target.Ast.ann with
     | Types.Tuple items ->
       (match List.nth_opt items index with
        | Some ty -> expect span "A tuple field" ty ann
        | None -> fail span "A tuple has no field %d." index)
     | other ->
       fail target.Ast.span "Taking a field of %s." (Types.string_of_ty other))
  | `Array_lit items ->
    List.iter expr items;
    let elem = element span ann in
    List.iter
      (fun (i : Ast.resolved_expr) -> expect i.Ast.span "An array element" elem i.Ast.ann)
      items
  | `Array_new (length, fill) ->
    expr length;
    expr fill;
    expect length.Ast.span "An array's length" Types.Int length.Ast.ann;
    expect fill.Ast.span "An array's fill value" (element span ann) fill.Ast.ann
  | `Array_get (target, index) ->
    expr target;
    expr index;
    expect index.Ast.span "An index" Types.Int index.Ast.ann;
    expect span "An element" (element target.Ast.span target.Ast.ann) ann
  | `Array_set (target, index, v) ->
    expr target;
    expr index;
    expr v;
    expect index.Ast.span "An index" Types.Int index.Ast.ann;
    let elem = element target.Ast.span target.Ast.ann in
    expect v.Ast.span "An assigned element" elem v.Ast.ann;
    expect span "An index assignment" elem ann
  | `Str_get (target, index) ->
    expr target;
    expr index;
    expect target.Ast.span "An indexed string" Types.Str target.Ast.ann;
    expect index.Ast.span "An index" Types.Int index.Ast.ann;
    expect span "A character" Types.Chr ann
  | `Str_len target ->
    expr target;
    expect target.Ast.span "A measured string" Types.Str target.Ast.ann;
    expect span "A length" Types.Int ann
  | `Array_len target ->
    expr target;
    ignore (element target.Ast.span target.Ast.ann);
    expect span "A length" Types.Int ann
  | `Variant (_, fields) ->
    List.iter (fun (_, v) -> expr v) fields;
    (match ann with
     | Types.Sum _ -> ()
     | other -> fail span "A variant is annotated %s." (Types.string_of_ty other))
    | `Lambda (params, sg, body) ->
    let control =
      if Typecheck.is_handed sg
      then List.length (Typecheck.controlling_ty ann) + Typecheck.handed_count Core.handed
      else 0
    in
    let taken = control + if Typecheck.is_plain sg then 0 else evidence ann in
    (match ann with
     | Types.Fn (declared, _, _) when List.length declared + taken = List.length params ->
       List.iter stmt body
     | Types.Fn _ ->
       fail span "A lambda of %d parameter(s) is annotated %s." (List.length params)
         (Types.string_of_ty ann)
     | other -> fail span "A lambda is annotated %s." (Types.string_of_ty other))
  (* The object's own type says nothing about what it holds, so what is checked
     here is that each slot can take the data it was built beside, and that the
     trait's own methods are the ones the table holds. *)
  | `Object (data, id, vtable) ->
    expr data;
    Option.iter
      (fun (equal : Ast.resolved_expr) ->
        expr equal;
        match equal.Ast.ann with
        | Types.Fn ([ left; right ], Types.Bool, _) ->
          expect equal.Ast.span "An object's equality" left data.Ast.ann;
          expect equal.Ast.span "An object's equality" right data.Ast.ann
        | other ->
          fail equal.Ast.span "An object's equality is annotated %s." (Types.string_of_ty other))
      id.Ast.equal;
    (match ann with
     | Types.Named (trait, _) when Typecheck.is_trait trait ->
       let owed = List.sort_uniq String.compare (Typecheck.methods_of trait) in
       let held = List.sort_uniq String.compare (List.map fst vtable) in
       if owed <> held
       then
         fail
           span
           "A '%s' object holds %s, but the trait declares %s."
           trait
           (listed held)
           (listed owed)
     | other -> fail span "An object is annotated %s." (Types.string_of_ty other));
    List.iter
      (fun (name, (slot : Ast.resolved_expr)) ->
        expr slot;
        match slot.Ast.ann with
        | Types.Fn ((Types.Named (n, [ _ ]) as receiver) :: _, _, _) when String.equal n Types.ref_name ->
          expect slot.Ast.span "A vtable slot's receiver" receiver (Types.reference data.Ast.ann)
        | Types.Fn (receiver :: _, _, _) ->
          expect slot.Ast.span "A vtable slot's receiver" receiver data.Ast.ann
        | other ->
          fail slot.Ast.span "'%s' is annotated %s, which takes no receiver." name
            (Types.string_of_ty other))
      vtable
  | `Dyn_call (receiver, name, _, args) ->
    expr receiver;
    List.iter expr args;
    (match receiver.Ast.ann with
     | Types.Named (trait, _) when Typecheck.is_trait trait ->
       if not (List.mem name (Typecheck.methods_of trait))
       then fail span "'%s' declares no '%s' to dispatch on." trait name
     | other ->
       fail
         receiver.Ast.span
         "'%s' is called on %s, which is not an object."
         name
         (Types.string_of_ty other))
  | `Call (callee, args) ->
    expr callee;
    List.iter expr args;
    (match callee.Ast.ann with
     | Types.Fn (params, ret, _) ->
       let direct = List.length params + evidence callee.Ast.ann in
       let controlled =
         match Typecheck.controlling_ty callee.Ast.ann with
         | [] -> direct
         | taken -> direct + List.length taken + Typecheck.handed_count Core.handed
       in
       if direct <> List.length args && controlled <> List.length args
       then
         fail
           span
           "A call passes %d argument(s) to a function of %d."
           (List.length args)
           (List.length params);
       List.iteri
         (fun i param -> let a : Ast.resolved_expr = List.nth args i in expect a.Ast.span "An argument" param a.Ast.ann)
         params;
       if List.length args = direct then expect span "A call" ret ann
     | other ->
       fail
         callee.Ast.span
         "A callee is annotated %s, which is not a function."
         (Types.string_of_ty other))

and stmt (s : Ast.resolved_stmt) : unit =
  match s.Ast.it with
  | `Expr e -> expr e
  | `Var_tuple (_, init) -> expr init
  | `Defer s -> stmt s
  | `Type_decl _ -> ()
  | `Var_decl (_, _, init) -> Option.iter expr init
  | `Block body -> List.iter stmt body
  | `If (cond, then_branch, else_branch) ->
    expr cond;
    expect cond.Ast.span "A condition" Types.Bool cond.Ast.ann;
    stmt then_branch;
    Option.iter stmt else_branch
  | `While (cond, body) ->
    expr cond;
    expect cond.Ast.span "A condition" Types.Bool cond.Ast.ann;
    stmt body
  | `Fn (_, _, _, body) -> List.iter stmt body
  | `Return e -> Option.iter expr e
  | `Break | `Continue -> ()
  | `Match (scrutinee, cases) ->
    expr scrutinee;
    List.iter (fun (_, body) -> List.iter stmt body) cases

let program ?(monomorphized = false) (p : Ast.resolved_stmt list) : (unit, error) result =
  copies := monomorphized;
  Fun.protect ~finally:(fun () -> copies := false) @@ fun () ->
  try
    List.iter stmt p;
    Ok ()
  with
  | Failed e -> Error e
