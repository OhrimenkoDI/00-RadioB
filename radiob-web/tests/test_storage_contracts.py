from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]


class StorageContractsTest(unittest.TestCase):
    def test_migration_preserves_legacy_cells_and_quantities(self):
        migration = (ROOT / "alembic/versions/0004_storage_inventory.py").read_text(encoding="utf-8")
        self.assertIn("trim(cell)", migration)
        self.assertIn("INSERT INTO stock_balances", migration)
        self.assertIn("Начальный остаток", migration)

    def test_inventory_quantity_is_not_directly_editable(self):
        template = (ROOT / "app/templates/index.html").read_text(encoding="utf-8")
        components = (ROOT / "app/routers/components.py").read_text(encoding="utf-8")
        self.assertIn('id="f-quantity" readonly', template)
        self.assertIn("Количество и место изменяются только складскими операциями", components)

    def test_image_ui_supports_drop_and_clipboard_paste(self):
        javascript = (ROOT / "app/static/app.js").read_text(encoding="utf-8")
        self.assertIn('zone.addEventListener("drop"', javascript)
        self.assertIn('zone.addEventListener("paste"', javascript)
        self.assertIn("clipboard.png", javascript)

    def test_component_images_are_staged_until_card_save(self):
        javascript = (ROOT / "app/static/app.js").read_text(encoding="utf-8")
        self.assertIn('() => state.componentMode === "edit"', javascript)
        self.assertIn("stageComponentImageDelete", javascript)
        self.assertIn("await applyComponentImageChanges(saved.id)", javascript)
        self.assertIn("clearPendingComponentImages();", javascript)

    def test_detail_screen_sections_are_in_requested_columns(self):
        template = (ROOT / "app/templates/index.html").read_text(encoding="utf-8")
        left_start = template.index("<!-- LEFT PANE: components -->")
        right_start = template.index("<!-- RIGHT PANE: images and storage balances -->")
        main_end = template.index("</main>", right_start)
        left_pane = template[left_start:right_start]
        right_pane = template[right_start:main_end]

        self.assertIn('id="document-form"', left_pane)
        self.assertNotIn('id="component-images"', left_pane)
        self.assertNotIn('id="stock-rows"', left_pane)
        self.assertIn('id="component-images"', right_pane)
        self.assertIn('id="stock-rows"', right_pane)
        self.assertNotIn('id="document-form"', right_pane)


if __name__ == "__main__":
    unittest.main()
