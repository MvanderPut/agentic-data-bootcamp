import base64
import contextlib
import io
import json
import runpy
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from uuid import UUID


SCRIPT = Path(__file__).with_name("prepare-artifacts.py")
FACTORY = runpy.run_path(str(SCRIPT))
WORKSPACE_ID = str(UUID(int=1))
LAKEHOUSE_ID = str(UUID(int=2))
NOTEBOOK_IDS = {
    "bronze": str(UUID(int=3)),
    "silver": str(UUID(int=4)),
    "gold": str(UUID(int=5)),
}


class PrepareArtifactsTests(unittest.TestCase):
    def test_pipeline_runs_only_core_stages_in_order(self):
        definition = FACTORY["pipeline"](WORKSPACE_ID, dict(reversed(list(NOTEBOOK_IDS.items()))))
        activities = definition["properties"]["activities"]
        self.assertEqual([activity["name"] for activity in activities], ["bronze", "silver", "gold"])
        for index, activity in enumerate(activities):
            with self.subTest(stage=activity["name"]):
                expected = [] if index == 0 else [{
                    "activity": activities[index - 1]["name"],
                    "dependencyConditions": ["Succeeded"],
                }]
                self.assertEqual(activity["dependsOn"], expected)
                self.assertEqual(activity["policy"]["retry"], 0)
                self.assertEqual(activity["typeProperties"], {
                    "notebookId": NOTEBOOK_IDS[activity["name"]],
                    "workspaceId": WORKSPACE_ID,
                })

    def test_pipeline_rejects_missing_or_optional_stages(self):
        for ids in (
            {key: value for key, value in NOTEBOOK_IDS.items() if key != "gold"},
            {**NOTEBOOK_IDS, "mlv": str(UUID(int=6))},
        ):
            with self.subTest(stages=tuple(ids)):
                with self.assertRaisesRegex(ValueError, "MLV is a separate optional notebook"):
                    FACTORY["pipeline"](WORKSPACE_ID, ids)

    def test_pipeline_rejects_duplicate_core_notebook_ids(self):
        ids = {**NOTEBOOK_IDS, "gold": NOTEBOOK_IDS["silver"]}
        with self.assertRaisesRegex(ValueError, "different notebook"):
            FACTORY["pipeline"](WORKSPACE_ID, ids)

    def test_cli_writes_three_stage_pipeline_definition(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            ids_path = root / "notebook-ids.json"
            ids_path.write_text(json.dumps(NOTEBOOK_IDS), encoding="utf-8")
            output = root / "pipeline"
            args = [
                str(SCRIPT), "pipeline", "--workspace-id", WORKSPACE_ID,
                "--notebook-ids", str(ids_path), "--output", str(output),
            ]
            with patch.object(sys, "argv", args), contextlib.redirect_stdout(io.StringIO()):
                FACTORY["main"]()
            request = json.loads((output / "pl_bootcamp_build.request.json").read_text(encoding="utf-8"))
            part = request["definition"]["parts"][0]
            definition = json.loads(base64.b64decode(part["payload"]))
            self.assertEqual(definition, FACTORY["pipeline"](WORKSPACE_ID, NOTEBOOK_IDS))
            self.assertEqual(part["path"], "pipeline-content.json")
            self.assertEqual(
                json.loads((output / part["path"]).read_text(encoding="utf-8")), definition,
            )

    def test_optional_mlv_shell_retains_its_fixed_checks(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "mlv"
            args = [
                str(SCRIPT), "shells", "--stage", "mlv",
                "--workspace-id", WORKSPACE_ID, "--lakehouse-id", LAKEHOUSE_ID,
                "--output", str(output),
            ]
            with patch.object(sys, "argv", args), contextlib.redirect_stdout(io.StringIO()):
                FACTORY["main"]()
            notebook = json.loads((output / "nb_bootcamp_mlv.ipynb").read_text(encoding="utf-8"))
            request = json.loads((output / "nb_bootcamp_mlv.request.json").read_text(encoding="utf-8"))
            self.assertEqual(
                json.loads(base64.b64decode(request["definition"]["parts"][0]["payload"])), notebook,
            )
        cells = notebook["cells"]
        namespace = {}
        exec("".join(cells[1]["source"]), namespace)
        self.assertEqual(set(namespace["_BOOTCAMP_CHECKS"]), {"mlv"})
        self.assertIn('validate_bootcamp(spark, "mlv")', "".join(cells[-1]["source"]))
        self.assertFalse(any("fixed-baseline" in cell["metadata"].get("tags", []) for cell in cells))
        self.assertEqual(notebook["metadata"]["dependencies"]["lakehouse"]["default_lakehouse"], LAKEHOUSE_ID)

    def test_core_shells_do_not_load_mlv_checks(self):
        for stage in NOTEBOOK_IDS:
            with self.subTest(stage=stage):
                namespace = {}
                exec(FACTORY["validator_source"](stage), namespace)
                self.assertEqual(set(namespace["_BOOTCAMP_CHECKS"]), {stage})
                self.assertTrue(
                    {"gold.customer_current", "gold.sales_daily"}.isdisjoint(
                        namespace["_BOOTCAMP_LAYER_TABLES"][stage]
                    )
                )


if __name__ == "__main__":
    unittest.main()
