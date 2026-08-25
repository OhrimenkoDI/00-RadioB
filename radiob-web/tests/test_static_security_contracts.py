import ast
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]


class StaticSecurityContractsTest(unittest.TestCase):
    def _route_functions(self, relative_path: str):
        tree = ast.parse((ROOT / relative_path).read_text(encoding="utf-8"))
        for node in tree.body:
            if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                continue
            methods = []
            for decorator in node.decorator_list:
                if isinstance(decorator, ast.Call) and isinstance(decorator.func, ast.Attribute):
                    methods.append(decorator.func.attr.lower())
            if methods:
                yield node, methods

    def test_all_unsafe_business_routes_require_csrf(self):
        for path in (
            "app/routers/components.py",
            "app/routers/documents.py",
            "app/routers/images.py",
            "app/routers/inventory.py",
            "app/routers/locations.py",
            "app/routers/users.py",
        ):
            for function, methods in self._route_functions(path):
                if not {"post", "put", "patch", "delete"}.intersection(methods):
                    continue
                source = ast.unparse(function)
                self.assertIn("Depends(verify_csrf)", source, f"{path}:{function.name}")

    def test_business_routes_require_authentication(self):
        for path in (
            "app/routers/components.py",
            "app/routers/documents.py",
            "app/routers/images.py",
            "app/routers/inventory.py",
            "app/routers/locations.py",
            "app/routers/meta.py",
            "app/routers/users.py",
        ):
            for function, _ in self._route_functions(path):
                source = ast.unparse(function)
                self.assertTrue(
                    "Depends(get_current_user)" in source or "Depends(require_admin)" in source,
                    f"{path}:{function.name}",
                )

    def test_logout_requires_authentication_and_csrf(self):
        routes = {function.name: ast.unparse(function) for function, _ in self._route_functions("app/routers/auth.py")}
        self.assertIn("Depends(get_current_user)", routes["logout"])
        self.assertIn("Depends(verify_csrf)", routes["logout"])

    def test_user_deletion_has_admin_safeguards(self):
        source = (ROOT / "app/routers/users.py").read_text(encoding="utf-8")
        self.assertIn("Нельзя удалить собственную учётную запись", source)
        self.assertIn("Нельзя удалить последнего администратора", source)

    def test_known_session_secrets_are_rejected(self):
        config = (ROOT / "app/config.py").read_text(encoding="utf-8")
        compose = (ROOT / "docker-compose.yml").read_text(encoding="utf-8")
        self.assertIn("len(SESSION_SECRET) < 32", config)
        self.assertIn("SESSION_SECRET is required", compose)
        self.assertNotIn("${SESSION_SECRET:-", compose)

    def test_docker_context_excludes_secrets_and_uploads(self):
        ignored = set((ROOT / ".dockerignore").read_text(encoding="utf-8").splitlines())
        self.assertIn(".env", ignored)
        self.assertIn("uploads/", ignored)

    def test_stylesheet_url_is_cache_busted(self):
        main = (ROOT / "app/main.py").read_text(encoding="utf-8")
        self.assertIn("STYLE_VERSION = hashlib.sha256", main)
        for path in ("app/templates/index.html", "app/templates/admin_users.html"):
            template = (ROOT / path).read_text(encoding="utf-8")
            self.assertIn("/static/style.css?v={{ style_version }}", template)


if __name__ == "__main__":
    unittest.main()
