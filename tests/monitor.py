"""Check the startup/manual-only policy and purely local cooldown."""
import ast
import runpy
import sys
from pathlib import Path
src = Path("gui.py").read_text()
tree = ast.parse(src)
funcs = {n.name: n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef)}
assert sum(isinstance(n, ast.FunctionDef) and n.name=="desktop" for n in tree.body)==1
assert "tick" not in funcs and "monitor_due" not in funcs
assert "Monitor for updates" not in src
# Only smoke test and local countdown use GTK timeout.
calls = [n for n in ast.walk(tree) if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id == "timeout"]
assert len(calls)==2 and all(isinstance(n.args[0],ast.Constant) and n.args[0].value==1 for n in calls)
def named_calls(fn):
    return {n.func.id for n in ast.walk(funcs[fn]) if isinstance(n,ast.Call) and isinstance(n.func,ast.Name)}
assert named_calls("cooldown_tick")=={"refresh_check_buttons"}
assert named_calls("refresh_check_buttons") <= {"button_text","s","sensitive"}
assert not named_calls("choose") & {"begin","execute","companion_begin","companion_action"}
assert "startup_companion_pending=True; later(lambda:begin(quiet=True))" in src
assert "on(check,'clicked',lambda *_:begin())" in src
assert "on(cc,'clicked',lambda *_:companion_begin())" in src
assert "if action in ('check', 'install'):" in src
assert "not apply and not quiet and cooldown.remaining()" in src
assert "not apply and not startup and cooldown.remaining()" in src
kde=funcs["kdialog_fallback"]
loops=[n for n in kde.body if isinstance(n,ast.While)]
assert len(loops)==1
assert any(isinstance(n,ast.Try) for n in kde.body[:kde.body.index(loops[0])])
sys.argv=["gui.py","unused-engine"]
g=runpy.run_path("gui.py")
now=[100.0]
c=g["CheckCooldown"](lambda:now[0])
assert c.remaining()==0
c.completed()
assert c.remaining()==60
now[0]=159.1
assert c.remaining()==1
now[0]=160
assert c.remaining()==0
c.completed()
assert c.remaining()==60
print("Startup/manual-only GUI, 60-second local cooldown and no polling passed")
