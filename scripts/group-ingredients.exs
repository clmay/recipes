#!/usr/bin/env elixir
# Replace each built recipe page's ingredient card with one list grouped by
# grocery section, then alphabetically by ingredient name, in sentence case.
#
# CookCLI's page groups ingredients by cooking section and offers no setting for
# it. The grocery sections come from recipes/config/aisle.conf, and are shown
# in alphabetical order whatever their order there; `cook shopping-list` does the
# grouping and adds up repeated ingredients.
#
# Usage: group-ingredients.exs SRC_DIR OUT_DIR

defmodule GroupIngredients do
  @card_start "<!-- Display ingredients grouped by section -->"
  @card_end ~s(<div class="md:col-span-2">)
  @list_end "</ul>"
  @cookware_start ~s(<h2 class="text-title font-bold mt-6 mb-4 text-text">🍳 Cookware</h2>)

  def run(src, out) do
    for recipe <- src |> Path.join("*.cook") |> Path.wildcard() |> Enum.sort() do
      page = Path.join([out, "recipe", Path.basename(recipe, ".cook") <> ".html"])

      with [before, rest] <- String.split(File.read!(page), @card_start, parts: 2),
           [card, following] <- String.split(rest, @card_end, parts: 2),
           [_ | _] = pieces when length(pieces) > 1 <- String.split(card, @list_end) do
        File.write!(page, [before, card(src, Path.basename(recipe)), tail(src, card, pieces, Path.basename(recipe)), @card_end, following])
      else
        _ -> fail("#{page}: ingredient card not found; CookCLI's page layout may have changed")
      end
    end
  end

  # What follows the ingredient lists in CookCLI's card: its cookware list, if
  # the recipe uses any, then the card's closing tags. A recipe with cookware
  # must have that list, so a change in CookCLI's markup fails the build instead
  # of silently dropping it.
  defp tail(src, card, pieces, recipe) do
    case String.split(card, @cookware_start, parts: 2) do
      [_, cookware] ->
        @cookware_start <> cookware

      [_] ->
        if cook(src, ["recipe", "read", "-f", "json", recipe])["cookware"] != [],
          do: fail("#{recipe}: CookCLI's cookware list not found; its page layout may have changed"),
          else: List.last(pieces)
    end
  end

  defp card(src, recipe) do
    notes =
      cook(src, ["recipe", "read", "-f", "json", recipe])
      |> Map.fetch!("ingredients")
      |> Enum.filter(& &1["note"])
      |> Enum.group_by(& &1["name"], & &1["note"])

    cook(src, ["shopping-list", "-f", "json", "--ignore-pantry", recipe])
    |> Enum.sort_by(&String.downcase(&1["category"]))
    |> Enum.map_join("\n", &section(&1, notes, recipe))
  end

  defp section(%{"category" => "other", "items" => items}, _notes, recipe) do
    fail("#{recipe}: no grocery section in config/aisle.conf for: #{Enum.map_join(items, ", ", & &1["name"])}")
  end

  defp section(%{"category" => category, "items" => items}, notes, _recipe) do
    rows = items |> Enum.sort_by(&String.downcase(&1["name"])) |> Enum.map_join("\n", &row(&1, notes))

    """
    <h3 class="text-title font-semibold mt-4 mb-2 text-accent-text">#{escape(category)}</h3>
    <ul class="ingredient-list space-y-3 mb-4">
    #{rows}
    </ul>\
    """
  end

  defp row(%{"name" => name, "quantity" => quantities}, notes) do
    note =
      case notes |> Map.get(name, []) |> Enum.uniq() do
        [] -> ""
        list -> ~s[ <span class="row-note italic ml-1 break-words">(#{escape(Enum.join(list, "; "))})</span>]
      end

    ~s(<li class="ingredient-row"><div class="flex-1 flex items-center">) <>
      ~s(<span class="font-medium">#{name |> sentence_case() |> escape()}</span>#{note}</div>) <>
      ~s(<span class="row-value ml-2">#{escape(Enum.map_join(quantities, ", ", &amount/1))}</span></li>)
  end

  # Only the first letter changes, so "Yukon Gold potato" keeps its capitals.
  defp sentence_case(name) do
    {first, rest} = String.split_at(name, 1)
    String.upcase(first) <> rest
  end

  defp amount(%{"value" => value} = quantity) do
    text =
      case value do
        %{"type" => "number", "value" => %{"value" => number}} -> mixed_fraction(number)
        %{"value" => other} -> to_string(other)
      end

    if quantity["unit"], do: "#{text} #{quantity["unit"]}", else: text
  end

  # 1.5 -> "1 1/2", as CookCLI writes amounts elsewhere on the page.
  defp mixed_fraction(number) do
    case Enum.find(1..8, &(abs(number * &1 - round(number * &1)) < 0.001)) do
      nil ->
        :erlang.float_to_binary(number / 1, [:short])

      denominator ->
        numerator = round(number * denominator)

        [div(numerator, denominator), {rem(numerator, denominator), denominator}]
        |> Enum.flat_map(fn
          0 -> []
          {0, _} -> []
          {n, d} -> ["#{n}/#{d}"]
          whole -> ["#{whole}"]
        end)
        |> Enum.join(" ")
    end
  end

  defp cook(src, args) do
    case System.cmd("cook", args, cd: src, stderr_to_stdout: false) do
      {output, 0} -> JSON.decode!(output)
      {_, status} -> fail("cook #{Enum.join(args, " ")} exited with #{status}")
    end
  end

  defp escape(text) do
    text
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
    |> String.replace("\"", "&quot;")
  end

  defp fail(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

case System.argv() do
  [src, out] -> GroupIngredients.run(Path.expand(src), Path.expand(out))
  _ -> IO.puts(:stderr, "Usage: group-ingredients.exs SRC_DIR OUT_DIR") && System.halt(1)
end
