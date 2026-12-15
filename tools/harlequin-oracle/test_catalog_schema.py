"""Run with the patched adapter's Python; all Oracle calls are simulated."""

import unittest
from unittest.mock import MagicMock, patch

from click.testing import CliRunner
from harlequin.app import Harlequin
from harlequin.cli import build_cli
from harlequin.components.data_catalog.database_tree import DatabaseTree
from harlequin_oracle import OracleHarlequinConnection
from textual.app import App


def fake_oracle():
    db = MagicMock()
    cursor = db.cursor.return_value.__enter__.return_value

    def execute(sql, **params):
        if "FROM all_tables" in sql:
            cursor.fetchall.return_value = (
                [('SALES"Q',)] if params["owner"] in {"APP", "LOGIN"} else []
            )
        elif "FROM all_tab_columns" in sql:
            cursor.fetchall.return_value = [(f'{params["owner"]}_ID', "NUMBER", "N", 10, 0)]
        else:
            raise AssertionError(f"Unexpected query: {sql}")
        return cursor

    cursor.execute.side_effect = execute
    return db, cursor


class SelectedSchemaTest(unittest.TestCase):
    def test_only_selected_owner_is_loaded_on_demand(self):
        db, cursor = fake_oracle()
        (root,) = OracleHarlequinConnection(db, catalog_schema="APP").get_catalog().items
        self.assertEqual(root.label, "APP")
        (tables,) = root.children
        db.cursor.assert_not_called()
        self.assertEqual([table.label for table in tables.fetch_children()], ['SALES"Q'])
        cursor.execute.assert_called_once_with(
            "SELECT table_name FROM all_tables WHERE owner = :owner ORDER BY table_name",
            owner="APP",
        )

    def test_empty_schema_does_not_fall_back(self):
        db, _ = fake_oracle()
        (root,) = OracleHarlequinConnection(db, catalog_schema="EMPTY").get_catalog().items
        self.assertEqual(root.children[0].fetch_children(), [])
        db.cursor.assert_called_once()

    def test_default_uses_the_upstream_schema_root(self):
        db, _ = fake_oracle()
        with patch("connection.OracleSchemaCatalogItem.from_connection") as default_root:
            connection = OracleHarlequinConnection(db)
            self.assertEqual(connection.get_catalog().items, [default_root.return_value])
            default_root.assert_called_once_with(connection)

    def test_columns_and_preview_are_qualified_for_same_named_tables(self):
        db, cursor = fake_oracle()
        for owner in ("APP", "LOGIN"):
            (root,) = OracleHarlequinConnection(db, catalog_schema=owner).get_catalog().items
            (table,) = root.children[0].fetch_children()
            (column,) = table.fetch_children()
            self.assertEqual(column.label, f"{owner}_ID")
            self.assertEqual(cursor.execute.call_args.kwargs, {"owner": owner, "table_name": 'SALES"Q'})
            qualified = f'"{owner}"."SALES""Q"'
            self.assertEqual(table.query_name, qualified)
            driver = MagicMock()
            ((label, preview),) = table.INTERACTIONS
            self.assertEqual(label, "Preview Data")
            preview(table, driver)
            driver.run_query.assert_called_once_with(
                f"SELECT * FROM {qualified} WHERE ROWNUM <= 100", title='Preview: SALES"Q'
            )

    def test_harlequin_cli_passes_schema_to_oracle(self):
        db, _ = fake_oracle()
        argv = [
            "--profile", "None", "--adapter", "oracle", "--catalog-schema", "APP",
            "--tns", "mock-dsn", "--username", "fixture", "--password", "fixture-password",
        ]
        catalogs = []
        with (
            patch("adapter.OracleHarlequinAdapter._ensure_thick_mode"),
            patch("oracledb.connect", return_value=db) as login,
            patch.object(Harlequin, "run", autospec=True, side_effect=lambda app: catalogs.append(app.adapter.connect().get_catalog())),
        ):
            result = CliRunner().invoke(build_cli(argv), argv)
        self.assertEqual(result.exit_code, 0, result.output or repr(result.exception))
        login.assert_called_once_with(dsn="mock-dsn", user="fixture", password="fixture-password")
        self.assertEqual([item.label for item in catalogs[0].items], ["APP"])
        db.cursor.assert_not_called()


class CatalogTreeTest(unittest.IsolatedAsyncioTestCase):
    async def test_selected_schema_expands_tables_and_columns(self):
        db, _ = fake_oracle()
        tree = DatabaseTree()

        class TreeApp(App):
            def compose(self):
                yield tree

        async def child(node):
            for _ in range(50):
                if node.children and node.children[0].data.label != "Loading…":
                    return node.children[0]
                await pilot.pause(0.04)
            self.fail(f"Catalog children did not load under {node.data.label}")

        async with TreeApp().run_test() as pilot:
            tree.catalog = OracleHarlequinConnection(db, catalog_schema="APP").get_catalog()
            schema = await child(tree.root)
            self.assertEqual(schema.data.label, "APP")
            db.cursor.assert_not_called()
            schema.expand()
            tables = await child(schema)
            self.assertEqual(tables.data.label, "Tables")
            tables.expand()
            table = await child(tables)
            self.assertEqual(table.data.label, 'SALES"Q')
            table.expand()
            column = await child(table)
            self.assertEqual(column.data.label, "APP_ID")


if __name__ == "__main__":
    unittest.main()
