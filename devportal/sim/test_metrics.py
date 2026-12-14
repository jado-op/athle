#!/usr/bin/env python3
"""Reporting regression tests (Phase 2.7 part H §30). Run: test_metrics.py [RESULTS_DIR]

Synthetic results test each definition; with RESULTS_DIR every real result must also reconcile and match its scenario's
length. The metric dictionary must name every metric the code reports (definitions stay in step across versions)."""
import copy, json, os, sys, unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import metrics as M  # noqa: E402

RESULTS = None


def item(block, sets, performed, **extra):
    return dict(slug="x", block=block, sets=sets, performedSets=performed, **extra)


def week(**fields):
    base = dict(performedSets=0, powerTypes={}, powerTypesPreparation={}, fastFamilies={}, landings=0, development={})
    base.update(fields)
    return base


def result(days, weeks, findings=()):
    return dict(id="t", title="t", days=days, weeks=weeks, findings=list(findings))


def seven(days):
    """Pad to one whole week of days."""
    out = list(days)
    while len(out) < 7:
        out.append(dict(day=len(out) + 1, performed=False, items=[]))
    return out


class Definitions(unittest.TestCase):
    def test_identical_inputs_identical_reports(self):
        r = result(seven([dict(day=1, performed=True, sessionType="gymDevelopment",
                               items=[item("primaryStrength", 3, 3), item("prep", 2, 2)])]),
                   [week(performedSets=5)])
        self.assertEqual(json.dumps(M.metrics(r), sort_keys=True), json.dumps(M.metrics(copy.deepcopy(r)), sort_keys=True))

    def test_planned_is_not_performed(self):
        r = result(seven([dict(day=1, performed=True, sessionType="gymDevelopment", items=[item("primaryStrength", 3, 0)]),
                          dict(day=2, performed=False, sessionType="gymDevelopment", items=[item("primaryStrength", 4, 0)])]),
                   [week(performedSets=0)])
        m = M.metrics(r)
        self.assertEqual(m["workingSets"], 0)
        self.assertEqual(m["prescribedSets"], 3)          # a session that never happened is not even prescribed work
        self.assertEqual(m["exerciseCount"], 0)
        self.assertEqual(M.check(r), [])

    def test_preparation_never_inflates_working_sets(self):
        r = result(seven([dict(day=1, performed=True, sessionType="gymDevelopment",
                               items=[item("prep", 6, 6), item("cooldown", 2, 2), item("accessory", 3, 3)])]),
                   [week(performedSets=11)])
        m = M.metrics(r)
        self.assertEqual((m["workingSets"], m["preparationSets"], m["mobilitySets"]), (3, 6, 2))
        self.assertEqual(M.check(r), [])

    def test_fast_sets_reconcile(self):
        good = result(seven([]), [week(powerTypes={"landing": 5, "sprint": 2}, fastFamilies={"movement": 5},
                                       powerTypesPreparation={"sprint": 2})])
        self.assertEqual(M.check(good), [])
        # The Phase 2.6 table left out the conditioning family; it must be visible and add up.
        cond = result(seven([]), [week(powerTypes={"repeatedEffort": 18}, fastFamilies={"conditioning": 18})])
        self.assertEqual(M.metrics(cond)["fastSetsDirect"]["conditioning"], 18)
        self.assertEqual(M.check(cond), [])
        lost = result(seven([]), [week(powerTypes={"landing": 5}, fastFamilies={"movement": 3})])
        self.assertTrue(any("fast sets" in p for p in M.check(lost)))

    def test_unclassified_stays_visible(self):
        r = result(seven([]), [week(fastUnclassifiedSets=4, unprofiledSets=2)])
        m = M.metrics(r)
        self.assertEqual((m["fastSetsUnclassified"], m["unprofiledSets"]), (4, 2))
        odd = result(seven([dict(day=1, performed=True, items=[item("mystery", 2, 2)])]), [week(performedSets=2)])
        self.assertTrue(any("unknown block" in p for p in M.check(odd)))

    def test_duration_is_whole_weeks(self):
        self.assertEqual(M.metrics(result(seven([]), [week()]))["weeks"], 1)
        short = result(seven([])[:5], [week()])
        self.assertTrue(any("whole weeks" in p for p in M.check(short)))

    def test_unknown_sport_activity_stays_unknown(self):
        r = result(seven([]) + seven([]), [week(development={"speed": "confirmed through sport"}), week(development={})])
        self.assertEqual(M.metrics(r)["sportSpeed"], {"confirmed": 1, "expected": 0, "not from sport": 0, "unknown": 1})

    def test_missing_exposure_is_not_confirmed_absence(self):
        r = result(seven([]), [week(development={"speed": "development required"})])
        s = M.metrics(r)["sportSpeed"]
        self.assertEqual(s["unknown"], 0)
        self.assertEqual(s["not from sport"], 1)          # required and not covered, never "absent from sport"
        self.assertEqual(M.metrics(r)["sprintEfforts"], 0)

    def test_warnings_total_and_by_rule_apart(self):
        f = [dict(rule="SIM-FEAS-ESTIMATE-LOW", severity="warn"), dict(rule="SIM-BAL-NO-POWER", severity="warn"),
             dict(rule="SIM-X", severity="fail")]
        m = M.metrics(result(seven([]), [week()], f))
        self.assertEqual(m["warningsTotal"], 2)
        self.assertEqual(m["warningsByRule"]["SIM-FEAS-ESTIMATE-LOW"], 1)
        self.assertEqual(m["failsTotal"], 1)

    def test_dictionary_names_every_metric(self):
        doc = open(os.path.join(HERE, "..", "..", "docs", "validation-2.7", "metric-dictionary.md")).read()
        self.assertIn(M.METRICS_VERSION, doc)
        for key in M.metrics(result(seven([]), [week()])):
            if key in ("scenario", "title"):
                continue
            self.assertIn(f"`{key}`", doc, f"metric-dictionary.md does not define {key}")


class RealResults(unittest.TestCase):
    def test_every_result_reconciles_and_matches_its_scenario(self):
        if not RESULTS:
            self.skipTest("no results directory given")
        scenarios = os.path.join(HERE, "scenarios")
        rows = M.load(RESULTS)
        self.assertTrue(rows)
        for name, r in rows:
            self.assertEqual(M.check(r), [], name)
            spec = os.path.join(scenarios, name + ".json")
            if os.path.exists(spec):
                self.assertEqual(M.metrics(r)["days"], json.load(open(spec))["days"], name)


if __name__ == "__main__":
    if len(sys.argv) > 1 and not sys.argv[1].startswith("-"):
        RESULTS = sys.argv.pop(1)
    unittest.main()
