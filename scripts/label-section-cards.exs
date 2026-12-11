#!/usr/bin/env elixir
# In cooking mode, title each section's opening card "Get ready: SECTION"
# instead of just "SECTION".
#
# CookCLI opens every section with a card listing the ingredients the section
# uses, as a checklist to gather before its steps. Under the bare section name,
# that list reads like an instruction to combine them. CookCLI offers no setting
# for the card's title, so this edits its cooking-mode script in OUT_DIR. The
# line it edits must appear exactly once, so a change in CookCLI's script fails
# the build instead of silently dropping the label.
#
# Usage: label-section-cards.exs OUT_DIR

defmodule LabelSectionCards do
  @original ~s[div.innerHTML = '<h2>' + escapeHTML(card.name) + '</h2>' + ingredientsHTML;]
  @labelled ~s[div.innerHTML = '<h2>Get ready: ' + escapeHTML(card.name) + '</h2>' + ingredientsHTML;]

  def run(out) do
    file = Path.join(out, "static/js/cooking-mode.js")

    case file |> File.read!() |> String.split(@original) do
      [before, rest] -> File.write!(file, before <> @labelled <> rest)
      _ -> fail("#{file}: expected CookCLI's section card title exactly once")
    end
  end

  defp fail(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

case System.argv() do
  [out] -> LabelSectionCards.run(Path.expand(out))
  _ -> IO.puts(:stderr, "Usage: label-section-cards.exs OUT_DIR") && System.halt(1)
end
