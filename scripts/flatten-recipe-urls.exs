#!/usr/bin/env elixir
# Move each built recipe page from recipe/NAME.html to NAME/index.html, so a
# recipe's address is /recipes/NAME/ instead of /recipes/recipe/NAME.html.
#
# CookCLI always writes recipe pages under recipe/ and offers no setting for it.
# The recipe names come from the .cook files in SRC_DIR. Every link to a recipe
# page, and the search index, is rewritten to match.
#
# Usage: flatten-recipe-urls.exs SRC_DIR OUT_DIR

defmodule FlattenRecipeUrls do
  def run(src, out) do
    names = src |> Path.join("*.cook") |> Path.wildcard() |> Enum.map(&Path.basename(&1, ".cook"))

    for name <- names do
      target = Path.join(out, name)
      if File.exists?(target), do: fail("#{name}.cook: CookCLI already uses /#{name} for something else; rename the recipe")

      File.mkdir!(target)
      File.rename!(Path.join([out, "recipe", name <> ".html"]), Path.join(target, "index.html"))
      File.rename!(Path.join([out, "recipe", name <> ".cook"]), Path.join(target, name <> ".cook"))
    end

    case File.rmdir(Path.join(out, "recipe")) do
      :ok -> :ok
      {:error, reason} -> fail("#{out}/recipe: could not remove it (#{reason}); CookCLI may have written files this script does not move")
    end

    for file <- Path.wildcard(Path.join(out, "**/*.{html,js}")) do
      text = File.read!(file)

      relinked =
        Enum.reduce(names, text, fn name, text ->
          text
          |> String.replace("recipe/#{name}.html", "#{name}/")
          |> String.replace("recipe/#{name}.cook", "#{name}/#{name}.cook")
        end)

      if relinked != text, do: File.write!(file, relinked)
    end
  end

  defp fail(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

case System.argv() do
  [src, out] -> FlattenRecipeUrls.run(Path.expand(src), Path.expand(out))
  _ -> IO.puts(:stderr, "Usage: flatten-recipe-urls.exs SRC_DIR OUT_DIR") && System.halt(1)
end
