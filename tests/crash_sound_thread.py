"""Brings on, at will, the engine crash of docs/DEBUGGING.md, fault 9. Linux, gdb, and Godot 4.5.1's own Linux build only.

    python3 tests/crash_sound_thread.py /path/to/Godot_v4.5.1-stable_linux.x86_64 [seconds]

The engine's sound thread takes a voice's settings and then copies them. A breakpoint between the two, which lets it go on
at once, makes that moment long enough for the game to go on two frames and free them. The game's own Sound changes places
meanwhile, so that levels are always on their way. Ends 1 if the game crashed, 0 if it went on, 2 if nothing was measured.
"""
import os, re, subprocess, sys, tempfile, time

AT = "0x38ff05c"     # in that build: AudioServer::_mix_step, just after bus_details.load()
DRIVER = '''extends SceneTree
var n := 0
func _process(_d: float) -> bool:
	n += 1
	if n % 40 == 0: root.get_node("Sound").ambience(["hall", "wing1"][n / 40 % 2])
	if n % 1000 == 0: print("frame ", n)
	return false
'''
GDB = f'''
import gdb, threading, time
for c in ("set pagination off", "set confirm off", "set non-stop on", "handle SIGSEGV stop print nopass"): gdb.execute(c)
class Pause(gdb.Breakpoint):
    hits = 0
    def stop(self):
        Pause.hits += 1
        return False
Pause("*{AT}")
def stopped(ev):
    if isinstance(ev, gdb.SignalEvent):
        ev.inferior_thread.switch()
        print("CRASHED", ev.stop_signal, flush=True); gdb.execute("x/i $pc"); gdb.execute("bt 4"); gdb.execute("kill")
gdb.events.stop.connect(stopped)
def end():
    print("MIXED", Pause.hits, flush=True)
    if gdb.selected_inferior().pid: gdb.execute("kill")
threading.Thread(target=lambda: (time.sleep(SECS), gdb.post_event(end)), daemon=True).start()
'''

def main():
    engine, secs = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 15
    if "4.5.1.stable.official.f62fdbde1" not in subprocess.run([engine, "--version"], capture_output=True, text=True).stdout:
        sys.exit("the place of the breakpoint is known only for the official 4.5.1 build")
    with tempfile.TemporaryDirectory() as d:
        open(d + "/driver.gd", "w").write(DRIVER)
        open(d + "/pause.py", "w").write(GDB.replace("SECS", str(secs)))
        gdb = subprocess.Popen(["gdb", "-nx", "-q", "-ex", f"source {d}/pause.py", "-ex", "run &", "--args", engine, "--headless", "--path", ".",
            "--fixed-fps", "60", "-s", d + "/driver.gd"], stdin=subprocess.PIPE, stdout=open(d + "/out", "w"), stderr=subprocess.STDOUT,
            text=True, env=dict(os.environ, XDG_DATA_HOME=d))
        time.sleep(secs + 5)
        gdb.kill()               # gdb stays when the game is gone; the game, if it is still there, goes with gdb
        gdb.wait()
        out = open(d + "/out").read()
    frames = re.findall(r"^frame (\d+)", out, re.M)
    crashed = "CRASHED" in out
    if crashed: print(out[out.index("CRASHED"):])
    print("%s after %s frames" % ("CRASHED" if crashed else "no crash", frames[-1] if frames else 0))
    return 1 if crashed else 0 if frames and "MIXED" in out else 2

if __name__ == "__main__":
    sys.exit(main())
