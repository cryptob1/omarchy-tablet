#!/bin/bash
# bin/tablet-mode button: the rail button's choices and what each one runs.
python3 - bin/tablet-mode <<'PY'
import importlib.machinery, importlib.util, os, subprocess, sys, tempfile
loader = importlib.machinery.SourceFileLoader("tm", sys.argv[1])
spec = importlib.util.spec_from_loader("tm", loader); tm = importlib.util.module_from_spec(spec); loader.exec_module(tm)
def ok(name, cond): print(("  ok   - " if cond else "  FAIL - ") + "button: " + name)
d = tempfile.mkdtemp()
conf, plugins = d + "/conf", d + "/plugins"
os.makedirs(conf); os.makedirs(plugins)
ok("off runs nothing", tm.button_command("off", conf) is None)
ok("an unknown action runs nothing", tm.button_command("rm", conf) is None)
ok("expose toggles the overview", tm.button_command("expose", conf) == ["omarchy-shell", "expose", "toggle"])
ok("screenshot takes the whole screen", tm.button_command("screenshot", conf)[:3] == ["omarchy", "capture", "screenshot"])
ok("custom without a command runs nothing", tm.button_command("custom", conf) is None)
ok("without Exposé or a command: off and screenshot", tm.button_available(conf, plugins) == ["off", "screenshot"])
os.makedirs(plugins + "/expose.window-overview")
open(plugins + "/expose.window-overview/manifest.json", "w").write("{}")
cmd = conf + "/button-command"
open(cmd, "w").write("#!/bin/sh\n"); os.chmod(cmd, 0o644)
ok("a command that is not executable is not offered", tm.button_available(conf, plugins) == ["off", "expose", "screenshot"])
os.chmod(cmd, 0o755)
ok("custom runs your command", tm.button_command("custom", conf) == [cmd])
ok("everything installed: all four, in order", tm.button_available(conf, plugins) == list(tm.BUTTON_ACTIONS))
env = dict(os.environ, XDG_STATE_HOME=d + "/state")
r = subprocess.run([sys.argv[1], "button", "expose"], env=env, capture_output=True)
ok("the choice is saved", r.returncode == 0 and open(d + "/state/tablet-mode/button").read().strip() == "expose")
r = subprocess.run([sys.argv[1], "button", "bogus"], env=env, capture_output=True)
ok("a bad choice is refused and changes nothing", r.returncode != 0 and open(d + "/state/tablet-mode/button").read().strip() == "expose")
PY
