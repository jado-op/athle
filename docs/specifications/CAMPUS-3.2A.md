# Campus 3.2A · Learning Evidence Contract v1

[Assignment #12](https://github.com/jado-op/athle/issues/12) · [Jacob’s approval](https://github.com/jado-op/athle/issues/12#issuecomment-7781274102)
· [design and wire example](https://github.com/jado-op/athle/issues/12#issuecomment-7759324357)
· [audit](../CAMPUS-AUDIT-EF1.md). Source implementation for review. Check #12 for integration and CI.

## Delivery and compatibility

The content build projects objective links onto the final eligible modern pack in
[learning-evidence.js](../../content/src/campus/learning-evidence.js). The generated Swift bundle
contains the original Campus JSON and a companion registry. CampusPackStore attaches the registry
only to byte-identical bundle content. If that separate companion is invalid, the verified lessons
and safety blocks stay available without evidence. Inline data stays subject to strict validation.
Translation extraction selects campusPackJSON by name and refuses a missing or empty lesson payload. The additional constant does not change the signed payload,
manifest, release or older clients. A different legacy download has no registry. Never graft local
links onto newer remote lessons. Historical reading, revision markers and review schedules remain
unchanged and provide no assessment results.

CampusPackContent understands an inline learningEvidence object for compatibility testing.
Missing metadata is valid on legacy data. Null, malformed, unsupported or inconsistent metadata
fails validation. Inline distribution remains disabled. Require explicit learning-evidence-v1
support in both manifest and payload, a proven first build and compatibility testing under
[#19](https://github.com/jado-op/athle/issues/19), [#20](https://github.com/jado-op/athle/issues/20)
and [#21](https://github.com/jado-op/athle/issues/21) before enabling it. An unrecognized
required feature prevents installation. [#22](https://github.com/jado-op/athle/issues/22) governs
withdrawals and authenticated repair. [#34](https://github.com/jado-op/athle/issues/34) protects
route codes and registry keys in all supported languages. Integrate reviewed dependencies first.

## Identity and interpretation

- Each objective has a stable source ID, graph concept and positive revision. Ship code keys only.
  A scenario uses lesson#node. A lesson may have one lesson#retrieval. Reject duplicate keys.
  Never derive identity from position, translated text or the selected answer. Legacy quiz indices
  remain outside v1. Keep retired keys reserved.
- Record the actual lesson revision. Increment itemRevision for changed prompt, options or feedback,
  mappingRevision for changed targets, roles or methods, and scoringRevision for changed response
  or grading semantics. Review the three fingerprints against the accepted snapshot in
  [the regression fixture](../../content/test/campus-v1-revisions.json). Every revision and fingerprint
  must match its ledger entry exactly. Review a bump and its replacement fingerprint in the same diff.
  Retain retired ledger rows and append their IDs to the retired set. Never reuse a retired key. A change of educational meaning requires a new source ID and editorial review.
  Semantic equivalence cannot be established from a hash. Do not transfer prior credit on a revision.
- A repeated item ID is the same prompt family even across cosmetic revisions. Encounter, reading,
  exploration, explicit uncertainty and reveal are distinct unscored interactions. A recall or
  explanation prompt with a reveal does not verify production of the answer. A decision to seek
  more information can be appropriate and does not imply personal uncertainty.
- Review alone can score a single choice. CampusScenarioNode.reviewQuestion supplies the same
  interpretation to validation and runtime. Exclude reasonable alternatives and information-seeking
  from wrong answers. Keep recognition distinct from application intent. A choice cannot demonstrate
  independent reasoning, mastery or transfer. No transfer prompt currently ships.
- A mapped item has one primary. Secondary links supply context only. In tr-practice-counts#a the
  immediate decision concerns counting practice as training. Reading why the plan changed is secondary.
  In sc-read-claims#retrieval the first question tests the distinction between lack of proof and
  disproval. Interpreting an interval is secondary. Both parts remain unscored. These choices follow
  the authored rationales. A missing primary cannot promote a secondary. Unmapped questions stay
  available without objective attribution.
- At b9f8c64, 245 of 328 objectives are visible. Of 236 delivered items, 141 can score, 4 support
  exploration only and 91 are self-checks. Five have no direct links. Of 245 visible objectives,
  125 have scored items, 49 only unscored items and 71 none. These counts describe content availability.

## Review and next scope

Run npm test, npm run build twice and npm run verify in content with CI Node 20.
Compare generated hashes. Exercise CampusEvidenceTests, CampusIntegrityTests, signed cache,
catalog, localization, review and legacy decoding. Confirm actual app navigation and free help.
No new personal records, rankings, compulsory learning, intelligence scores, language model,
mastery estimate, adaptive scheduling or publication. Preserve separate Twin and Campus reset.
[3.2B](CAMPUS-3.2B.md) is [prepared only](https://github.com/jado-op/athle/issues/13#issuecomment-7775385634).

The build checks authored prompts against delivered prompts. Mappings are primary first,
then by objective ID. Keep the existing item ledger and also review the companion audit
in content/test/campus-objective-verdict.json. It pins objective wording, type and response
to the objective revision and legacy choice verdicts to the scoring revision. Keep retired
rows. Review fingerprint changes alongside the corresponding revision before accepting them.
Neither audit file ships in the pack.
