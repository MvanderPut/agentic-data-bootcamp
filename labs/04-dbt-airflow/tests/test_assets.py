import ast
import json
import re
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch
from urllib.parse import unquote, urlsplit
from zipfile import ZipFile

from tools import build_notebook, bundle_skills, package_dbt


ROOT = Path(__file__).resolve().parents[1]


class AssetTests(unittest.TestCase):
    def test_zip_contains_exact_editable_project(self):
        with tempfile.TemporaryDirectory(dir=ROOT) as folder:
            output = Path(folder) / "project.zip"
            package_dbt.package(output)
            expected = {"dbt_project.yml"} | {
                path.relative_to(ROOT).as_posix()
                for path in (ROOT / "models").rglob("*")
                if path.is_file() and path.suffix in {".sql", ".yml", ".yaml"}
            }
            for path in (output, ROOT / "fabric-dbt-hol-project.zip"):
                with self.subTest(archive=path.name), ZipFile(path) as archive:
                    self.assertEqual(set(archive.namelist()), expected)
                    for name in expected:
                        # The checked-in ZIP was built on Windows; compare content, not line endings.
                        self.assertEqual(archive.read(name).replace(b"\r\n", b"\n"),
                                         (ROOT / name).read_bytes().replace(b"\r\n", b"\n"))

    def test_notebook_build_is_self_contained_and_matches_checked_in_copy(self):
        with tempfile.TemporaryDirectory(dir=ROOT) as folder:
            root = Path(folder)
            with patch.object(build_notebook, "ROOT", root):
                generated = json.loads(build_notebook.build().read_text())
            checked_in = json.loads((ROOT / "notebooks/load_sales_lakehouse.ipynb").read_text())
            self.assertEqual(generated, checked_in)

    def test_merge_source_aliases_are_inside_subqueries(self):
        notebook = json.loads((ROOT / "notebooks/load_sales_lakehouse.ipynb").read_text())
        sql = "\n".join(
            "".join(cell["source"])[len("%%sql\n"):]
            for cell in notebook["cells"]
            if "".join(cell["source"]).startswith("%%sql\nMERGE INTO")
        )
        merges = [statement for statement in sql.split(";") if statement.strip()]
        self.assertEqual(len(merges), 3)
        for statement in merges:
            self.assertRegex(statement, r"USING \(SELECT \* FROM VALUES")
            self.assertRegex(statement, r"AS sample\([^)]+\)\) AS source\s+ON")
            self.assertNotRegex(statement, r"AS source\s*\(")
            self.assertNotIn("WHEN MATCHED", statement)

    def test_wrong_lakehouse_stops_before_spark_configuration(self):
        notebook = json.loads((ROOT / "notebooks/load_sales_lakehouse.ipynb").read_text())
        guard = next("".join(c["source"]) for c in notebook["cells"]
                     if "".join(c["source"]).startswith("context ="))
        spark = MagicMock()
        context = SimpleNamespace(runtime=SimpleNamespace(context={"defaultLakehouseName": "other"}))
        with self.assertRaisesRegex(RuntimeError, "Attach sales_lakehouse"):
            exec(guard, {"notebookutils": context, "spark": spark})
        spark.conf.set.assert_not_called()

    def test_preflight_rejects_conflicting_rows_before_any_merge(self):
        notebook = json.loads((ROOT / "notebooks/load_sales_lakehouse.ipynb").read_text())
        sources = ["".join(c["source"]) for c in notebook["cells"]]
        index = next(i for i, source in enumerate(sources) if source.startswith("expected_queries ="))
        self.assertLess(index, next(i for i, source in enumerate(sources) if "MERGE INTO" in source))
        parsed = ast.parse(sources[index])
        expected = ast.literal_eval(parsed.body[0].value)
        self.assertEqual(set(expected), {"customers", "products", "orders"})
        spark = MagicMock()
        spark.sql.return_value.columns = ["id"]
        spark.table.return_value.select.return_value.exceptAll.return_value.limit.return_value.count.return_value = 1
        with self.assertRaisesRegex(RuntimeError, "different or duplicate rows"):
            exec(sources[index], {"spark": spark})
        self.assertEqual(spark.sql.call_count, 1)
        self.assertTrue(all(call.args[0].startswith("SELECT") for call in spark.sql.call_args_list))

    def test_skill_bundle_preserves_content_and_makes_common_links_portable(self):
        with tempfile.TemporaryDirectory(dir=ROOT) as folder:
            root = Path(folder)
            source = root / "source"
            for name in bundle_skills.NAMES:
                skill = source / "skills" / name
                skill.mkdir(parents=True)
                (skill / "SKILL.md").write_text(
                    "---\nname: " + name + "\n---\n"
                    "[Shared](../../common/COMMON-CLI.md#authentication)\n"
                )
            (source / "LICENSE").write_text("Fixture license\n\n")
            output = root / "output"
            with patch.object(bundle_skills, "ROOT", output):
                bundle_skills.bundle(source)
            for name in bundle_skills.NAMES:
                text = (output / "skills" / name / "SKILL.md").read_text()
                self.assertIn("name: " + name, text)
                self.assertIn(bundle_skills.COMMON_URL + "COMMON-CLI.md#authentication", text)
                self.assertIn("../../common/", (source / "skills" / name / "SKILL.md").read_text())
            self.assertEqual((output / "skills/LICENSE").read_text(), "Fixture license\n")

    def test_readme_and_bundled_skill_local_links_resolve(self):
        files = [ROOT / "README.md", *sorted((ROOT / "skills").rglob("*.md"))]
        for path in files:
            prose = re.sub(r"```.*?```", "", path.read_text(encoding="utf-8"), flags=re.DOTALL)
            for link in re.findall(r"\[[^\]]*\]\(([^)]+)\)", prose):
                target = urlsplit(link)
                if target.scheme or not target.path:
                    continue
                resolved = (path.parent / unquote(target.path)).resolve()
                self.assertTrue(resolved.exists(), f"{path.relative_to(ROOT)} -> {link}")

    def test_bundled_skills_have_copilot_compatible_metadata(self):
        for name in bundle_skills.NAMES:
            path = ROOT / "skills" / name / "SKILL.md"
            frontmatter = path.read_text(encoding="utf-8").split("---", 2)[1]
            self.assertRegex(frontmatter, rf"(?m)^name: {re.escape(name)}$")
            block = re.search(r"(?m)^description: >\n((?:[ \t]+[^\n]*\n?)+)", frontmatter)
            self.assertIsNotNone(block, f"Missing folded description in {name}")
            description = " ".join(line.strip() for line in block.group(1).splitlines())
            self.assertGreater(len(description), 0)
            self.assertLessEqual(len(description), 1024, f"Copilot rejects {name}")


if __name__ == "__main__":
    unittest.main()
