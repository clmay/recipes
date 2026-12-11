#!/usr/bin/env elixir
# Make the recipe page's keyboard shortcuts (c to cook, p to print) work.
#
# CookCLI's shortcut script decides it is on a recipe page by checking that the
# address starts with PREFIX + "/recipe/". On a static build PREFIX is relative
# (".."), so an address never starts with it, and once flatten-recipe-urls.exs
# has run there is no /recipe/ in the address either. This edits the script in
# OUT_DIR to look for the recipe body on the page instead. The line it edits
# must appear exactly once, so a change in CookCLI's script fails the build
# instead of silently leaving the shortcuts broken.
#
# Usage: fix-recipe-shortcuts.exs OUT_DIR

defmodule FixRecipeShortcuts do
  @original "if (path.startsWith(pfx2 + '/recipe/')) {"
  @fixed "if (document.getElementById('recipe-body')) {"

  def run(out) do
    file = Path.join(out, "static/js/keyboard-shortcuts.js")

    case file |> File.read!() |> String.split(@original) do
      [before, rest] -> File.write!(file, before <> @fixed <> rest)
      _ -> fail("#{file}: expected CookCLI's recipe page check exactly once")
    end
  end

  defp fail(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

case System.argv() do
  [out] -> FixRecipeShortcuts.run(Path.expand(out))
  _ -> IO.puts(:stderr, "Usage: fix-recipe-shortcuts.exs OUT_DIR") && System.halt(1)
end
