defmodule Hammox.TypeEngine do
  @moduledoc false

  alias Hammox.Cache
  alias Hammox.Utils

  @type_kinds [:type, :typep, :opaque]

  def match_type(value, {:type, _, :union, _} = type) do
    match_same_value(value, type)
  end

  def match_type(_value, {:type, _, :any, []}) do
    :ok
  end

  def match_type(value, {:type, _, :none, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :atom, []}) when is_atom(value) do
    :ok
  end

  def match_type(value, {:type, _, :atom, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :map, :any}) when is_map(value) do
    :ok
  end

  def match_type(value, {:type, _, :pid, []}) when is_pid(value) do
    :ok
  end

  def match_type(value, {:type, _, :pid, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :port, []}) when is_port(value) do
    :ok
  end

  def match_type(value, {:type, _, :port, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :reference, []}) when is_reference(value) do
    :ok
  end

  def match_type(value, {:type, _, :reference, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :struct}, []]})
      when is_struct(value) do
    :ok
  end

  def match_type(value, {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :struct}, []]} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :tuple, :any}) when is_tuple(value) do
    :ok
  end

  def match_type(value, {:type, _, :tuple, :any} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :tuple, tuple_types})
      when is_tuple(value) and tuple_size(value) == length(tuple_types) do
    error =
      value
      |> Tuple.to_list()
      |> Enum.zip(tuple_types)
      |> Enum.with_index()
      |> Enum.find_value(fn {{elem, elem_type}, index} ->
        case match_type(elem, elem_type) do
          :ok ->
            nil

          {:error, reasons} ->
            {:error, [{:tuple_elem_type_mismatch, index, elem, elem_type} | reasons]}
        end
      end)

    error || :ok
  end

  def match_type(value, {:type, _, :tuple, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :record, record_types})
      when is_tuple(value) and tuple_size(value) == length(record_types) do
    error =
      value
      |> Tuple.to_list()
      |> Enum.zip(record_types)
      |> Enum.with_index()
      |> Enum.find_value(fn {{elem, elem_type}, index} ->
        case match_type(elem, elem_type) do
          :ok ->
            nil

          {:error, reasons} ->
            {:error, [{:tuple_elem_type_mismatch, index, elem, elem_type} | reasons]}
        end
      end)

    error || :ok
  end

  def match_type(value, {:type, _, :record, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :float, []}) when is_float(value) do
    :ok
  end

  def match_type(value, {:type, _, :float, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :integer, []}) when is_integer(value) do
    :ok
  end

  def match_type(value, {:type, _, :integer, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :neg_integer, []}) when is_integer(value) and value < 0 do
    :ok
  end

  def match_type(value, {:type, _, :neg_integer, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :non_neg_integer, []})
      when is_integer(value) and value >= 0 do
    :ok
  end

  def match_type(value, {:type, _, :non_neg_integer, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :pos_integer, []}) when is_integer(value) and value > 0 do
    :ok
  end

  def match_type(value, {:type, _, :pos_integer, []} = type) do
    type_mismatch(value, type)
  end

  def match_type([], {:type, _, :list, _}) do
    :ok
  end

  def match_type(value, {:type, _, :list, []}) when is_list(value) do
    :ok
  end

  def match_type(value, {:type, _, :list, [elem_typespec]}) when is_list(value) do
    match_type(
      value,
      {:type, 0, :nonempty_list, [elem_typespec]}
    )
  end

  def match_type(value, {:type, _, :list, _} = type) do
    type_mismatch(value, type)
  end

  def match_type([_ | _], {:type, _, :nonempty_list, []}) do
    :ok
  end

  def match_type(value, {:type, _, :nonempty_list, []}) do
    match_type(value, {:type, 0, :nonempty_list, [{:type, 0, :any}]})
  end

  def match_type([], {:type, _, :nonempty_list, [_]} = type) do
    {:error, [{:empty_list_type_mismatch, type}]}
  end

  def match_type([_a | b], {:type, _, :nonempty_list, [_]} = type) when not is_list(b) do
    {:error, [{:improper_list_type_mismatch, type}]}
  end

  def match_type(value, {:type, _, :nonempty_list, [elem_typespec]}) when is_list(value) do
    error =
      value
      |> Enum.with_index()
      |> Enum.find_value(fn {elem, index} ->
        case match_type(elem, elem_typespec) do
          {:error, reasons} ->
            {:error, [{:elem_type_mismatch, index, elem, elem_typespec} | reasons]}

          :ok ->
            nil
        end
      end)

    error || :ok
  end

  def match_type(value, {:type, _, :nonempty_list, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :maybe_improper_list, [type1, type2]}) do
    match_type(
      value,
      {:type, 0, :union,
       [{:type, 0, :list, [type1]}, {:type, 0, :nonempty_improper_list, [type1, type2]}]}
    )
  end

  def match_type([], {:type, _, :nonempty_improper_list, [_type1, _type2]} = type) do
    {:error, [{:empty_list_type_mismatch, type}]}
  end

  def match_type([_ | []], {:type, _, :nonempty_improper_list, [_type1, _type2]} = type) do
    {:error, [{:proper_list_type_mismatch, type}]}
  end

  def match_type(list, {:type, _, :nonempty_improper_list, [_type1, _type2]} = type)
      when is_list(list) do
    match_improper_list_type(list, type, 0)
  end

  def match_type(value, {:type, _, :nonempty_improper_list, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :nonempty_maybe_improper_list, [type1, type2]}) do
    match_type(
      value,
      {:type, 0, :union,
       [{:type, 0, :nonempty_list, [type1]}, {:type, 0, :nonempty_improper_list, [type1, type2]}]}
    )
  end

  def match_type(value, {:atom, _, atom}) when value == atom do
    :ok
  end

  def match_type(value, {:atom, _, _atom} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :binary, [{:integer, _, head_size}, {:integer, _, 0}]})
      when is_bitstring(value) and bit_size(value) == head_size do
    :ok
  end

  def match_type(value, {:type, _, :binary, [{:integer, _, head_size}, {:integer, _, unit}]})
      when is_bitstring(value) and rem(bit_size(value) - head_size, unit) == 0 do
    :ok
  end

  def match_type(
        value,
        {:type, _, :binary, [{:integer, _, _head_size}, {:integer, _, _unit}]} = type
      ) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :fun, [{:type, _, :any}, _return_type]})
      when is_function(value) do
    :ok
  end

  def match_type(value, {:type, _, :fun, [{:type, _, :product, param_types}, _return_type]})
      when is_function(value) do
    expected = length(param_types)
    actual = :erlang.fun_info(value)[:arity]

    if expected == actual do
      :ok
    else
      {:error, [{:function_arity_type_mismatch, expected, actual}]}
    end
  end

  def match_type(value, {:type, _, :fun, []}) do
    match_type(value, {:type, 0, :fun, [{:type, 0, :any}, {:type, 0, :any, []}]})
  end

  def match_type(value, {:type, _, :fun, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:integer, _, integer}) when value === integer do
    :ok
  end

  def match_type(value, {:integer, _, _integer} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:op, _, :-, {:integer, _, integer}}) when value == -integer do
    :ok
  end

  def match_type(value, {:op, _, :-, {:integer, _, _}} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :range, [{:integer, _, low}, {:integer, _, high}]})
      when value in low..high//1 do
    :ok
  end

  def match_type(value, {:type, _, :range, _range} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, nil, []}) when value == [] do
    :ok
  end

  def match_type(value, {:type, _, nil, []} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :map, []} = type) when is_map(value) do
    if map_size(value) == 0 do
      :ok
    else
      type_mismatch(value, type)
    end
  end

  def match_type(%{__struct__: struct_name} = value, {:type, _, :map, map_entry_types} = type) do
    {struct_field_types, rest_field_types} =
      Enum.split_with(map_entry_types, fn entry_type ->
        match?({:type, _, :map_field_exact, [{:atom, _, :__struct__}, _]}, entry_type)
      end)

    case struct_field_types do
      [] ->
        match_type(Map.from_struct(value), type)

      [{:type, _, :map_field_exact, [{:atom, _, :__struct__}, {:atom, _, ^struct_name}]}] ->
        match_type(Map.from_struct(value), {:type, 0, :map, rest_field_types})

      [{:type, _, :map_field_exact, [{:atom, _, :__struct__}, {:atom, _, other_struct_name}]}] ->
        {:error, [{:struct_name_type_mismatch, struct_name, other_struct_name}]}

      [{:type, _, :map_field_exact, [{:atom, _, :__struct__}, {:type, _, _, _} = struct_type]}] ->
        # Even though the last clause is redundant, it reads better this way.
        # credo:disable-for-next-line Credo.Check.Refactor.RedundantWithClauseResult
        with :ok <- match_type(struct_name, struct_type),
             :ok <-
               match_type(Map.delete(value, :__struct__), {:type, 0, :map, rest_field_types}) do
          :ok
        end
    end
  end

  def match_type(value, {:type, _, :map, map_entry_types}) when is_map(value) do
    case type_match_result(value, map_entry_types) do
      {:error, _} = error ->
        error

      required_hits when is_map(required_hits) ->
        required_hits
        |> find_unfulfilled_type()
        |> process_unfulfilled_type()
    end
  end

  def match_type(value, {:type, _, :map, _} = type) do
    type_mismatch(value, type)
  end

  def match_type(value, {:type, _, :term, []}) do
    match_type(value, {:type, 0, :any, []})
  end

  def match_type(value, {:type, _, :arity, []}) do
    match_type(value, {:type, 0, :range, [{:integer, 0, 0}, {:integer, 0, 255}]})
  end

  def match_type(
        value,
        {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :as_boolean}, [_]]} = type
      ) do
    match_same_value(value, type)
  end

  def match_type(value, {:type, _, :binary, []}) do
    match_type(value, {:type, 0, :binary, [{:integer, 0, 0}, {:integer, 0, 8}]})
  end

  def match_type(value, {:type, _, :bitstring, []}) do
    match_type(value, {:type, 0, :binary, [{:integer, 0, 0}, {:integer, 0, 1}]})
  end

  def match_type(value, {:type, _, :bool, []}) do
    match_type(value, {:type, 0, :boolean, []})
  end

  def match_type(value, {:type, _, :boolean, []}) do
    match_type(value, {:type, 0, :union, [{:atom, 0, true}, {:atom, 0, false}]})
  end

  def match_type(value, {:type, _, :byte, []}) do
    match_type(value, {:type, 0, :range, [{:integer, 0, 0}, {:integer, 0, 255}]})
  end

  def match_type(value, {:type, _, :char, []}) do
    match_type(value, {:type, 0, :range, [{:integer, 0, 0}, {:integer, 0, 0x10FFFF}]})
  end

  def match_type(value, {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :charlist}, []]}) do
    match_type(value, {:type, 0, :list, [{:type, 0, :char, []}]})
  end

  def match_type(
        value,
        {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :nonempty_charlist}, []]}
      ) do
    match_type(value, {:type, 0, :nonempty_list, [{:type, 0, :char, []}]})
  end

  def match_type(value, {:type, _, :function, []}) do
    match_type(value, {:type, 0, :fun, []})
  end

  def match_type(value, {:type, _, :identifier, []}) do
    match_type(
      value,
      {:type, 0, :union,
       [{:type, 0, :pid, []}, {:type, 0, :port, []}, {:type, 0, :reference, []}]}
    )
  end

  def match_type(value, {:type, _, :iodata, []}) do
    match_type(value, {:type, 0, :union, [{:type, 0, :binary, []}, {:type, 0, :iolist, []}]})
  end

  def match_type(value, {:type, _, :iolist, []}) do
    match_type(
      value,
      {:type, 0, :maybe_improper_list,
       [
         {:type, 0, :union,
          [{:type, 0, :byte, []}, {:type, 0, :binary, []}, {:type, 0, :iolist, []}]},
         {:type, 0, :union, [{:type, 0, :binary, []}, {:type, 0, nil, []}]}
       ]}
    )
  end

  def match_type(value, {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :keyword}, []]}) do
    match_type(
      value,
      {:remote_type, 0, [{:atom, 0, :elixir}, {:atom, 0, :keyword}, [{:type, 0, :any, []}]]}
    )
  end

  def match_type(value, {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :keyword}, [type]]}) do
    match_type(
      value,
      {:type, 0, :list, [{:type, 0, :tuple, [{:type, 0, :atom, []}, type]}]}
    )
  end

  def match_type(value, {:type, _, :maybe_improper_list, []}) do
    match_type(
      value,
      {:type, 0, :maybe_improper_list, [{:type, 0, :any, []}, {:type, 0, :any, []}]}
    )
  end

  def match_type(value, {:type, _, :nonempty_maybe_improper_list, []}) do
    match_type(
      value,
      {:type, 0, :nonempty_maybe_improper_list, [{:type, 0, :any, []}, {:type, 0, :any, []}]}
    )
  end

  def match_type(value, {:type, _, :mfa, []}) do
    match_type(
      value,
      {:type, 0, :tuple, [{:type, 0, :module, []}, {:type, 0, :atom, []}, {:type, 0, :arity, []}]}
    )
  end

  def match_type(value, {:type, _, :module, []}) do
    match_type(
      value,
      {:type, 0, :atom, []}
    )
  end

  def match_type(value, {:type, _, :no_return, []}) do
    match_type(
      value,
      {:type, 0, :none, []}
    )
  end

  def match_type(value, {:type, _, :node, []}) do
    match_type(
      value,
      {:type, 0, :atom, []}
    )
  end

  def match_type(value, {:type, _, :number, []}) do
    match_type(value, {:type, 0, :union, [{:type, 0, :integer, []}, {:type, 0, :float, []}]})
  end

  def match_type(value, {:type, _, :timeout, []}) do
    match_type(
      value,
      {:type, 0, :union, [{:atom, 0, :infinity}, {:type, 0, :non_neg_integer, []}]}
    )
  end

  def match_type(value, {:remote_type, _, _} = type) do
    value |> match_remote_type(type, [], %{}) |> elem(0)
  end

  def match_type(value, {:ann_type, _, _} = type) do
    match_same_value(value, type)
  end

  def match_type(value, {:accepted, parts} = type) do
    if value in parts, do: :ok, else: type_mismatch(value, type)
  end

  # Unions, annotations, `as_boolean/1` and type references match the value they
  # were given rather than a part of it, so a type that reaches itself through
  # them alone would recurse forever. `path` holds the type references leading
  # here, and `results` the outcome for every reference tried on this value: one
  # that failed, or is still being matched, can't succeed by another route. Every
  # other type descends into a smaller value, where nothing has been tried yet.
  defp match_same_value(value, type) do
    {result, _results} = match_same_value(value, type, [], %{})
    result
  end

  defp match_same_value(value, {:type, _, :union, union_types} = union, path, results) do
    {result, results} =
      Enum.reduce_while(union_types, {[], results}, fn type, {reason_stacks, results} ->
        case match_same_value(value, type, path, results) do
          {:ok, results} -> {:halt, {:ok, results}}
          {{:error, reasons}, results} -> {:cont, {[reasons | reason_stacks], results}}
        end
      end)

    case result do
      :ok ->
        {:ok, results}

      reason_stacks ->
        reason = {:type_mismatch, value, union}
        biggest_stack = Enum.max_by(reason_stacks, &length/1)
        reasons = if length(biggest_stack) == 1, do: [reason], else: [reason | biggest_stack]
        {{:error, reasons}, results}
    end
  end

  defp match_same_value(value, {:ann_type, _, [_, type]}, path, results) do
    match_same_value(value, type, path, results)
  end

  defp match_same_value(
         value,
         {:remote_type, _, [{:atom, _, :elixir}, {:atom, _, :as_boolean}, [type]]},
         path,
         results
       ) do
    match_same_value(value, type, path, results)
  end

  # Elixir's built-in types have their own match_type/2 clauses.
  defp match_same_value(
         value,
         {:remote_type, _, [{:atom, _, :elixir} | _]} = type,
         _path,
         results
       ) do
    {match_type(value, type), results}
  end

  defp match_same_value(value, {:remote_type, _, _} = type, path, results) do
    match_remote_type(value, type, path, results)
  end

  defp match_same_value(value, type, _path, results) do
    {match_type(value, type), results}
  end

  defp match_remote_type(value, type, path, results) do
    case results do
      %{^type => result} ->
        {result, results}

      _ ->
        results = Map.put(results, type, type_mismatch(value, type))
        {result, results} = match_untried_type(value, type, path, results)
        {result, Map.put(results, type, result)}
    end
  end

  defp match_untried_type(value, type, path, results) do
    if growing?(type, path) do
      {match_growing_type(value, type), results}
    else
      with :ok <- maybe_match_protocol(value, type),
           {:ok, resolved_type} <- resolve_remote_type(type) do
        match_same_value(value, resolved_type, [type | path], results)
      else
        {:error, reason} -> {{:error, [reason]}, results}
      end
    end
  end

  # Only finitely many arguments fit in a given size, so a path that never
  # repeats a reference must at some point reach a type with larger arguments
  # than before, as in `g(a) :: a | g([a])`.
  defp growing?(
         {:remote_type, _, [{:atom, _, module_name}, {:atom, _, type_name}, args]},
         path
       ) do
    Enum.any?(path, fn
      {:remote_type, _, [{:atom, _, ^module_name}, {:atom, _, ^type_name}, path_args]} ->
        length(path_args) == length(args) and
          :erlang.external_size(path_args) < :erlang.external_size(args)

      _ ->
        false
    end)
  end

  # A growing type stands for endlessly many types, but matching can only tell
  # them apart by which parts of the value they accept, and a value has finitely
  # many parts. So arguments are replaced with the parts they accept, which
  # leaves finitely many references to work out.
  defp match_growing_type(value, type) do
    if value in accepted_parts(type, parts(value), %{}) do
      :ok
    else
      type_mismatch(value, type)
    end
  end

  # `accepted` maps each reference to the parts it's known to accept. It starts
  # empty and only gains parts, until a round adds nothing.
  defp accepted_parts(type, parts, accepted) do
    {{:accepted, type_parts}, with_references} = replace_references(type, parts, accepted)

    case Enum.reduce(Map.keys(with_references), with_references, &accept_parts(&1, parts, &2)) do
      ^accepted -> type_parts
      more_accepted -> accepted_parts(type, parts, more_accepted)
    end
  end

  # Resolves without the cache, because these references are specific to a value
  # and cached types are never freed.
  defp accept_parts(reference, parts, accepted) do
    case do_resolve_remote_type(reference) do
      {:ok, resolved_type} ->
        {type, accepted} = replace_references(resolved_type, parts, accepted)

        new_parts =
          Enum.filter(parts, fn part ->
            maybe_match_protocol(part, reference) == :ok and match_type(part, type) == :ok
          end)

        Map.update!(accepted, reference, &MapSet.union(&1, MapSet.new(new_parts)))

      {:error, _} ->
        accepted
    end
  end

  defp replace_references(
         {:remote_type, _, [{:atom, _, module_name} = module, name, args]},
         parts,
         accepted
       )
       when module_name != :elixir do
    {args, accepted} =
      Enum.map_reduce(args, accepted, fn arg, accepted ->
        {type, accepted} = replace_references(arg, parts, accepted)
        arg_parts = Enum.filter(parts, &(match_type(&1, type) == :ok))
        {{:accepted, MapSet.new(arg_parts)}, accepted}
      end)

    reference = {:remote_type, 0, [module, name, args]}
    accepted = Map.put_new(accepted, reference, MapSet.new())
    {{:accepted, accepted[reference]}, accepted}
  end

  defp replace_references(type, parts, accepted) when is_tuple(type) do
    {elems, accepted} = type |> Tuple.to_list() |> replace_references(parts, accepted)
    {List.to_tuple(elems), accepted}
  end

  defp replace_references(types, parts, accepted) when is_list(types) do
    Enum.map_reduce(types, accepted, &replace_references(&1, parts, &2))
  end

  defp replace_references(other, _parts, accepted) do
    {other, accepted}
  end

  defp parts(value) do
    [value | value |> direct_parts() |> Enum.flat_map(&parts/1)]
  end

  defp direct_parts([elem | rest]) when is_list(rest), do: [elem | direct_parts(rest)]
  defp direct_parts([elem | terminator]), do: [elem, terminator]
  defp direct_parts(tuple) when is_tuple(tuple), do: Tuple.to_list(tuple)

  defp direct_parts(map) when is_map(map) do
    map |> Map.to_list() |> Enum.flat_map(&Tuple.to_list/1)
  end

  defp direct_parts(_), do: []

  defp maybe_match_protocol(
         value,
         {:remote_type, _, [{:atom, _, module_name}, {:atom, _, :t}, []]}
       ) do
    if function_exported?(module_name, :__protocol__, 1) and
         function_exported?(module_name, :impl_for, 1) do
      case module_name.impl_for(value) do
        nil -> {:error, {:protocol_type_mismatch, value, module_name}}
        _ -> :ok
      end
    else
      :ok
    end
  end

  defp maybe_match_protocol(_value, _type) do
    :ok
  end

  defp resolve_remote_type(remote_type) do
    case Cache.get(remote_type) do
      nil ->
        case do_resolve_remote_type(remote_type) do
          {:ok, _} = ok ->
            Cache.put(remote_type, ok)
            ok

          {:error, _} = error ->
            error
        end

      ok ->
        ok
    end
  end

  defp do_resolve_remote_type(
         {:remote_type, _, [{:atom, _, module_name}, {:atom, _, type_name}, args]}
       )
       when is_atom(module_name) and is_atom(type_name) and is_list(args) do
    with {:ok, types} <- fetch_types(module_name),
         {:ok, {type_kind, {_name, type, vars}}} when type_kind in @type_kinds <-
           get_type(types, type_name, length(args)) do
      resolved_type =
        args
        |> Enum.zip(vars)
        |> Enum.reduce(type, fn {arg, var}, resolved_type ->
          fill_type_var(resolved_type, var, arg)
        end)

      {:ok, Utils.replace_user_types(resolved_type, module_name)}
    else
      {:error, {:module_fetch_failure, _}} = error ->
        error

      {:error, {:type_not_found, {type_name, arity}}} ->
        {:error, {:remote_type_fetch_failure, {module_name, type_name, arity}}}
    end
  end

  defp fill_type_var(type, var, arg) do
    {:var, _, var_name} = var

    Utils.type_map(type, fn
      {:var, _, ^var_name} -> arg
      other -> other
    end)
  end

  defp fetch_types(module_name) do
    cache_key = {:types, module_name}

    case Cache.get(cache_key) do
      nil ->
        case Code.Typespec.fetch_types(module_name) do
          {:ok, _} = ok ->
            Cache.put(cache_key, ok)
            ok

          :error ->
            {:error, {:module_fetch_failure, module_name}}
        end

      ok ->
        ok
    end
  end

  defp get_type(type_list, type_name, arity) do
    case Enum.find(type_list, fn {type_kind, {name, _type, params}}
                                 when type_kind in @type_kinds ->
           name == type_name and length(params) == arity
         end) do
      nil -> {:error, {:type_not_found, {type_name, arity}}}
      type -> {:ok, type}
    end
  end

  defp match_improper_list_type(
         [elem | rest],
         {:type, _, :nonempty_improper_list, [type1, _type2]} = type,
         index
       )
       when is_list(rest) do
    elem_error =
      case match_type(elem, type1) do
        :ok -> nil
        {:error, reasons} -> {:error, [{:elem_type_mismatch, index, elem, type1} | reasons]}
      end

    if elem_error do
      elem_error
    else
      match_improper_list_type(rest, type, index + 1)
    end
  end

  defp match_improper_list_type(
         [elem | terminator],
         {:type, _, :nonempty_improper_list, [type1, type2]},
         index
       ) do
    elem_error =
      case match_type(elem, type1) do
        :ok -> nil
        {:error, reasons} -> {:error, [{:elem_type_mismatch, index, elem, type1} | reasons]}
      end

    terminator_error =
      case match_type(terminator, type2) do
        :ok ->
          nil

        {:error, reasons} ->
          {:error, [{:improper_list_terminator_type_mismatch, terminator, type2} | reasons]}
      end

    elem_error || terminator_error || :ok
  end

  defp type_mismatch(value, type) do
    {:error, [{:type_mismatch, value, type}]}
  end

  defp compute_hit_map(map_entry_types) do
    Map.new(map_entry_types, fn
      {:type, _, :map_field_exact, [key_type, value_type]} ->
        {{:required, {key_type, value_type}}, 0}

      {:type, _, :map_field_assoc, [key_type, value_type]} ->
        {{:optional, {key_type, value_type}}, 0}
    end)
  end

  defp type_match_result(value, map_entry_types) do
    hit_map = compute_hit_map(map_entry_types)

    Enum.reduce_while(value, hit_map, fn {key, value}, current_hit_map ->
      case entry_result(current_hit_map, key, value) do
        {:error, _} = error -> {:halt, error}
        entry_hit_map when is_map(entry_hit_map) -> {:cont, entry_hit_map}
      end
    end)
  end

  defp entry_result(current_hit_map, key, value) do
    entry_match_results = compute_entry_match_results(current_hit_map, key, value)

    case filter_full_hits(entry_match_results) do
      [] -> process_key_hits(entry_match_results, key, value)
      full_hits when is_list(full_hits) -> process_full_hits(full_hits, current_hit_map)
    end
  end

  defp compute_entry_match_results(current_hit_map, key, value) do
    Enum.map(current_hit_map, fn {{_, {key_type, value_type}} = hit_map_key, _hits} ->
      {hit_map_key, match_type(key, key_type), match_type(value, value_type)}
    end)
  end

  defp process_full_hits(full_hits, current_hit_map) do
    Enum.reduce(full_hits, current_hit_map, fn {hit_map_key, _, _}, current_current_hit_map ->
      Map.update!(current_current_hit_map, hit_map_key, fn hits -> hits + 1 end)
    end)
  end

  defp process_key_hits(entry_match_results, key, value) do
    case filter_key_hits(entry_match_results) do
      [] -> map_key_types_and_reasons(entry_match_results, key)
      key_hits when is_list(key_hits) -> map_value_types_and_reasons(key_hits, key, value)
    end
  end

  defp map_key_types_and_reasons(entry_match_results, key) do
    case key_types_and_reasons(entry_match_results) do
      [{key_type, key_reasons}] ->
        {:error, [{:map_key_type_mismatch, key, key_type} | key_reasons]}

      types_and_reasons when is_list(types_and_reasons) ->
        {:error,
         [
           {:map_key_type_mismatch, key,
            Enum.map(types_and_reasons, fn {key_type, _} -> key_type end)}
         ]}
    end
  end

  defp key_types_and_reasons(entry_match_results) do
    Enum.map(entry_match_results, fn {{_, {key_type, _}}, {:error, key_reasons}, _} ->
      {key_type, key_reasons}
    end)
  end

  defp map_value_types_and_reasons(key_hits, key, value) do
    case value_types_and_reasons(key_hits) do
      [{value_type, value_reasons}] ->
        {:error, [{:map_value_type_mismatch, key, value, value_type} | value_reasons]}

      types_and_reasons ->
        {:error,
         [
           {:map_value_type_mismatch, key, value,
            Enum.map(types_and_reasons, fn {_, value_type} -> value_type end)}
         ]}
    end
  end

  defp value_types_and_reasons(key_hits) do
    Enum.map(key_hits, fn {{_, {_, value_type}}, _, {:error, value_reasons}} ->
      {value_type, value_reasons}
    end)
  end

  defp filter_full_hits(entry_match_results) do
    Enum.filter(entry_match_results, fn
      {_, :ok, :ok} -> true
      {_, _, _} -> false
    end)
  end

  defp filter_key_hits(entry_match_results) do
    Enum.filter(entry_match_results, fn
      {_, :ok, _} -> true
      {_, _, _} -> false
    end)
  end

  defp find_unfulfilled_type(required_hits) do
    Enum.find(required_hits, fn
      {{:required, _}, 0} -> true
      {_, _} -> false
    end)
  end

  defp process_unfulfilled_type(unfulfilled_type) do
    case unfulfilled_type do
      {{_, {{:atom, _, :__struct__}, {:atom, _, expected_struct_name}}}, _} ->
        {:error, [{:struct_name_type_mismatch, nil, expected_struct_name}]}

      {{_, {key_type, value_type}}, _} ->
        {:error,
         [
           {:required_field_unfulfilled_map_type_mismatch,
            {:type, 0, :map_field_exact, [key_type, value_type]}}
         ]}

      nil ->
        :ok
    end
  end
end
