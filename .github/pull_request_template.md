## Summary

<!-- What this pull request changes and why. Link the issue it fixes, such as "Fixes #12". -->

## Changelog

<!--
Each "- " line in this section goes into the release's changelog, so write it for the resource
developers who use the suite. Leave the section without lines (or label the pull request
release:skip) when the change is not something they notice, such as CI, tools or notes.
-->

## Testing

<!-- What you checked, and what still needs a check in game (steps and what to look for). -->

## Checklist

- [ ] The local checks pass: the formatter, the linter, the style check and the offline tests (see [CONTRIBUTING](https://github.com/Senexis/RedM-Native-Suite/blob/main/docs/CONTRIBUTING.md)).
- [ ] The documentation website (`docs/site/`) is updated for anything resource developers notice, and `lua5.4 tools/gen_api_docs.lua` was rerun after `api.lua` changes.
- [ ] New `native-shop` texts are in all 13 locale files; other resources only add to `locales/en.lua`.
- [ ] The suite resources stay UI-only: buying, saving and other game logic live in the examples.
