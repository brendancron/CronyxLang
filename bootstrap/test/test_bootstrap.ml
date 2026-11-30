(* Fixtures live in <repo>/tests: a .cx with a .txt of its expected stdout, or
   with a .err holding one `[line:col] message` per diagnostic. Listed
   explicitly, so the lists record what this bootstrap supports. *)

open Bootstrap

let cases =
  [ "tests/core/print/hello"
  ; "tests/core/print/captured"
  ; "tests/core/print/top_level_vars"
  ; "tests/core/math/math"
  ; "tests/core/math/float_ieee"
  ; "tests/core/variables/variables"
  ; "tests/core/top_level/one_root"
  ; "tests/core/top_level/across_meta"
  ; "tests/core/top_level/meta_once"
  ; "tests/core/top_level/two_throwing_statements"
  ; "tests/core/top_level/returns_status"
  ; "tests/core/top_level/exits_zero"
  ; "tests/core/top_level/both_branches_return"
  ; "tests/core/top_level/lambda_captures"
  ; "tests/core/top_level/user_main/status"
  ; "tests/core/top_level/user_main/unit"
  ; "tests/core/top_level/user_main/unit_written"
  ; "tests/core/top_level/user_main/top_level_skipped"
  ; "tests/core/top_level/user_main/meta_runs"
  ; "tests/core/top_level/user_main/system_effects"
  ; "tests/core/top_level/user_main/exits"
  ; "tests/core/top_level/user_main/imported/main"
  ; "tests/core/variables/reassign"
  ; "tests/core/control/if"
  ; "tests/core/control/else"
  ; "tests/core/control/if_else_chain"
  ; "tests/core/control/while"
  ; "tests/core/control/for_in"
  ; "tests/core/control/break"
  ; "tests/core/control/continue"
  ; "tests/core/modules/main"
  ; "tests/core/modules/alias/main"
  ; "tests/core/modules/multi_export/main"
  ; "tests/core/modules/global_import/main"
  ; "tests/core/modules/shadowing/own_print"
  ; "tests/core/modules/shadowing/own_root"
  ; "tests/core/modules/shadowing/own_type"
  ; "tests/core/modules/shadowing/own_var"
  ; "tests/core/modules/shadowing/own_function_param"
  ; "tests/core/modules/qualified/main"
  ; "tests/core/modules/same_dir/main"
  ; "tests/core/modules/selective/main"
  ; "tests/core/modules/wildcard/main"
  ; "tests/core/modules/circular/main"
  ; "tests/core/modules/types/main"
  ; "tests/core/modules/transitive_type/main"
  ; "tests/stdlib/math/math"
  ; "tests/stdlib/math/bigint"
  ; "tests/stdlib/math/float"
  ; "tests/stdlib/math/int"
  ; "tests/stdlib/math/num"
  ; "tests/stdlib/math/rational"
  ; "tests/stdlib/math/complex"
  ; "tests/stdlib/math/stats"
  ; "tests/stdlib/crypto/sha256"
  ; "tests/stdlib/crypto/sha1"
  ; "tests/stdlib/log/logger"
  ; "tests/stdlib/throw/attempt"
  ; "tests/stdlib/throw/rethrow"
  ; "tests/stdlib/throw/failure"
  ; "tests/stdlib/async/basic"
  ; "tests/stdlib/async/nested"
  ; "tests/stdlib/async/failure"
  ; "tests/stdlib/async/both"
  ; "tests/stdlib/async/top_level_scope"
  ; "tests/stdlib/async/channel"
  ; "tests/stdlib/async/select"
  ; "tests/stdlib/async/sleep"
  ; "tests/stdlib/async/fake_clock"
  ; "tests/stdlib/async/timeout"
  ; "tests/stdlib/async/timeout_defers"
  ; "tests/stdlib/async/cancel_defers"
  ; "tests/stdlib/async/race"
  ; "tests/stdlib/async/nested_cancel"
  ; "tests/stdlib/async/skipped_call"
  ; "tests/stdlib/async/trait_object_call"
  ; "tests/stdlib/net/echo"
  ; "tests/stdlib/net/silent_peer"
  ; "tests/stdlib/net/fake_net"
  ; "tests/stdlib/net/cancelled_accept"
  ; "tests/stdlib/net/ping"
  ; "tests/stdlib/net/http"
  ; "tests/stdlib/net/http_wire"
  ; "tests/stdlib/net/http_limits"
  ; "tests/stdlib/net/websocket"
  ; "tests/stdlib/net/websocket_wire"
  ; "tests/stdlib/io/files"
  ; "tests/stdlib/io/fake_fs"
  ; "tests/stdlib/fs/paths"
  ; "tests/stdlib/fs/directories"
  ; "tests/stdlib/os/args"
  ; "tests/stdlib/os/env"
  ; "tests/stdlib/os/meta_environment"
  ; "tests/stdlib/os/meta_files_in_function"
  ; "tests/stdlib/os/time"
  ; "tests/stdlib/os/process"
  ; "tests/stdlib/os/fake_process"
  ; "tests/stdlib/os/exit"
  ; "tests/stdlib/os/exit_with/file"
  ; "tests/stdlib/os/exit_with/file_in_main"
  ; "tests/stdlib/os/exit_with/dirs"
  ; "tests/stdlib/os/exit_with/dirs_in_main"
  ; "tests/stdlib/os/exit_with/process"
  ; "tests/stdlib/os/exit_with/process_in_main"
  ; "tests/stdlib/os/exit_with/net"
  ; "tests/stdlib/os/exit_with/net_in_main"
  ; "tests/stdlib/os/exit_with/async"
  ; "tests/stdlib/os/exit_with/async_in_main"
  ; "tests/stdlib/os/exit_with/async_file"
  ; "tests/stdlib/os/exit_with/async_file_in_main"
  ; "tests/stdlib/random/seeded"
  ; "tests/stdlib/io/fake_stdin"
  ; "tests/stdlib/io/blank_line"
  ; "tests/stdlib/io/flush"
  ; "tests/stdlib/io/using"
  ; "tests/stdlib/io/lines"
  ; "tests/stdlib/io/lines_to_end"
  ; "tests/stdlib/effects/iterator"
  ; "tests/stdlib/effects/for_iterator"
  ; "tests/stdlib/effects/iterator_suspends"
  ; "tests/stdlib/effects/transform_imported"
  ; "tests/core/control/for_c"
  ; "tests/core/operators/comparison"
  ; "tests/core/operators/compound_assign"
  ; "tests/core/operators/compound_target"
  ; "tests/core/operators/unary_minus"
  ; "tests/core/type_annotations/var_annot"
  ; "tests/core/type_annotations/fn_annot"
  ; "tests/core/type_annotations/mixed_annot"
  ; "tests/core/strings/concat"
  ; "tests/core/functions/fib"
  ; "tests/core/functions/tail_call_deep"
  ; "tests/core/functions/greeting"
  ; "tests/core/functions/return"
  ; "tests/core/functions/closure"
  ; "tests/core/functions/forward_calls_stay_pure"
  ; "tests/core/functions/shadowed_generic"
  ; "tests/core/functions/generic_captures"
  ; "tests/core/functions/generic_captures_bounded"
  ; "tests/core/functions/lambda_param_imported_type"
  ; "tests/core/functions/evaluation_order"
  ; "tests/core/functions/recursion/plain"
  ; "tests/core/functions/recursion/plain_typed_param"
  ; "tests/core/functions/recursion/mutual"
  ; "tests/core/functions/recursion/nested"
  ; "tests/core/functions/recursion/generic"
  ; "tests/core/functions/recursion/throws"
  ; "tests/core/functions/recursion/control"
  ; "tests/core/functions/recursion/static_value"
  ; "tests/core/functions/recursion/static_value_same_key"
  ; "tests/core/functions/recursion/method"
  ; "tests/core/functions/inline/not_marked"
  ; "tests/core/functions/inline/marked"
  ; "tests/core/functions/inline/argument_order"
  ; "tests/core/functions/inline/members"
  ; "tests/core/functions/inline/local_of_same_name"
  ; "tests/types/inference/annotations"
  ; "tests/types/inference/local_named_like_method"
  ; "tests/types/inference/method_lambda_param"
  ; "tests/types/inference/numeric_defaulting"
  ; "tests/types/inference/polymorphism"
  ; "tests/types/inference/float_math"
  ; "tests/types/inference/higher_order"
  ; "tests/types/expected/var_annotation"
  ; "tests/types/expected/return_type"
  ; "tests/types/expected/argument"
  ; "tests/types/expected/field"
  ; "tests/types/expected/open_argument"
  ; "tests/types/expected/function_value"
  ; "tests/types/expected/written_key"
  ; "tests/types/expected/discarded_return_param"
  ; "tests/types/expected/lambda"
  ; "tests/types/expected/trait_payload"
  ; "tests/types/expected/associated_argument"
  ; "tests/reflection/typeof_exprs"
  ; "tests/reflection/typeof_primitives"
  ; "tests/reflection/typeof_fn"
  ; "tests/reflection/typeof_pack"
  ; "tests/effects/rows/inferred_rows"
  ; "tests/effects/rows/builtin_in_effectful_fn"
  ; "tests/effects/rows/inferred_polymorphic"
  ; "tests/effects/rows/row_variable"
  ; "tests/effects/rows/map_over_effects"
  ; "tests/effects/rows/row_extension"
  ; "tests/effects/rows/returned_closure"
  ; "tests/effects/rows/row_argument"
  ; "tests/effects/rows/trait_row_argument"
  ; "tests/effects/effect_handler_shape"
  ; "tests/effects/with_binds_several"
  ; "tests/effects/handler_captures_by_reference"
  ; "tests/effects/log"
  ; "tests/effects/handler"
  ; "tests/effects/methods"
  ; "tests/effects/bound_through_the_key"
  ; "tests/effects/generic_unmarked"
  ; "tests/effects/working_example"
  ; "tests/effects/resume_returns_block_value"
  ; "tests/effects/ctl_and_unmarked_in_one_effect"
  ; "tests/effects/throw_fresh_result"
  ; "tests/effects/straight_line"
  ; "tests/effects/ask"
  ; "tests/effects/delim"
  ; "tests/effects/flip"
  ; "tests/effects/recover"
  ; "tests/effects/nested_return"
  ; "tests/effects/two_runs_one_expr"
  ; "tests/effects/suspend_in_record"
  ; "tests/effects/suspend_in_field_assign"
  ; "tests/effects/run_value/two_in_one_expr"
  ; "tests/effects/run_value/value"
  ; "tests/effects/run_value/unit_body"
  ; "tests/effects/run_value/arm_answers"
  ; "tests/effects/multi_handle/multi_handle"
  ; "tests/effects/generic/shared_param"
  ; "tests/effects/named_handler_generic"
  ; "tests/effects/match/resume_in_match"
  ; "tests/effects/match/return_in_match"
  ; "tests/effects/match/suspend_in_scrutinee"
  ; "tests/effects/logic/simple_guard"
  ; "tests/effects/logic/multi_guard"
  ; "tests/effects/return_in_converted_loop"
  ; "tests/effects/suspend_in_logical"
  ; "tests/effects/suspend_in_logical_nested"
  ; "tests/effects/suspend_in_logical_while"
  ; "tests/effects/suspend_in_while_condition"
  ; "tests/effects/suspend_in_variant"
  ; "tests/effects/suspend_in_condition"
  ; "tests/effects/suspend_in_tuple_destructure"
  ; "tests/effects/exception/exception"
  ; "tests/effects/generic/generic"
  ; "tests/effects/generic/written_row"
  ; "tests/effects/run_value/statements_then_value"
  ; "tests/effects/multi_handle/differing_arms"
  ; "tests/effects/stream/stream"
  ; "tests/effects/loop_exits"
  ; "tests/effects/recursive_copy"
  ; "tests/effects/expression_splits"
  ; "tests/effects/named_handler_in_copy"
  ; "tests/effects/two_controlling_effects"
  ; "tests/effects/generic/nested"
  ; "tests/effects/break_in_converted_loop"
  ; "tests/effects/continue_in_converted_loop"
  ; "tests/effects/resume_through_run"
  ; "tests/effects/split_in_function_value"
  ; "tests/effects/defer_before_split"
  ; "tests/effects/inner_run_suspends_outward"
  ; "tests/effects/handler/arm_reaches_outer"
  ; "tests/effects/multishot_sequel"
  ; "tests/effects/abandon_through_run"
  ; "tests/effects/abort_under_conversion"
  ; "tests/effects/nested_aborts"
  ; "tests/effects/valued_handler_function_value"
  ; "tests/effects/return_after_resume"
  ; "tests/effects/return_out_of_run"
  ; "tests/effects/return_in_inner_ctl_run"
  ; "tests/effects/return_past_arm_defer"
  ; "tests/effects/return_past_outer_ctl_run"
  ; "tests/effects/return_in_inner_run"
  ; "tests/effects/generic/nested_relay"
  ; "tests/effects/generic/nested_relay_fn"
  ; "tests/effects/abort_after_resumption"
  ; "tests/effects/suspend_in_resume"
  ; "tests/effects/method_takes_control"
  ; "tests/effects/continuations_differ"
  ; "tests/effects/nested_deep"
  ; "tests/effects/deferred/deferred"
  ; "tests/effects/discontinue/discontinue"
  ; "tests/effects/final/abort"
  ; "tests/effects/final/in_loop"
  ; "tests/core/defer/defer_effect"
  ; "tests/core/defer/defer_in_converted_fn"
  ; "tests/core/defer/defer_in_run"
  ; "tests/core/defer/defer_multishot"
  ; "tests/core/defer/defer_multishot_abort"
  ; "tests/core/defer/defer_performs_effect"
  ; "tests/effects/fn_values/closure_in_arm"
  ; "tests/effects/fn_values/spawn"
  ; "tests/effects/fn_values/nested_spawn"
  ; "tests/effects/fn_values/captures_assigned"
  ; "tests/effects/fn_values/scheduled_tasks"
  ; "tests/effects/fn_values/stored_task"
  ; "tests/effects/stored_tasks/all"
  ; "tests/effects/stored_tasks/race"
  ; "tests/effects/stored_tasks/scope_start"
  ; "tests/effects/stored_tasks/through_operation"
  ; "tests/effects/fn_values/made_outside_any_run"
  ; "tests/effects/fn_values/answered_where_called"
  ; "tests/effects/fn_values/twice_one_instance"
  ; "tests/effects/nested_functions/abort"
  ; "tests/effects/nested_functions/as_value"
  ; "tests/effects/nested_functions/async"
  ; "tests/effects/nested_functions/captures"
  ; "tests/effects/nested_functions/ctl"
  ; "tests/effects/nested_functions/deeper"
  ; "tests/effects/nested_functions/from_sibling"
  ; "tests/effects/nested_functions/generic"
  ; "tests/effects/nested_functions/generic_outer"
  ; "tests/effects/nested_functions/handler_at_call"
  ; "tests/effects/nested_functions/in_copied"
  ; "tests/effects/nested_functions/in_lambda"
  ; "tests/effects/nested_functions/in_method"
  ; "tests/effects/nested_functions/in_run"
  ; "tests/effects/nested_functions/recursive"
  ; "tests/effects/nested_functions/same_name"
  ; "tests/effects/nested_functions/shadows_top_level"
  ; "tests/effects/nested_functions/spawning"
  ; "tests/effects/nested_functions/throw"
  ; "tests/effects/nested_functions/two_runs"
  ; "tests/effects/fn_values/calls_named_twice"
  ; "tests/effects/fn_values/trait_object"
  ; "tests/effects/named_ctl_handler"
  ; "tests/effects/meta_once"
  ; "tests/effects/processed_once"
  ; "tests/effects/direct/captured_and_root"
  ; "tests/effects/direct/reads_run_local"
  ; "tests/effects/direct/named_handler"
  ; "tests/effects/direct/function_value_kept"
  ; "tests/effects/direct/beside_abort"
  ; "tests/effects/continuation_row"
  ; "tests/effects/defaulted/never_throws"
  ; "tests/effects/defaulted/named_function"
  ; "tests/effects/handler/in_type"
  ; "tests/effects/abort/abort"
  ; "tests/effects/abort/shape"
  ; "tests/effects/abort/named"
  ; "tests/effects/abort/aborted_at"
  ; "tests/effects/prompt/return_crossing"
  ; "tests/effects/prompt/named_handler"
  ; "tests/effects/prompt/named_handler_resumes"
  ; "tests/effects/defaulted/joins_later_throw"
  ; "tests/effects/methods/suspending_receiver"
  ; "tests/effects/discontinue/nested_after_outer"
  ; "tests/effects/root/root_shaped"
  ; "tests/effects/root/scheduler_throws_outward"
  ; "tests/effects/fn_values/two_runs_one_value"
  ; "tests/effects/outer_resumes_inner_twice"
  ; "tests/effects/loop_taking_control_outward"
  ; "tests/effects/loop_calling_copy"
  ; "tests/effects/recursion_calling_copy"
  ; "tests/effects/loop_copy_two_keys"
  ; "tests/effects/result_settles_key"
  ; "tests/stdlib/attempt"
  ; "tests/stdlib/rethrow"
  ; "tests/stdlib/iterator"
  ; "tests/stdlib/block_on"
  ; "tests/stdlib/async/scopes"
  ; "tests/stdlib/iter/yield"
  ; "tests/stdlib/async/waiting"
  ; "tests/stdlib/io/files_and_dirs"
  ; "tests/stdlib/os/process_effects"
  ; "tests/stdlib/os/cli"
  ; "tests/stdlib/net/loopback"
  ; "tests/stdlib/test/bench"
  ; "tests/stdlib/encoding/digests"
  ; "tests/effects/fn_values/in_list"
  ; "tests/effects/fn_values/in_tuple"
  ; "tests/effects/fn_values/multishot_closure"
  ; "tests/effects/fn_values/named_as_value"
  ; "tests/effects/fn_values/suspending_closure"
  ; "tests/effects/fn_values/through_index"
  ; "tests/effects/fn_values/wider_row"
  ; "tests/effects/fn_values/wider_row_nested"
  ; "tests/meta/processed/types"
  ; "tests/meta/processed/operation"
  ; "tests/meta/processed/fresh_declare"
  ; "tests/meta/dump_code/generated"
  ; "tests/meta/dump_code/instances"
  ; "tests/effects/named_import/main"
  ; "tests/effects/qualified_op/main"
  ; "tests/effects/handled_in_import/main"
  ; "tests/effects/discontinue/signal"
  ; "tests/effects/async/interleaved"
  ; "tests/effects/async/async"
  ; "tests/core/arrays/basics"
  ; "tests/core/arrays/identity"
  ; "tests/core/arrays/methods"
  ; "tests/core/lists/index_access"
  ; "tests/core/lists/index_assign"
  ; "tests/core/lists/list"
  ; "tests/core/lists/list_methods"
  ; "tests/core/collections/user_container"
  ; "tests/core/collections/set"
  ; "tests/core/collections/map"
  ; "tests/core/collections/narrowing"
  ; "tests/core/strings/string_methods"
  ; "tests/core/strings/escapes"
  ; "tests/core/syntax/trailing_comma"
  ; "tests/core/syntax/block_comment"
  ; "tests/core/syntax/doc_comment"
  ; "tests/core/syntax/module_doc"
  ; "tests/core/strings/string_index"
  ; "tests/core/chars/basics"
  ; "tests/core/chars/unicode"
  ; "tests/core/operators/not_index"
  ; "tests/core/operators/structural_equality"
  ; "tests/core/operators/bounded_param"
  ; "tests/core/operators/partial_ord"
  ; "tests/core/tuples/tuple_basic"
  ; "tests/reflection/typeof_tuple"
  ; "tests/core/tuples/typed"
  ; "tests/core/tuples/destructure"
  ; "tests/core/for_tuple/for_tuple"
  ; "tests/core/records/structural"
  ; "tests/reflection/typeof_record"
  ; "tests/reflection/shape_product"
  ; "tests/reflection/shape_recursive"
  ; "tests/reflection/shape_sum"
  ; "tests/reflection/shape_sum_payload"
  ; "tests/reflection/field_types"
  ; "tests/reflection/shape_scalar"
  ; "tests/core/math/modulus"
  ; "tests/stdlib/list/list"
  ; "tests/stdlib/array/filled"
  ; "tests/stdlib/array/slice"
  ; "tests/stdlib/list/effectful"
  ; "tests/core/lambdas/basics"
  ; "tests/core/lambdas/trailing"
  ; "tests/core/lambdas/trailing_no_parens"
  ; "tests/core/lambdas/trailing_beside_fields"
  ; "tests/core/lambdas/trailing_method"
  ; "tests/core/lambdas/method_brace_not_match"
  ; "tests/core/lambdas/trailing_arity"
  ; "tests/core/lambdas/trailing_arity_method"
  ; "tests/core/lambdas/trailing_named"
  ; "tests/core/ufcs/basics"
  ; "tests/core/ufcs/impl_wins"
  ; "tests/core/ufcs/with_lambda"
  ; "tests/core/ufcs/imported/main"
  ; "tests/stdlib/fallible/fallible"
  ; "tests/core/strings/string_slice"
  ; "tests/core/slices/overload"
  ; "tests/core/embed/embed"
  ; "tests/core/defer/defer_return"
  ; "tests/core/defer/defer_scope"
  ; "tests/core/defer/defer_handles_failure"
  ; "tests/core/defer/defer_suspends_on_unwind"
  ; "tests/core/resolution/symbol_res"
  ; "tests/core/resolution/hoisting"
  ; "tests/core/builtins/print_value"
  ; "tests/core/variadic/basics"
  ; "tests/core/variadic/generic"
  ; "tests/core/variadic/packs/basics"
  ; "tests/core/variadic/packs/empty"
  ; "tests/core/variadic/packs/through_fn"
  ; "tests/core/variadic/packs/written"
  ; "tests/core/variadic/packs/erased"
  ; "tests/core/variadic/packs/tuple"
  ; "tests/core/variadic/packs/tuple_empty"
  ; "tests/core/variadic/packs/collect"
  ; "tests/core/variadic/packs/collect_generic"
  ; "tests/core/variadic/packs/spread"
  ; "tests/core/variadic/packs/spread_roundtrip"
  ; "tests/core/variadic/packs/spread_method"
  ; "tests/core/variadic/packs/spread_impl_method"
  ; "tests/core/variadic/packs/impl_pack"
  ; "tests/core/variadic/packs/spelling"
  ; "tests/core/variadic/packs/impl_trait_args"
  ; "tests/core/variadic/packs/action"
  ; "tests/reflection/typeof_effect_transitive"
  ; "tests/reflection/typeof_effect_multi"
  ; "tests/reflection/typeof_effect_fn_vs_ctl"
  ; "tests/reflection/typeof_effect_ctl"
  ; "tests/core/defer/defer_lifo"
  ; "tests/core/defer/defer_basic"
  ; "tests/core/slices/slice_range"
  ; "tests/reflection/typeof_slice"
  ; "tests/reflection/typeof_enum"
  ; "tests/core/structs/struct_dot_assign"
  ; "tests/core/structs/field_over_local"
  ; "tests/core/structs/field_call"
  ; "tests/core/flat/copy"
  ; "tests/core/flat/boundaries"
  ; "tests/core/flat/nested"
  ; "tests/core/flat/sum"
  ; "tests/core/flat/generic"
  ; "tests/core/flat/self_through_plain"
  ; "tests/core/flat/method_self_copy"
  ; "tests/core/flat/index_copy"
  ; "tests/core/flat/array_copies"
  ; "tests/core/references/address_of"
  ; "tests/core/references/deref"
  ; "tests/core/references/auto_deref"
  ; "tests/core/references/values"
  ; "tests/core/references/never_null"
  ; "tests/core/references/receivers"
  ; "tests/core/references/self_written"
  ; "tests/core/references/index_mut"
  ; "tests/core/references/index_in_place"
  ; "tests/core/references/traits"
  ; "tests/core/references/shown"
  ; "tests/core/references/through_effects"
  ; "tests/core/references/quoted"
  ; "tests/core/enums/wildcard"
  ; "tests/core/enums/unit_variants"
  ; "tests/stdlib/automata/dfa/dfa"
  ; "tests/stdlib/automata/nfa/nfa"
  ; "tests/stdlib/regex/regex/regex"
  ; "tests/effects/generic/row_in_list_literal"
  ; "tests/effects/generic/row_in_type_argument"
  ; "tests/effects/generic/row_through_index"
  ; "tests/effects/generic/nested_in_generic"
  ; "tests/effects/generic/row_argument_generalized"
  ; "tests/core/operators/precedence"
  ; "tests/core/operators/logical_symbols"
  ; "tests/core/operators/logical"
  ; "tests/core/functions/trailing_foreach"
  ; "tests/core/functions/trailing_after_args"
  ; "tests/core/functions/trailing_it"
  ; "tests/core/builtins/ord"
  ; "tests/core/builtins/conversions"
  ; "tests/core/builtins/chr"
  ; "tests/core/builtins/int_float"
  ; "tests/effects/forward_call_keeps_own_row"
  ; "tests/effects/callee_checked_after_statement"
  ; "tests/effects/callee_checked_across_statement"
  ; "tests/stdlib/iterable/iterable"
  ; "tests/stdlib/hashmap/hashmap"
  ; "tests/stdlib/hashset/hashset"
  ; "tests/core/strings/string_starts_ends"
  ; "tests/core/strings/string_ordering"
  ; "tests/core/strings/case"
  ; "tests/core/strings/parse"
  ; "tests/core/strings/split_str"
  ; "tests/stdlib/string/string"
  ; "tests/stdlib/string/long"
  ; "tests/stdlib/format/collections"
  ; "tests/stdlib/format/structure"
  ; "tests/stdlib/format/debug_fallback"
  ; "tests/stdlib/format/written"
  ; "tests/stdlib/format/numbers"
  ; "tests/stdlib/format/static"
  ; "tests/stdlib/iter/adapters"
  ; "tests/stdlib/iter/lazy_lines"
  ; "tests/stdlib/algo/sort"
  ; "tests/stdlib/algo/stable"
  ; "tests/stdlib/algo/search"
  ; "tests/stdlib/utf8/invalid"
  ; "tests/stdlib/buffer/in_memory"
  ; "tests/stdlib/encoding/hex_base64"
  ; "tests/stdlib/encoding/codec"
  ; "tests/stdlib/encoding/json"
  ; "tests/stdlib/encoding/toml"
  ; "tests/stdlib/encoding/round_trip"
  ; "tests/stdlib/encoding/generic"
  ; "tests/core/syntax/radix_literals"
  ; "tests/core/syntax/exponent_literals"
  ; "tests/stdlib/stringbuilder/stringbuilder"
  ; "tests/core/traits/written_target"
  ; "tests/core/traits/impl_bound_met"
  ; "tests/core/traits/bound_target"
  ; "tests/core/traits/documented_bound"
  ; "tests/core/traits/super_args"
  ; "tests/core/traits/super_self"
  ; "tests/core/traits/bound_generic_impl"
  ; "tests/core/traits/bound_in_tuple_binding"
  ; "tests/core/traits/literal_meets_bound"
  ; "tests/core/traits/scope/named"
  ; "tests/core/traits/scope/whole"
  ; "tests/core/traits/scope/aliased"
  ; "tests/core/traits/scope/declared"
  ; "tests/core/traits/scope/falls_back"
  ; "tests/stdlib/to/to"
  ; "tests/stdlib/tryto/tryto"
  ; "tests/reflection/typeof_type_name"
  ; "tests/core/modules/module_statements/main"
  ; "tests/meta/01_basic/basic"
  ; "tests/meta/01_basic/nested"
  ; "tests/meta/01_basic/display_in_meta"
  ; "tests/meta/prune/meta_only_function"
  ; "tests/meta/prune/unreferenced_impl"
  ; "tests/meta/02_gen/basic"
  ; "tests/meta/02_gen/env"
  ; "tests/meta/02_gen/gen_meta"
  ; "tests/meta/02_gen/gen_symbol"
  ; "tests/meta/02_gen/greeting"
  ; "tests/meta/02_gen/nested"
  ; "tests/meta/02_gen/promote"
  ; "tests/meta/02_gen/reify_enum_payload"
  ; "tests/meta/02_gen/reify_enum_struct_variant"
  ; "tests/meta/02_gen/reify_enum_unit"
  ; "tests/meta/02_gen/reify_generic_struct"
  ; "tests/meta/02_gen/reify_list"
  ; "tests/meta/02_gen/reify_nested"
  ; "tests/meta/02_gen/reify_record"
  ; "tests/meta/02_gen/reify_record_anonymous"
  ; "tests/meta/02_gen/reify_struct"
  ; "tests/meta/02_gen/reify_tuple_destructure"
  ; "tests/meta/02_gen/reify_tuple_field"
  ; "tests/meta/02_gen/shadowed_local"
  ; "tests/meta/02_gen/sub1"
  ; "tests/meta/03_derive/basic"
  ; "tests/meta/03_derive/deriver_below"
  ; "tests/meta/03_derive/gen_in_helper"
  ; "tests/meta/04_functions/dyn_fib"
  ; "tests/meta/04_functions/static_fib"
  ; "tests/meta/05_order/01_basic"
  ; "tests/meta/05_order/02_nested"
  ; "tests/meta/05_order/03_never"
  ; "tests/meta/05_order/04_recursion"
  ; "tests/meta/05_order/05_mutual_recursion"
  ; "tests/meta/05_order/06_body_order"
  ; "tests/meta/05_order/07_type_mono"
  ; "tests/meta/05_order/08_static_invoke"
  ; "tests/meta/05_order/09_dyn_invoke"
  ; "tests/meta/05_order/10_box"
  ; "tests/meta/05_order/11_buf"
  ; "tests/meta/05_order/12_methods"
  ; "tests/meta/05_order/13_gen_call"
  ; "tests/meta/05_order/14_gen_body"
  ; "tests/meta/05_order/15_gen_local"
  ; "tests/meta/05_order/16_gen_after"
  ; "tests/meta/05_order/19_gen_static_arg"
  ; "tests/meta/05_order/20_comptime_mutual"
  ; "tests/meta/05_order/21_demand_order"
  ; "tests/meta/05_order/22_demand_order_reverse"
  ; "tests/meta/05_order/23_meta_in_loop"
  ; "tests/meta/05_order/24_call_in_loop"
  ; "tests/meta/05_order/25_meta_in_lambda"
  ; "tests/meta/05_order/26_unreached_type"
  ; "tests/meta/05_order/27_meta_reaches_fn"
  ; "tests/meta/05_order/29_operator_reached"
  ; "tests/meta/06_modules/circular/main"
  ; "tests/meta/06_modules/derive_across/main"
  ; "tests/meta/06_modules/derive_across_selective/main"
  ; "tests/meta/06_modules/first_reference/main"
  ; "tests/meta/06_modules/gen_export/main"
  ; "tests/meta/06_modules/import_order/main"
  ; "tests/meta/06_modules/imported_once/main"
  ; "tests/meta/06_modules/comptime_across/main"
  ; "tests/meta/06_modules/comptime_two_importers/main"
  ; "tests/meta/06_modules/unreached_fn/main"
  ; "tests/meta/06_modules/unreached_generic/main"
  ; "tests/meta/06_modules/unused_import/main"
  ; "tests/meta/07_unreached/alias_generated"
  ; "tests/meta/07_unreached/depends_on_meta"
  ; "tests/meta/07_unreached/generated_later"
  ; "tests/meta/07_unreached/unreached_not_checked"
  ; "tests/meta/05_order/28_const_args"
  ; "tests/meta/code/fold"
  ; "tests/meta/code/derive_eq"
  ; "tests/meta/code/helper"
  ; "tests/meta/code/outside_meta"
  ; "tests/meta/code/generic"
  ; "tests/meta/syntax/inspect"
  ; "tests/meta/syntax/by_hand"
  ; "tests/meta/syntax/record_from_list"
  ; "tests/meta/syntax/statements"
  ; "tests/meta/syntax/type_splice"
  ; "tests/meta/splice/gen_code_expr"
  ; "tests/meta/splice/gen_code_stmts"
  ; "tests/meta/splice/gen_code_decl"
  ; "tests/meta/splice/meta_expr"
  ; "tests/meta/splice/meta_expr_value_param"
  ; "tests/meta/splice/meta_expr_expected"
  ; "tests/meta/splice/meta_expr_nested"
  ; "tests/meta/splice/gen_call_value"
  ; "tests/meta/traits/meta_in_trait"
  ; "tests/meta/traits/per_instance"
  ; "tests/meta/traits/open_param"
  ; "tests/meta/traits/effect_handler"
  ; "tests/reflection/typeof_value"
  ; "tests/meta/params/typeof_param"
  ; "tests/meta/params/type_param_value"
  ; "tests/meta/params/typeof_compound"
  ; "tests/meta/declof/fn"
  ; "tests/meta/declof/keyed"
  ; "tests/meta/declof/generic_type"
  ; "tests/meta/declof/trait"
  ; "tests/meta/declof/processed"
  ; "tests/meta/declof/pruned"
  ; "tests/meta/declof/static_param"
  ; "tests/meta/declof/flat"
  ; "tests/meta/declof/qualified/main"
  ; "tests/meta/declof/dynamic"
  ; "tests/meta/declof/outside_meta"
  ; "tests/meta/declof/generic"
  ; "tests/meta/implements/implements"
  ; "tests/meta/implements/own_name"
  ; "tests/meta/implements/at_runtime"
  ; "tests/meta/effects_of/at_runtime"
  ; "tests/meta/implements/generic"
  ; "tests/meta/syntax/round_trip"
  ; "tests/meta/syntax/printer"
  ; "tests/meta/moduleof/main"
  ; "tests/meta/moduleof/helper_fn"
  ; "tests/meta/moduleof/outside_meta"
  ; "tests/meta/derive/two_traits"
  ; "tests/meta/attributes/fields"
  ; "tests/meta/attributes/variants"
  ; "tests/meta/attributes/arguments"
  ; "tests/meta/attributes/without_derive"
  ; "tests/meta/attributes/declarations"
  ; "tests/meta/attributes/doc_comments"
  ; "tests/meta/attributes/module_doc"
  ; "tests/core/records/nominal"
  ; "tests/core/records/forward_field"
  ; "tests/core/records/recursive_field"
  ; "tests/core/records/recursive_generic"
  ; "tests/core/records/mutual_fields"
  ; "tests/core/records/effectful_field"
  ; "tests/core/enums/tuple_variants"
  ; "tests/core/enums/struct_variants"
  ; "tests/core/enums/match_expr"
  ; "tests/core/enums/match_expr_conditions"
  ; "tests/core/enums/match_expr_effect"
  ; "tests/core/enums/match_expr_block_value"
  ; "tests/core/enums/match_expr_order"
  ; "tests/types/gadt/query"
  ; "tests/types/gadt/main"
  ; "tests/types/gadt/accumulator"
  ; "tests/types/gadt/pair"
  ; "tests/types/gadt/match_expr"
  ; "tests/types/gadt/self_call_in_generic_args"
  ; "tests/operators/vec2_add"
  ; "tests/operators/operator_mul"
  ; "tests/operators/operator_eq"
  ; "tests/operators/operator_chain"
  ; "tests/operators/bitwise"
  ; "tests/operators/operator_in_fn"
  ; "tests/operators/compound_assign"
  ; "tests/operators/traits/vec2_add"
  ; "tests/operators/traits/asymmetric"
  ; "tests/operators/traits/bitwise"
  ; "tests/operators/traits/equality"
  ; "tests/operators/traits/indexing"
  ; "tests/operators/traits/generic_bound"
  ; "tests/operators/traits/derive_eq"
  ; "tests/operators/traits/tuple_eq"
  ; "tests/core/traits/basic_impl/main"
  ; "tests/core/traits/multiple_impls/main"
  ; "tests/core/traits/inherent/main"
  ; "tests/core/traits/generic_impl_two_methods/main"
  ; "tests/core/traits/generic_impl_operator/main"
  ; "tests/core/traits/try_from/main"
  ; "tests/core/traits/associated"
  ; "tests/core/traits/impl_after_use"
  ; "tests/core/traits/in_type/in_type"
  ; "tests/core/traits/in_type/documented"
  ; "tests/core/traits/in_type/documented_type"
  ; "tests/core/traits/in_type/local_display"
  ; "tests/core/traits/associated_builtin"
  ; "tests/core/traits/associated_type"
  ; "tests/core/traits/supertrait"
  ; "tests/core/traits/bounded_impl"
  ; "tests/core/traits/bound_in_lambda"
  ; "tests/core/traits/bounded_generic_in_lambda"
  ; "tests/core/traits/dyn/bounded_impl"
  ; "tests/core/records/empty_literal"
  ; "tests/core/traits/builtin_receiver/main"
  ; "tests/core/static_params/type_params/main"
  ; "tests/core/static_params/type_reuse/main"
  ; "tests/core/static_params/parameterized_types/main"
  ; "tests/core/static_params/parameterized_sums/main"
  ; "tests/core/static_params/value_params/main"
  ; "tests/core/static_params/mixed_params/main"
  ; "tests/core/traits/trait_bound/main"
  ; "tests/core/static_params/inferred_constraints/main"
  ; "tests/core/static_params/element_generic/main"
  ; "tests/meta/params/func"
  ; "tests/effects/nested_control/run_in_if"
  ; "tests/effects/nested_control/run_in_while"
  ; "tests/effects/nested_control/run_in_match"
  ; "tests/effects/nested_control/op_only_in_match"
  ; "tests/effects/nested_decls/handler_in_block"
  ; "tests/effects/nested_decls/variadic_in_block"
  ; "tests/core/defer/defer_in_match_arm"
  ; "tests/core/resolution/hoisting_in_match_arm"
  ; "tests/core/types/local_type_per_function"
  ; "tests/core/types/copies"
  ; "tests/core/types/local_recursive"
  ; "tests/core/types/unit_literal"
  ; "tests/core/types/empty_type"
  ; "tests/core/types/empty_type_impl"
  ; "tests/core/traits/dyn/binding"
  ; "tests/core/traits/dyn/param"
  ; "tests/core/traits/dyn/collection"
  ; "tests/core/traits/dyn/returned"
  ; "tests/core/traits/dyn/effect"
  ; "tests/core/traits/dyn/effect_resumes"
  ; "tests/core/traits/dyn/method_arg"
  ; "tests/core/traits/dyn/list_param"
  ; "tests/core/traits/dyn/field"
  ; "tests/core/traits/dyn/supertrait"
  ; "tests/core/traits/dyn/meets_bound"
  ; "tests/core/traits/dyn/target"
  ; "tests/core/traits/dyn/equal"
  ; "tests/core/traits/dyn/equal_impl"
  ; "tests/core/modules/local_binders/main"
  ; "tests/core/modules/callee_stays_pure/main"
  ; "tests/core/modules/entry_var_shadowed/main"
  ; "tests/core/static_params/shadowed_value_param"
  ; "tests/core/static_params/variant_values"
  ; "tests/core/static_params/variant_type_param"
  ; "tests/core/static_params/variant_across/main"
  ; "tests/core/static_params/compound_values"
  ; "tests/core/static_params/mutated_value"
  ; "tests/core/static_params/folded_equality"
  ; "tests/core/static_params/instance_calls_stay_pure"
  ; "tests/core/static_params/generic_values"
  ; "tests/core/static_params/nested/comptime_in_function"
  ; "tests/core/static_params/nested/comptime_in_method"
  ]

