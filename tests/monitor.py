"""Guard the startup/manual-only GUI network policy without GTK or network."""
import ast
from pathlib import Path
src = Path("gui.py").read_text()
tree = ast.parse(src)
funcs = {n.name: n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef)}
assert "tick" not in funcs and "monitor_due" not in funcs
assert "Monitor for updates" not in src and "import time" not in src
# Only the explicitly isolated one-shot smoke test uses a timeout.
calls = [n for n in ast.walk(tree) if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id == "timeout"]
assert len(calls) == 1 and isinstance(calls[0].args[0], ast.Constant) and calls[0].args[0].value == 1
choose = funcs["choose"]
assert not any(isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id in {"begin", "execute", "companion_begin", "companion_action"} for n in ast.walk(choose))
assert "startup_companion_pending=True; later(lambda:begin(quiet=True))" in src
assert "on(check,'clicked',lambda *_:begin())" in src
assert "on(cc,'clicked',lambda *_:companion_begin())" in src
assert "if action in ('check', 'install'):" in src
print("Startup/manual-only GUI checks; no periodic or folder-change polling")

# KDE fallback startup must remain outside its interactive menu loop.
kde = funcs['kdialog_fallback']
loops = [n for n in kde.body if isinstance(n, ast.While)]
assert len(loops) == 1
assert any(isinstance(n, ast.Try) for n in kde.body[:kde.body.index(loops[0])])
