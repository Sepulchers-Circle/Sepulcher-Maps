"""Exercise the GUI's scheduling policy without GTK or network."""
import runpy
import sys
sys.argv = ["gui.py", "unused-engine"]
g = runpy.run_path("gui.py")
due = g["monitor_due"]
assert not due(False, False, 10000, 0, False)
assert not due(True, True, 10000, 0, False)
assert not due(True, False, 1799, 0, False)
assert due(True, False, 1800, 0, False)
assert not due(True, False, 3599, 0, True)
assert due(True, False, 3600, 0, True)
print("GUI monitoring opt-in, cadence and error cooldown passed")
