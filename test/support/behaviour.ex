defmodule Hammox.Test.Behaviour do
  @moduledoc false
  require Record

  Record.defrecord(:foo_record, atom: nil, list: [])

  @callback foo_any() :: any()
  @callback foo_none() :: none()
  @callback foo_atom() :: atom()
  @callback foo_map() :: map()
  @callback foo_pid() :: pid()
  @callback foo_port() :: port()
  @callback foo_record() :: record(:foo_record)
  @callback foo_reference() :: reference()
  @callback foo_struct() :: struct()
  @callback foo_tuple() :: tuple()
  @callback foo_float() :: float()
  @callback foo_integer() :: integer()
  @callback foo_neg_integer() :: neg_integer()
  @callback foo_non_neg_integer() :: non_neg_integer()
  @callback foo_pos_integer() :: pos_integer()
  @callback foo_list() :: list(atom())
  @callback foo_nonempty_list() :: nonempty_list(atom())
  @callback foo_maybe_improper_list() :: maybe_improper_list(:a, :b)
  @callback foo_nonempty_improper_list() :: nonempty_improper_list(:a, :b)
  @callback foo_nonempty_maybe_improper_list() :: nonempty_maybe_improper_list(:a, :b)

  @callback foo_atom_literal() :: :ok
  @callback foo_empty_bitstring_literal() :: <<>>
  @callback foo_bitstring_size_literal() :: <<_::3>>
  @callback foo_bitstring_unit_literal() :: <<_::_*3>>
  @callback foo_bitstring_size_unit_literal() :: <<_::2, _::_*3>>
  @callback foo_nullary_function_literal() :: (-> :ok)
  @callback foo_binary_function_literal() :: (:a, :b -> :ok)
  @callback foo_any_arity_function_literal() :: (... -> :ok)
  @callback foo_integer_literal() :: 1
  @callback foo_neg_integer_literal() :: -1
  @callback foo_integer_range_literal() :: 1..10
  @callback foo_list_literal :: [atom()]
  @callback foo_empty_list_literal() :: []
  @callback foo_nonempty_any_list_literal() :: [...]
  @callback foo_nonempty_list_literal() :: [atom(), ...]
  @callback foo_keyword_list_literal() :: [key1: atom(), key2: number()]
  @callback foo_empty_map_literal() :: %{}
  @callback foo_map_required_atom_key_literal() :: %{key: atom()}
  @callback foo_map_required_key_literal() :: %{required(atom()) => atom()}
  @callback foo_map_optional_key_literal() :: %{optional(atom()) => atom()}
  @callback foo_map_required_and_optional_key_literal() :: %{
              required(atom()) => atom(),
              optional(number()) => number()
            }
  @callback foo_map_overlapping_required_types_literal() :: %{
              required(atom()) => atom(),
              required(atom() | number()) => atom()
            }
  @callback foo_map_struct_key() :: %{
              :__struct__ => atom(),
              key: number()
            }
  @callback foo_struct_literal() :: %Hammox.Test.Struct{}
  @callback foo_struct_fields_literal() :: %Hammox.Test.Struct{foo: number()}
  @callback foo_empty_tuple_literal() :: {}
  @callback foo_two_tuple_literal() :: {:ok, atom()}
  @callback foo_specific_record() :: record(:foo_record, atom: atom(), list: list(binary()))

  @callback foo_term() :: term()
  @callback foo_arity() :: arity()
  @callback foo_as_boolean() :: as_boolean(:ok | nil)
  @callback foo_binary() :: binary()
  @callback foo_bitstring() :: bitstring()
  @callback foo_bool() :: bool()
  @callback foo_boolean() :: boolean()
  @callback foo_byte() :: byte()
  @callback foo_char() :: char()
  @callback foo_charlist() :: charlist()
  @callback foo_nonempty_charlist() :: nonempty_charlist()
  @callback foo_fun() :: fun()
  @callback foo_function() :: function()
  @callback foo_identifier() :: identifier()
  @callback foo_iodata() :: iodata()
  @callback foo_iolist() :: iolist()
  @callback foo_keyword() :: keyword()
  @callback foo_keyword_type :: keyword(number())
  @callback foo_list_any() :: list()
  @callback foo_nonempty_list_any() :: nonempty_list()
  @callback foo_maybe_improper_list_any() :: maybe_improper_list()
  @callback foo_nonempty_maybe_improper_list_any() :: nonempty_maybe_improper_list()
  @callback foo_mfa :: mfa()
  @callback foo_module :: module()
  @callback foo_no_return :: no_return()
  @callback foo_number() :: number()
  @callback foo_node :: atom()
  @callback foo_timeout :: timeout()

  @callback foo_remote_type :: Hammox.Test.Struct.my_list()
  @callback foo_remote_type_with_arg :: Hammox.Test.Struct.my_list(number())
  @callback foo_nonexistent_remote_module :: Hammox.Test.NonexistentStruct.my_list()
  @callback foo_nonexistent_remote_type :: Hammox.Test.Struct.nonexistent_type()
  @callback foo_protocol_remote_type :: Enumerable.t()

  @callback foo_no_arg() :: :ok
  @callback foo_unnamed_arg(atom()) :: :ok
  @callback foo_named_arg(arg1 :: atom()) :: :ok
  @callback foo_named_and_unnamed_arg(atom(), arg2 :: number()) :: :ok
  @callback foo_remote_type_arg(Hammox.Test.Struct.my_list()) :: :ok

  @callback foo_user_type() :: Hammox.Test.Struct.my_type_user()
  @type type_from_behaviour :: :foo_type
  @callback foo_behaviour_user_type :: type_from_behaviour()
  @callback foo_ann_type_user_type(arg :: type_from_behaviour) :: :ok

  @callback foo_annotated_return_type() :: return_value :: :return_type
  @callback foo_annotated_type_in_container() :: {correct_type_name :: :correct_type}

  @callback foo_union() :: :a | :b
  @callback foo_uneven_union() :: :a | %{a: 1}

  @callback foo_multiple_typespec(arg :: :a) :: :a
  @callback foo_multiple_typespec(arg :: :b) :: :b

  @callback foo_remote_param_type() :: Hammox.Test.Struct.ok(local())

  @type local :: :local

  @type param_type_1(arg1) :: arg1
  @type param_type_2(arg2) :: param_type_1(arg2)
  @callback foo_nested_param_types() :: param_type_2(:param)

  @type multiline_param_type(param) :: %{
          value: param
        }
  @callback foo_multiline_param_type() :: multiline_param_type(:arg)

  @type tree :: :leaf | {:node, tree, tree}
  @callback foo_recursive_tree() :: tree

  @type self_referential :: self_referential | integer()
  @callback foo_self_referential() :: self_referential

  @type mutual_a :: mutual_b | integer()
  @type mutual_b :: mutual_a | atom()
  @callback foo_mutually_recursive() :: mutual_a

  @type boolean_loop :: as_boolean(boolean_loop) | integer()
  @callback foo_boolean_loop() :: boolean_loop

  @type nullable(inner) :: inner | nil
  @type nullable_integer :: nullable(integer())
  @type nested_nullable :: nullable(nullable_integer)
  @callback foo_nested_nullable() :: nested_nullable

  @type nullable_charlist :: charlist() | nil
  @callback foo_nullable_charlist() :: nullable_charlist

  @type growing(inner) :: inner | growing([inner])
  @callback foo_growing() :: growing(integer())

  @type growing_branches(inner) ::
          inner | growing_branches([inner]) | growing_branches({inner, inner})
  @callback foo_growing_branches() :: growing_branches(integer())

  @type growing_mutual_a(inner) :: inner | growing_mutual_b([inner])
  @type growing_mutual_b(inner) :: growing_mutual_a({inner})
  @callback foo_growing_mutual() :: growing_mutual_a(integer())

  @type growing_nullable(inner) :: inner | growing_nullable(nullable(inner))
  @callback foo_growing_nullable() :: growing_nullable(integer())

  @type growing_self_argument(inner) ::
          inner | growing_self_argument([growing_self_argument(inner)])
  @callback foo_growing_self_argument() :: growing_self_argument(integer())

  @typep private_type :: :private_value
  @type type_including_private_type :: private_type()
  @callback foo_private_type() :: type_including_private_type()

  @opaque opaque_type :: :opaque_value
  @callback foo_opaque_type() :: opaque_type

  @callback foo_guarded(arg) :: [arg] when arg: integer()
end
