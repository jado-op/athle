# Review ATHLE in your language

Pick a familiar flow such as starting a workout or checking your streak. Review related labels together. English keys identify the source copy. A match in a catalog alone does not establish that the text appears in a shipped build.

1. Open a UI file on GitHub and download the raw JSON with its original name.
   [Deutsch](../../l10n/de.json) · [Español](../../l10n/es.json) · [Français](../../l10n/fr.json) · [Português do Brasil](../../l10n/pt-BR.json) · [Italiano](../../l10n/it.json) · [日本語](../../l10n/ja.json)
2. Download [review.html](../../tools/community/review.html) using the raw download button and open the saved file in a browser. Choose the JSON, search in either language and select a key. On mobile you can also search the raw file directly and use the feedback form.
3. Suggest wording and explain why it fits the screen. Copy the note before changing entries. The tool submits nothing. If the screen is unknown, say “catalog only”.
4. Confirm numbers, tone and meaning. Preserve each placeholder. For example, “Step %@ of %@” can read “Schritt %1$@ von %2$@”. Each numbered argument must appear once in that example. Keep %% for a literal percent. The tool checks these common tokens only. Verify grammar and argument order yourself.
5. [Submit a language report](https://github.com/jado-op/athle/issues/new?template=language-review.yml). Include any AI assistance.

Example for German reviewers — “1-day streak · rest days never break it” currently uses “1-Tage-Serie”. A natural suggestion is “Serie von einem Tag · Ruhetage unterbrechen sie nie”. Check the neighboring multi-day label before settling on a pair.

Leave content catalogs, route tokens, generated files, training thresholds and medical or emergency guidance untouched. Maintainers follow the [localization checks](../TESTING.md) and review any affected device screens.

## Maintainer check

Run `node tools/community/check-ui.mjs de` from the repository root, or omit the language to check all six translations. The command exits with a nonzero status on missing or blank values, mixed argument styles or mismatched %@ and %% tokens. Compare the output before and after the edit. Existing findings can predate a report. This read-only check supplements the normal build and device checks.
