# recipes

My recipes, written in [Cooklang](https://cooklang.org) and published at <https://clmay.github.io/recipes/>.

## Layout

- `recipes/*.cook`: the recipes.
- `recipes/config/aisle.conf`: which grocery section each ingredient belongs to. Every ingredient used in a recipe needs an entry, or the build fails.
- `scripts/group-ingredients.exs`: rewrites each built page's ingredient list as one list, grouped by grocery section.
- `scripts/flatten-recipe-urls.exs`: moves each built recipe page from `/recipes/recipe/NAME.html` to `/recipes/NAME/`.
- `scripts/extend-footer.exs`: extends each built page's footer with a "custom scripts" link to this repository and an author link.
- `scripts/label-section-cards.exs`: titles each section's opening card in cooking mode "Get ready: SECTION", so its ingredient list reads as things to gather, not combine.
- `scripts/fix-recipe-shortcuts.exs`: makes the recipe page's keyboard shortcuts (`c` to cook, `p` to print) work on the static site.
- `mise.toml`: the tools the build needs, and the build task.

## Building

```sh
mise install     # once
mise run build   # writes the site to _site/
mise run serve   # builds, then serves it at http://localhost:8000/
```

## Publishing

Every push to `main` builds the site and deploys it to GitHub Pages (`.github/workflows/publish.yml`).