(* Programs that must be rejected, and the diagnostics they must produce. *)
let error_cases =
  [ "tests/core/variadic/errors/not_last"
  ; "tests/core/functions/inline/errors/recursive"
  ; "tests/core/functions/inline/errors/mutual"
  ; "tests/core/control/errors/break_outside_loop"
  ; "tests/core/control/errors/continue_outside_loop"
  ; "tests/core/defer/errors/defer_cannot_fail"
  ; "tests/core/variadic/packs/errors/wrong_arity"
  ; "tests/core/variadic/packs/errors/wrong_type"
  ; "tests/core/variadic/packs/errors/not_last"
  ; "tests/core/variadic/packs/errors/mixed_pool"
  ; "tests/core/variadic/packs/errors/empty_arguments"
  ; "tests/core/variadic/packs/errors/bare_pack"
  ; "tests/core/variadic/packs/errors/spread_array"
  ; "tests/core/variadic/packs/errors/spread_arity"
  ; "tests/core/variadic/packs/errors/spread_not_last"
  ; "tests/core/variadic/packs/errors/tuple_not_pack"
  ; "tests/core/variadic/packs/errors/spread_not_pack"
  ; "tests/core/variadic/packs/errors/impl_missing_dots"
  ; "tests/core/variadic/packs/errors/impl_stray_dots"
  ; "tests/core/lambdas/errors/unnamed_pair"
  ; "tests/core/lambdas/errors/naked_arrow"
  ; "tests/core/type_annotations/errors/arrow_return"
  ; "tests/core/types/errors/empty_type_field"
  ; "tests/core/types/errors/written_arguments"
    (* Inference never produces a trait object; only a written type asks for one. *)
  ; "tests/core/traits/errors/inferred_trait_object"
  ; "tests/core/traits/errors/not_an_implementer"
  ; "tests/core/traits/errors/impl_row_inferred"
  ; "tests/core/traits/errors/impl_bound_unmet"
  ; "tests/core/traits/in_type/errors/declared_twice"
  ; "tests/core/traits/errors/object_needs_receiver"
  ; "tests/core/lambdas/errors/trailing_comma"
  ; "tests/core/embed/errors/missing"
  ; "tests/effects/generic/errors/one_type"
  ; "tests/effects/generic/errors/written_row_arity"
  ; "tests/effects/generic/errors/unconstrained_at_call"
  ; "tests/effects/generic/errors/two_instantiations"
  ; "tests/effects/generic/errors/written_row_mismatch"
  ; "tests/effects/errors/arm_settles_op_param"
  ; "tests/effects/errors/arm_settles_op_row"
  ; "tests/effects/errors/arm_ties_op_param"
  ; "tests/effects/errors/effect_param_in_row"
  ; "tests/core/ufcs/errors/arity"
  ; "tests/meta/02_gen/errors/reify_fn"
  ; "tests/meta/02_gen/errors/reify_object"
  ; "tests/meta/03_derive/errors/gen_at_runtime"
  ; "tests/meta/03_derive/errors/gen_in_comptime"
  ; "tests/meta/03_derive/errors/use_before_derive"
  ; "tests/meta/04_functions/errors/meta_fn"
  ; "tests/meta/05_order/17_gen_before"
  ; "tests/meta/05_order/18_gen_before_top"
  ; "tests/meta/05_order/errors/distinct_instances"
  ; "tests/meta/05_order/errors/double_demotion"
  ; "tests/meta/05_order/errors/dynamic_in_meta"
  ; "tests/meta/05_order/errors/meta_calls_walking"
  ; "tests/meta/05_order/errors/top_level_var_in_meta"
  ; "tests/meta/05_order/errors/static_arg_in_meta"
  ; "tests/meta/05_order/errors/meta_type_without_args"
  ; "tests/meta/05_order/errors/value_type_without_args"
  ; "tests/meta/07_unreached/errors/instance_mismatch"
  ; "tests/core/functions/errors/duplicate_fn"
  ; "tests/core/types/errors/duplicate_type"
  ; "tests/meta/02_gen/errors/duplicate_generated"
  ; "tests/core/traits/errors/self_method_on_type"
  ; "tests/meta/derive/errors/no_deriver"
  ; "tests/meta/derive/errors/two_derivers"
  ; "tests/meta/attributes/errors/not_a_literal"
  ; "tests/meta/attributes/errors/not_a_declaration"
  ; "tests/meta/attributes/errors/doc_not_a_declaration"
  ; "tests/core/syntax/errors/unterminated_block_comment"
  ; "tests/reflection/errors/no_such_name"
  ; "tests/meta/code/errors/run_time_quote_in_meta"
  ; "tests/meta/code/errors/quoting_at_runtime"
  ; "tests/meta/code/errors/not_a_name"
  ; "tests/meta/syntax/errors/wrong_kind"
  ; "tests/meta/splice/errors/expr_none"
  ; "tests/meta/splice/errors/expr_two"
  ; "tests/meta/splice/errors/expr_stmt"
  ; "tests/meta/splice/errors/sig_in_body"
  ; "tests/meta/traits/errors/stmt_in_trait"
  ; "tests/meta/traits/errors/missing_generated"
  ; "tests/meta/traits/errors/duplicate_generated"
  ; "tests/meta/declof/errors/unkeyed"
  ; "tests/meta/declof/errors/self"
  ; "tests/meta/declof/errors/not_a_decl"
  ; "tests/meta/declof/errors/dynamic_unknown"
  ; "tests/meta/moduleof/errors/not_a_module"
  ; "tests/effects/handler/errors/arm_without_outer"
  ; "tests/effects/errors/handled_twice"
  ; "tests/effects/final/errors/resumes"
  ; "tests/effects/errors/with_binds_nothing"
  ; "tests/effects/errors/ambiguous_operation"
  ; "tests/effects/errors/split_in_loop"
  ; "tests/effects/errors/arm_body_error"
  ; "tests/effects/discontinue/errors/outside_handler"
  ; "tests/effects/errors/handler_method_takes_control"
  ; "tests/effects/errors/arm_resumes_wrong_type"
  ; "tests/effects/errors/arm_unmarked_error"
  ; "tests/effects/errors/run_without_answer"
  ; "tests/effects/errors/handle_unwritten_arguments"
  ; "tests/core/records/errors/unimported_effect_in_field"
  ; "tests/core/records/errors/unknown_field_type"
  ; "tests/reflection/errors/generic_value"
  ; "tests/types/errors/mixed_numeric"
  ; "tests/types/errors/non_bool_condition"
  ; "tests/types/errors/undefined_variable"
  ; "tests/types/errors/arity"
  ; "tests/types/errors/return_mismatch"
  ; "tests/types/expected/errors/unsettled_value"
  ; "tests/types/expected/errors/unsettled_lambda"
  ; "tests/types/expected/errors/unsettled_variant"
  ; "tests/types/errors/assign_mismatch"
  ; "tests/types/errors/unknown_type"
  ; "tests/types/errors/declared_without_value"
  ; "tests/types/errors/string_comparison"
  ; "tests/effects/errors/unhandled"
  ; "tests/effects/errors/unimported_effect"
  ; "tests/effects/errors/non_exhaustive"
  ; "tests/effects/errors/no_such_operation"
  ; "tests/effects/errors/unknown_effect"
  ; "tests/effects/errors/purity_violated"
  ; "tests/effects/errors/unknown_handler"
  ; "tests/effects/errors/leaked_effect"
  ; "tests/effects/errors/pure_parameter"
  ; "tests/core/arrays/errors/mixed_elements"
  ; "tests/core/arrays/errors/not_indexable"
  ; "tests/core/arrays/errors/element_mismatch"
  ; "tests/core/collections/errors/duplicate_container"
  ; "tests/core/modules/errors/imported_type_error/main"
    (* An effect is declared where it is performed: nothing exports one, so a
       module reaches neither the operation nor the effect's own name. *)
  ; "tests/effects/errors/across_modules/main"
  ; "tests/effects/errors/ambiguous_module_operation/main"
  ; "tests/meta/02_gen/errors/ambiguous_generated_operation"
  ; "tests/core/chars/errors/not_a_string"
  ; "tests/core/chars/errors/char_is_not_a_byte"
  ; "tests/core/strings/errors/immutable"
  ; "tests/core/strings/errors/immutable_compound"
  ; "tests/core/strings/errors/split_separator"
  ; "tests/core/tuples/errors/no_such_field"
  ; "tests/core/records/errors/no_such_field"
  ; "tests/core/records/errors/local_no_such_field"
  ; "tests/core/records/errors/field_mismatch"
  ; "tests/core/flat/errors/recursive_self"
  ; "tests/core/flat/errors/recursive_mutual"
  ; "tests/core/flat/errors/recursive_generic"
  ; "tests/core/flat/errors/trait_object"
  ; "tests/core/references/errors/deref_not_reference"
  ; "tests/core/references/errors/no_index_mut"
  ; "tests/core/references/errors/receiver_mismatch"
  ; "tests/core/references/errors/reference_mismatch"
  ; "tests/core/records/errors/missing_field"
  ; "tests/core/records/errors/nominal_mismatch"
  ; "tests/core/enums/errors/not_exhaustive"
  ; "tests/core/enums/errors/no_such_variant"
  ; "tests/core/enums/errors/payload_mismatch"
  ; "tests/core/enums/errors/unimported_type"
  ; "tests/core/enums/errors/same_name_other_type"
  ; "tests/core/enums/errors/unit_parens"
  ; "tests/core/enums/errors/function_named_like_variant"
  ; "tests/core/enums/errors/not_a_sum"
  ; "tests/core/enums/errors/match_expr_arms_disagree"
  ; "tests/core/enums/errors/match_expr_not_exhaustive"
  ; "tests/core/enums/errors/match_expr_semicolon"
  ; "tests/operators/errors/duplicate"
  ; "tests/operators/errors/undeclared"
  ; "tests/core/traits/errors/incomplete"
  ; "tests/core/traits/errors/unknown_trait"
  ; "tests/core/traits/errors/duplicate"
  ; "tests/core/traits/errors/ambiguous_method"
  ; "tests/core/traits/errors/unknown_target"
  ; "tests/core/traits/errors/missing_supertrait"
  ; "tests/core/traits/errors/super_args_mismatch"
  ; "tests/core/traits/errors/super_self_missing"
  ; "tests/core/traits/errors/super_self_output"
  ; "tests/core/traits/scope/not_in_scope"
  ; "tests/core/traits/scope/errors/std_pow"
  ; "tests/core/traits/errors/no_self"
  ; "tests/core/traits/errors/no_such_method"
  ; "tests/core/traits/errors/arity"
  ; "tests/core/traits/errors/unknown_method"
  ; "tests/stdlib/format/errors/effectful_display"
  ; "tests/core/traits/errors/generic_impl_no_operator"
  ; "tests/core/traits/errors/bounded_impl_unmet"
  ; "tests/core/traits/errors/impl_signature_mismatch"
  ; "tests/core/traits/errors/impl_method_arity"
  ; "tests/core/traits/errors/impl_trait_arg_arity"
  ; "tests/core/traits/errors/impl_missing_trait_args"
  ; "tests/core/syntax/errors/derive_trailing_comma"
  ; "tests/core/static_params/errors/type_arity"
  ; "tests/core/static_params/errors/static_arity"
  ; "tests/core/static_params/errors/not_static"
  ; "tests/core/static_params/errors/static_call"
  ; "tests/core/static_params/errors/embedded_bytes"
  ; "tests/core/static_params/errors/value_type"
  ; "tests/core/static_params/errors/variant_type"
  ; "tests/core/static_params/errors/constructor_call"
  ; "tests/core/static_params/errors/custom_eq_comparison"
  ; "tests/core/static_params/errors/mismatched_comparison"
  ; "tests/core/static_params/errors/generic_value_type"
  ; "tests/types/gadt/errors/ill_typed_tree"
  ; "tests/types/gadt/errors/impossible_arm"
  ; "tests/types/gadt/errors/leaked_constraint"
  ; "tests/effects/errors/duplicate_operation"
  ; "tests/effects/errors/row_argument_kind"
  ; "tests/effects/errors/closed_row_argument"
  ; "tests/types/errors/local_type_escapes"
  ; "tests/core/modules/errors/outside_package/main"
  ; "tests/core/modules/errors/module_var/main"
  ; "tests/core/modules/errors/module_var_shadowed/main"
  ; "tests/core/modules/errors/module_var_assigned/main"
  ; "tests/effects/errors/handler_widens"
  ; "tests/core/traits/errors/impl_row_narrower"
  ; "tests/core/traits/errors/impl_row_wider"
  ; "tests/core/traits/errors/object_not_a_bound"
  ; "tests/core/top_level/errors/each_statement"
  ; "tests/core/top_level/errors/before_initializer"
  ; "tests/core/top_level/errors/function_reads_var"
  ; "tests/core/top_level/errors/handler_arm_reads_var"
  ; "tests/core/top_level/errors/impl_reads_var"
  ; "tests/core/top_level/errors/function_reads_shadowed"
  ; "tests/core/top_level/user_main/errors/parameters"
  ; "tests/core/top_level/user_main/errors/generic"
  ; "tests/core/top_level/user_main/errors/returns_string"
  ]

(* Accepted, then failing while running. Separate from [error_cases], which
   never reach the interpreter. *)
let runtime_cases =
  [ "tests/core/collections/index_out_of_range"
  ; "tests/effects/root/root_failure"
  ; "tests/core/top_level/uncaught"
  ; "tests/core/top_level/uncaught_structure"
  ; "tests/core/top_level/uncaught_located"
  ; "tests/core/top_level/uncaught_at_throw"
  ; "tests/core/top_level/return_throws"
  ; "tests/core/top_level/user_main/throws"
  ; "tests/core/slices/negative_index"
  ; "tests/core/builtins/chr_invalid"
  ; "tests/operators/negative_shift"
  ; "tests/stdlib/array/filled_arity"
  ; "tests/core/builtins/panic"
  ; "tests/stdlib/async/deadlock"
  ; "tests/stdlib/async/woken_twice"
  ; "tests/stdlib/async/uncaught"
  ]

(* The fixtures live outside the dune project root, so find them at runtime. *)
let repo_root () =
  let marker = Filename.concat "tests" (Filename.concat "core" "print") in
  let rec up dir =
    if Sys.file_exists (Filename.concat dir marker)
    then Some dir
    else (
      let parent = Filename.dirname dir in
      if String.equal parent dir then None else up parent)
  in
  match Sys.getenv_opt "CRONYX_REPO_ROOT" with
  | Some dir -> Some dir
  | None -> up (Sys.getcwd ())

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let normalize s =
  String.trim (String.concat "\n" (String.split_on_char '\r' s |> List.filter (( <> ) "")))

let described path (e : Diagnostic.error) =
  Printf.sprintf
    "%s error %s %s"
    (String.lowercase_ascii (Diagnostic.stage_name e.Diagnostic.stage))
    (Ast.locate ~entry:path e.Diagnostic.span)
    e.Diagnostic.message

let interpret path =
  let buf = Buffer.create 256 in
  let out = Buffer.add_string buf in
  match Pipeline.compile ~roots:(Driver.roots_for path) ~out path with
  | Error [] -> Error "the program does not compile"
  | Error (e :: _) -> Error (described path e)
  | Ok converted ->
    (match Pipeline.run (Builtins.env ~out) converted with
     | Ok status -> Ok (Buffer.contents buf, status)
     | Error e -> Error (described path e)
     | exception Stack_overflow -> Error "the stack overflowed")

(* Why a fixture does not run yet. *)
type blocker =
  | Waiting of string (* work that is planned and named *)
  (* Native compilation, out of scope for this bootstrap. *)
  | Parked
  | Unplanned (* no design for it anywhere yet *)

(* The suite asserts each still fails, so one that starts working is reported
   rather than sitting unnoticed. *)
let expected_failing : (string * blocker) list =
    (* Parked — native compilation, deliberately out of scope *)
  [ "tests/compile/m0/m0", Parked
  ; "tests/compile/m1/fib", Parked
  ; "tests/compile/m2/struct", Parked
  ; "tests/compile/m3/fact", Parked
  ; "tests/compile/m4/countdown", Parked
  ; "tests/compile/m5/sum", Parked
  ; "tests/compile/m6/apply", Parked
  ; "tests/compile/m7/safe_div", Parked
  ; "tests/compile/m8/gadt", Parked
  ]

(* Run everywhere but Windows, which cannot wait on a pipe with `select`, so
   there a task reading a child still holds up the others. *)
let posix_cases : string list = [ "tests/stdlib/os/pipe_wait" ]

(* Ought to be rejected and are not, paired with the `.err` they should
   produce. The suite announces the moment one starts being caught. *)
let known_unsound : string list = []

(* Every diagnostic the checker found, not only the first. *)
let rejections path =
  match Pipeline.compile ~roots:(Driver.roots_for path) ~out:(fun _ -> ()) path with
  | Ok _ -> Error "expected an error, but the program checked"
  | Error errors ->
    Ok
      (String.concat
         "\n"
         (List.map
            (fun (e : Diagnostic.error) ->
              Printf.sprintf
                "%s %s%s"
                (Ast.locate ~entry:path e.Diagnostic.span)
                e.Diagnostic.message
                (Option.fold ~none:"" ~some:(fun note -> "\n  note: " ^ note) e.Diagnostic.note))
            errors))

(* Passing here is the failure, as with [expected_failing]: being rejected is
   what this fixture is waiting for. *)
(* A fixture that hangs -- a read that never returns -- cannot be stopped from
   here, least of all on Windows, which has no signals to send it. So a
   watchdog ends the whole run instead, naming the fixture, rather than leaving
   it to whatever limit the job runs under. *)
let fixture_timeout =
  match Option.bind (Sys.getenv_opt "CRONYX_FIXTURE_TIMEOUT") float_of_string_opt with
  | Some seconds -> seconds
  | None -> 60.0

let running : (string * float) option Atomic.t = Atomic.make None

let watchdog () =
  ignore
    (Thread.create
       (fun () ->
         while true do
           Thread.delay 1.0;
           match Atomic.get running with
           | Some (name, started) when Unix.gettimeofday () -. started > fixture_timeout ->
             Printf.printf "FAIL %s\n  timed out after %.0fs\n" name fixture_timeout;
             flush_all ();
             Unix._exit 1
           | _ -> ()
         done)
       ())

let run_known_unsound root name =
  let path ext = Filename.concat root (name ^ ext) in
  match rejections (path ".cx") with
  | Error _ ->
    Printf.printf "ok   %s (still unsound)\n" name;
    true
  | Ok actual ->
    Printf.printf
      "PASSES %s\n  now rejected; move it into `error_cases`\n  --- got ---\n%s\n"
      name
      (normalize actual);
    false

let run_error_case root name =
  let path ext = Filename.concat root (name ^ ext) in
  let expected = read_file (path ".err") in
  match rejections (path ".cx") with
  | Error message ->
    Printf.printf "FAIL %s\n  %s\n" name message;
    false
  | Ok actual ->
    if String.equal (normalize actual) (normalize expected)
    then (
      Printf.printf "ok   %s\n" name;
      true)
    else (
      Printf.printf
        "FAIL %s\n  --- expected ---\n%s\n  --- actual ---\n%s\n"
        name
        (normalize expected)
        (normalize actual);
      false)

let run_runtime_case root name =
  let path ext = Filename.concat root (name ^ ext) in
  let expected = read_file (path ".rt") in
  match interpret (path ".cx") with
  | Ok _ ->
    Printf.printf "FAIL %s\n  expected a runtime error, but the program ran\n" name;
    false
  | Error actual ->
    (* Just the message: a diagnostic raised inside the prelude has a line
       number that is not the user's. *)
    let from mark =
      match String.index_opt actual mark with
      | Some at -> String.sub actual at (String.length actual - at)
      | None -> actual
    in
    let actual =
      if String.length (String.trim expected) > 0 && (String.trim expected).[0] = '['
      then from '['
      else (
        match String.index_opt actual ']' with
        | Some at -> String.trim (String.sub actual (at + 1) (String.length actual - at - 1))
        | None -> actual)
    in
    if String.equal (normalize actual) (normalize expected)
    then (
      Printf.printf "ok   %s\n" name;
      true)
    else (
      Printf.printf
        "FAIL %s\n  --- expected ---\n%s\n  --- actual ---\n%s\n"
        name
        (normalize expected)
        (normalize actual);
      false)

(* Printing a parsed program gives back a program that parses the same way.
   Catches a printer that drops or reshapes something. *)
let run_round_trip root name =
  let path = Filename.concat root (name ^ ".cx") in
  let parse where text =
    match Scanner.scan_tokens (Source_map.File.create ~path ~text) with
    | Error _ -> Error (Printf.sprintf "%s does not scan" where)
    | Ok tokens ->
      (match Parser.parse tokens with
       | Error (e :: _) ->
         Error
           (Printf.sprintf
              "%s does not parse %s %s"
              where
              (Ast.locate ~entry:path e.Parser.span)
              e.Parser.message)
       | Error [] -> Error (Printf.sprintf "%s does not parse" where)
       | Ok program -> Ok program)
  in
  match parse "source" (read_file path) with
  | Error message ->
    Printf.printf "FAIL %s (round trip)\n  %s\n" name message;
    false
  | Ok once ->
    let printed = Bootstrap.Source.program once in
    (match parse "its own output" printed with
     | Error message ->
       Printf.printf "FAIL %s (round trip)\n  %s\n" name message;
       false
     | Ok twice ->
       let again = Bootstrap.Source.program twice in
       if String.equal printed again
       then (
         Printf.printf "ok   %s (round trip)\n" name;
         true)
       else (
         Printf.printf "FAIL %s (round trip)\n  printing it twice differs\n" name;
         false))

(* What follows `--` on the command line, for the fixtures that read it. *)
let arguments_for = [ "tests/stdlib/os/args", [ "one"; "two three" ] ]

(* The status a fixture exits with, where it is not 0. *)
let exit_status_for =
  [ "tests/core/top_level/returns_status", 3
  ; "tests/core/top_level/both_branches_return", 4
  ; "tests/core/top_level/user_main/status", 3
  ; "tests/core/top_level/user_main/system_effects", 5
  ; "tests/core/top_level/user_main/exits", 6
  ; "tests/stdlib/os/exit", 3
  ; "tests/stdlib/os/exit_with/file", 6
  ; "tests/stdlib/os/exit_with/file_in_main", 6
  ; "tests/stdlib/os/exit_with/dirs", 6
  ; "tests/stdlib/os/exit_with/dirs_in_main", 6
  ; "tests/stdlib/os/exit_with/process", 6
  ; "tests/stdlib/os/exit_with/process_in_main", 6
  ; "tests/stdlib/os/exit_with/net", 6
  ; "tests/stdlib/os/exit_with/net_in_main", 6
  ; "tests/stdlib/os/exit_with/async", 6
  ; "tests/stdlib/os/exit_with/async_in_main", 6
  ; "tests/stdlib/os/exit_with/async_file", 6
  ; "tests/stdlib/os/exit_with/async_file_in_main", 6
  ]

let run_case root name =
  let path ext = Filename.concat root (name ^ ext) in
  let expected = read_file (path ".txt") in
  let status = Option.value (List.assoc_opt name exit_status_for) ~default:0 in
  System.arguments := Option.value (List.assoc_opt name arguments_for) ~default:[];
  match interpret (path ".cx") with
  | Error message ->
    Printf.printf "FAIL %s\n  %s\n" name message;
    false
  | Ok (_, actual) when actual <> status ->
    Printf.printf "FAIL %s\n  exited %d, expected %d\n" name actual status;
    false
  | Ok (actual, _) ->
    if String.equal (normalize actual) (normalize expected)
    then (
      Printf.printf "ok   %s\n" name;
      true)
    else (
      Printf.printf
        "FAIL %s\n  --- expected ---\n%s\n  --- actual ---\n%s\n"
        name
        (normalize expected)
        (normalize actual);
      false)

(* Passing is the failure. An `.err` one has arrived when it is rejected with
   the diagnostic it names, not merely rejected. *)
let run_expected_failing root (name, blocker) =
  let path ext = Filename.concat root (name ^ ext) in
  let matches ext produce =
    Sys.file_exists (path ext)
    &&
    match produce (path ".cx") with
    | Ok actual -> String.equal (normalize actual) (normalize (read_file (path ext)))
    | Error _ -> false
  in
  if matches ".txt" (fun p -> Result.map fst (interpret p)) || matches ".err" rejections
  then (
    Printf.printf
      "PASSES %s\n  now works; move it into `%s` (was waiting on %s)\n"
      name
      (if Sys.file_exists (path ".err") then "error_cases" else "cases")
      (match blocker with
       | Waiting work -> work
       | Parked -> "the LLVM path, which is out of scope"
       | Unplanned -> "a design");
    false)
  else true

(* A fixture no list names is never run and never reported — the exact failure
   [expected_failing] exists to prevent. *)
let unclaimed root =
  let claimed = Hashtbl.create 512 in
  List.iter (fun name -> Hashtbl.replace claimed name ()) cases;
  List.iter (fun name -> Hashtbl.replace claimed name ()) error_cases;
  List.iter (fun name -> Hashtbl.replace claimed name ()) runtime_cases;
  List.iter (fun (name, _) -> Hashtbl.replace claimed name ()) expected_failing;
  List.iter (fun name -> Hashtbl.replace claimed name ()) known_unsound;
  List.iter (fun name -> Hashtbl.replace claimed name ()) posix_cases;
  let missing = ref [] in
  let rec walk dir =
    Array.iter
      (fun entry ->
        let path = Filename.concat dir entry in
        if Sys.is_directory path
        then walk path
        else if Filename.check_suffix entry ".cx"
        then (
          let stem = Filename.remove_extension path in
          let expected = List.exists (fun ext -> Sys.file_exists (stem ^ ext)) [ ".txt"; ".err"; ".rt" ] in
          let name =
            let cut = String.length root + 1 in
            let name = String.sub stem cut (String.length stem - cut) in
            (* The lists above spell a fixture with `/`, and `Filename.concat`
               spells it with `\\` on Windows -- so every fixture would match no
               list and the whole suite would report as claimed by nothing. *)
            String.map (fun c -> if Char.equal c '\\' then '/' else c) name
          in
          if expected && not (Hashtbl.mem claimed name) then missing := name :: !missing))
      (Sys.readdir dir)
  in
  walk (Filename.concat root "tests");
  List.sort String.compare !missing

let run_partition root =
  match unclaimed root with
  | [] ->
    Printf.printf "ok   every fixture is claimed by a list\n";
    true
  | missing ->
    Printf.printf
      "FAIL fixtures no list names, so nothing runs them:\n%s\n"
      (String.concat "\n" (List.map (fun name -> "  " ^ name) missing));
    false

(* The fixture suite compares `[line:col] message`, so nothing there would
   notice a frame that renders without its source line or without its closing
   rule -- the two ways the Rust compiler's diagnostics used to come out
   broken. *)
let rendered stage ~entry ~path ~text ~lo ~hi message =
  let span =
    match text with
    | None -> Source_map.Span.nowhere
    | Some text -> Source_map.Span.of_range (Source_map.File.create ~path ~text) ~lo ~hi
  in
  Render.error ~entry (Diagnostic.at stage span message)

let renderings =
  [ ( "a span inside a line"
    , rendered
        Diagnostic.Type
        ~entry:"alpha.cx"
        ~path:"alpha.cx"
        ~text:(Some "fn main() {\n  var x: Int = \"hi\";\n}\n")
        ~lo:27
        ~hi:31
        "expected Int, found String"
    , "× Type error: expected Int, found String\n\
      \  ┌─ alpha.cx:2:16\n\
      \  │\n\
       2 │   var x: Int = \"hi\";\n\
      \  │                ~~~~\n\
      \  └─\n" )
    (* The gutter widens with the line number, so the rules stay under it. *)
  ; ( "a two-digit line number"
    , rendered
        Diagnostic.Verify
        ~entry:"beta.cx"
        ~path:"beta.cx"
        ~text:(Some (String.concat "" (List.init 11 (fun _ -> "//\n")) ^ "var zz = 1;\n"))
        ~lo:37
        ~hi:39
        "not in scope"
    , "× Verify error: not in scope\n\
      \   ┌─ beta.cx:12:5\n\
      \   │\n\
       12 │ var zz = 1;\n\
      \   │     ~~\n\
      \   └─\n" )
    (* A tab is eight columns and the emoji is two, in the line and in the
       underline alike. *)
  ; ( "a line with a tab and a wide character"
    , rendered
        Diagnostic.Verify
        ~entry:"wide.cx"
        ~path:"wide.cx"
        ~text:(Some "\tvar wide = \"\xf0\x9f\x8e\x89\"; var bad = 1;\n")
        ~lo:24
        ~hi:27
        "not in scope"
    , "\xc3\x97 Verify error: not in scope\n\
      \  \xe2\x94\x8c\xe2\x94\x80 wide.cx:1:25\n\
      \  \xe2\x94\x82\n\
       1 \xe2\x94\x82         var wide = \"\xf0\x9f\x8e\x89\"; var bad = 1;\n\
      \  \xe2\x94\x82                              ~~~\n\
      \  \xe2\x94\x94\xe2\x94\x80\n" )
    (* No location is a case the frame answers for, not one it skips. *)
  ; ( "a span with no source behind it"
    , rendered
        Diagnostic.Type
        ~entry:"gamma.cx"
        ~path:""
        ~text:None
        ~lo:0
        ~hi:0
        "Unhandled effect(s): Log."
    , "× Type error: Unhandled effect(s): Log.\n\
      \  ┌─ (no source location)\n\
      \  └─\n" )
  ]

let run_rendering () =
  List.for_all
    (fun (what, actual, expected) ->
      if String.equal actual expected
      then (
        Printf.printf "ok   renders %s\n" what;
        true)
      else (
        Printf.printf
          "FAIL renders %s\n  --- expected ---\n%s  --- actual ---\n%s"
          what
          expected
          actual;
        false))
    renderings


(* The prelude is walked with the program rather than prepended after, so its
   `meta` blocks run and its declarations answer to reachability like any
   module's. Prepending it again would leave the walk's output with no prelude
   in it at all; walking it without reachability would leave every prelude
   function in. Both show up here. *)
(* What was printed before a read has to be out before the read waits, or a
   prompt shows only once the program has its answer. The fixtures cannot see
   it: their output is a buffer, and a terminal is what the flush is for. So
   the process's own descriptors are pointed at pipes, the program runs with
   the driver's output, and whatever is in the pipe once it ends -- before
   anything else flushes -- is what the read let out. Not a fixture under
   `tests/`: it reads the process's real input, which `cx-parity.sh` leaves
   attached to whatever ran it. *)
let run_prompt_flushed () =
  let name = "stdout flushed before a read" in
  let path = Filename.temp_file "prompt_flushed" ".cx" in
  Out_channel.with_open_bin path (fun channel ->
    output_string channel "print(\"before\");\nvar line = read_line();\nprint(\"after\");\n");
  let out_r, out_w = Unix.pipe ()
  and in_r, in_w = Unix.pipe () in
  ignore (Unix.write_substring in_w "x\n" 0 2);
  Unix.close in_w;
  flush stdout;
  let saved_out = Unix.dup Unix.stdout
  and saved_in = Unix.dup Unix.stdin in
  Unix.dup2 out_w Unix.stdout;
  Unix.dup2 in_r Unix.stdin;
  let ran =
    match Pipeline.compile ~roots:(Driver.roots_for path) ~out:print_string path with
    | Ok converted ->
      (match Pipeline.run (Builtins.env ~out:print_string) converted with
       | Ok _ -> Ok ()
       | Error e -> Error (described path e))
    | Error [] -> Error "the program does not compile"
    | Error (e :: _) -> Error (described path e)
  in
  let buffer = Bytes.create 256 in
  let seen =
    match Unix.select [ out_r ] [] [] 0.0 with
    | [], _, _ -> ""
    | _ -> Bytes.sub_string buffer 0 (Unix.read out_r buffer 0 (Bytes.length buffer))
  in
  flush stdout;
  Unix.dup2 saved_out Unix.stdout;
  Unix.dup2 saved_in Unix.stdin;
  List.iter Unix.close [ saved_out; saved_in; out_r; out_w; in_r ];
  Sys.remove path;
  match ran with
  | Error message ->
    Printf.printf "FAIL %s\n  %s\n" name message;
    false
  | Ok () when String.equal seen "before\n" ->
    Printf.printf "ok   %s\n" name;
    true
  | Ok () ->
    Printf.printf
      "FAIL %s\n  out before the read ended: %S\n"
      name
      seen;
    false

let run_prelude_walk () =
  let path = Filename.temp_file "prelude_walk" ".cx" in
  Out_channel.with_open_bin path (fun channel ->
    output_string channel "var xs: List<Int> = [1, 2];\nprint(xs.len() < 3);\n");
  let walked =
    match Pipeline.front ~roots:(Driver.roots_for path) ~out:(fun _ -> ()) path with
    | Ok processed -> Ok (Bootstrap.Printer.string_of_processed_program processed)
    | Error _ -> Error "the probe does not metaprocess"
  in
  match walked with
  | Error message ->
    Printf.printf "FAIL prelude is walked
  %s
" message;
    false
  | Ok printed ->
    let mentions needle =
      let n = String.length needle in
      let rec go i = i + n <= String.length printed
                     && (String.equal (String.sub printed i n) needle || go (i + 1))
      in
      go 0
    in
    let expectations =
      [ "the prelude reaches the walk", mentions "(type std#List#List<Int>)", true
      ; ( "a prelude function a later pass calls survives"
        , mentions "(fn std#List#List#std#Ops#FromArray#T#from_array"
        , true )
      ; "an unreached prelude function is dropped", mentions "(fn std#Assert#assert", false
      ]
    in
    List.for_all
      Fun.id
      (List.map
         (fun (what, actual, expected) ->
           if Bool.equal actual expected
           then (
             Printf.printf "ok   prelude walk: %s
" what;
             true)
           else (
             Printf.printf
               "FAIL prelude walk: %s
  expected it %sin the walk's output
"
               what
               (if expected then "" else "not ");
             false))
         expectations)

(* Cases whose processed program must leave out, or keep, a declaration: the
   output cannot show it, only `--dump-code` can. Each is in [cases] too. *)
let pruned =
  [ "tests/meta/prune/meta_only_function", [ "(fn doubled " ], [ "(fn shared " ]
  ; "tests/meta/declof/pruned", [ "(fn lonely " ], []
  ; "tests/core/functions/inline/not_marked", [], [ "(fn shown#0 "; "(fn shown#1 "; "(fn shown#2 " ]
  ; "tests/core/functions/inline/marked", [ "(fn shown" ], []
  ; ( "tests/core/functions/inline/members"
    , [ "(fn Counter#"; "(fn Box#"; "(fn sign"; "(fn handler#" ]
    , [ "(fn std#List#List#push" ] )
  ; ( "tests/meta/prune/unreferenced_impl"
    , [ "(fn Circle#Area#area"; "(fn Circle#std#Format#Display#fmt" ]
    , [ "(fn Square#Area#area" ] )
  ]

let run_pruned root (name, absent, present) =
  let path = Filename.concat root (name ^ ".cx") in
  match Pipeline.front ~roots:(Driver.roots_for path) ~out:(fun _ -> ()) path with
  | Error _ ->
    Printf.printf "FAIL %s (dump-code)\n  does not metaprocess\n" name;
    false
  | Ok processed ->
    let printed = Bootstrap.Printer.string_of_processed_program processed in
    let mentions needle =
      let n = String.length needle in
      let rec go i =
        i + n <= String.length printed && (String.equal (String.sub printed i n) needle || go (i + 1))
      in
      go 0
    in
    let wrong =
      List.filter mentions absent @ List.filter (fun needle -> not (mentions needle)) present
    in
    (match wrong with
     | [] -> Printf.printf "ok   %s (dump-code)\n" name
     | wrong ->
       Printf.printf
         "FAIL %s (dump-code)\n  wrongly kept or dropped:\n%s\n"
         name
         (String.concat "\n" (List.map (fun needle -> "    " ^ needle) wrong)));
    wrong = []

(* Cases whose `--dump-code` must be their `.code`. Each is in [cases] too. *)
let dumped_code = [ "tests/meta/dump_code/generated"; "tests/meta/dump_code/instances" ]

let run_dumped_code root name =
  let path = Filename.concat root (name ^ ".cx") in
  let written = ref None in
  match
    Pipeline.front
      ~on_written:(fun w -> written := Some w)
      ~roots:(Driver.roots_for path)
      ~out:(fun _ -> ())
      path
  with
  | Error _ ->
    Printf.printf "FAIL %s (dump-code)\n  does not metaprocess\n" name;
    false
  | Ok _ ->
    let actual = Driver.written_code ~entry:path (Option.value ~default:[] !written) in
    let expected = read_file (Filename.concat root (name ^ ".code")) in
    if String.equal actual expected
    then (
      Printf.printf "ok   %s (dump-code)\n" name;
      true)
    else (
      Printf.printf "FAIL %s (dump-code)\n  --- expected ---\n%s\n  --- actual ---\n%s\n" name expected actual;
      false)

(* Every file the library ships, reached by a fixture or not. Two modules under
   `stdlib/lex/` rotted to a syntax the language had dropped, and stayed broken
   because nothing compiled them: no fixture imported either, and both this
   suite and `cx-parity.sh` only walk `tests/`. Parsing is the right depth --
   `stdlib/ops/` legitimately fails to *check* on its own, since those modules
   name builtins that exist only in a linked program. *)
let run_stdlib_parses root =
  let rec walk acc path =
    if Sys.is_directory path
    then
      Array.fold_left
        (fun acc entry -> walk acc (Filename.concat path entry))
        acc
        (Sys.readdir path)
    else if Filename.check_suffix path ".cx"
    then path :: acc
    else acc
  in
  let files = List.sort String.compare (walk [] (Filename.concat root "stdlib")) in
  let broken =
    List.filter_map
      (fun path ->
        let named message = Some (Printf.sprintf "%s: %s" path message) in
        match Source_map.File.load path with
        | Error message -> named message
        | Ok file ->
          (match Scanner.scan_tokens file with
           | Error (e :: _) -> named e.Scanner.message
           | Error [] -> named "does not scan"
           | Ok tokens ->
             (match Parser.parse tokens with
              | Error (e :: _) -> named e.Parser.message
              | Error [] -> named "does not parse"
              | Ok _ -> None)))
      files
  in
  match broken with
  | [] ->
    Printf.printf "ok   every stdlib file parses (%d)\n" (List.length files);
    true
  | broken ->
    Printf.printf
      "FAIL stdlib files that do not parse:\n%s\n"
      (String.concat "\n" (List.map (fun m -> "  " ^ m) broken));
    false

let () =
  match repo_root () with
  | None ->
    prerr_endline "could not locate the repo root (set CRONYX_REPO_ROOT)";
    exit 1
  | Some root ->
    (* `Toolchain` takes this over everything else, so an installed toolchain in
       the environment would have the suite check a standard library other than
       the one beside these fixtures. *)
    Unix.putenv "CRONYX_STDLIB" (Filename.concat root "stdlib");
    (* Each line out as soon as its fixture is done, so a run that hangs shows
       which fixture it stopped after rather than nothing at all. *)
    watchdog ();
    let flushed name run x =
      Atomic.set running (Some (name x, Unix.gettimeofday ()));
      let result = run x in
      Atomic.set running None;
      flush stdout;
      result
    in
    let results =
      List.map (flushed Fun.id (run_case root)) cases
      @ List.map (flushed Fun.id (run_case root)) (if Sys.win32 then [] else posix_cases)
      @ List.map (flushed Fun.id (run_error_case root)) error_cases
      @ List.map (flushed Fun.id (run_runtime_case root)) runtime_cases
      @ List.map (flushed Fun.id (run_round_trip root)) cases
      @ List.map (flushed fst (run_expected_failing root)) expected_failing
      @ List.map (flushed Fun.id (run_known_unsound root)) known_unsound
      @ List.map (flushed (fun (name, _, _) -> name) (run_pruned root)) pruned
      @ List.map (flushed Fun.id (run_dumped_code root)) dumped_code
      @ [ run_partition root; run_rendering (); run_prelude_walk (); run_stdlib_parses root ]
      @ [ run_prompt_flushed () ]
    in
    let failed = List.length (List.filter not results) in
    Printf.printf "\n%d/%d passed\n" (List.length results - failed) (List.length results);
    if failed > 0 then exit 1
