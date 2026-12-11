#!/usr/bin/env elixir
# Extend each built page's footer from "Built with CookCLI" to "Built with
# CookCLI + custom scripts. Recipes written by Chase May.", linking "custom
# scripts" to this repository and "Chase May" to his GitHub profile.
#
# CookCLI writes the footer itself and offers no setting for it. Every page in
# OUT_DIR must carry that footer, so a change in CookCLI's footer fails the
# build instead of silently dropping the link.
#
# Usage: extend-footer.exs OUT_DIR

defmodule ExtendFooter do
  @cookcli ~s(<a href="https://cooklang.org/cli/" class="text-accent-text hover:underline" target="_blank" rel="noopener">CookCLI</a>)
  @scripts ~s(<a href="https://github.com/clmay/recipes" class="text-accent-text hover:underline" target="_blank" rel="noopener">custom scripts</a>)
  @author ~s(<a href="https://github.com/clmay" class="text-accent-text hover:underline" target="_blank" rel="noopener">Chase May</a>)

  def run(out) do
    for file <- Path.wildcard(Path.join(out, "**/*.html")) do
      text = File.read!(file)

      case String.split(text, @cookcli) do
        [before, rest] -> File.write!(file, before <> @cookcli <> " + " <> @scripts <> ". Recipes written by " <> @author <> "." <> rest)
        _ -> fail("#{file}: expected CookCLI's footer link exactly once")
      end
    end
  end

  defp fail(message) do
    IO.puts(:stderr, message)
    System.halt(1)
  end
end

case System.argv() do
  [out] -> ExtendFooter.run(Path.expand(out))
  _ -> IO.puts(:stderr, "Usage: extend-footer.exs OUT_DIR") && System.halt(1)
end
