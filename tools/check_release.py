#!/usr/bin/env python3
"""What a file must be before a player gets it. Each question prints PASS or FAIL; one FAIL and it ends with 1.

  check_release.py apk FILE [--cert SHA256] [--code N] [--name V] [--target N] [--abis a,b] [--v2]
  check_release.py aab FILE [--cert SHA256] [--code N] [--name V] [--target N]     (BUNDLETOOL: the bundletool .jar)
                                  --v2: Android's own build tool signs the emulator's copy that way only; no player gets it
  check_release.py exe FILE [--name V]
  check_release.py same A B        the two hold the same files, signatures aside
  check_release.py secrets         no key or password in the project or anywhere in its history

ANDROID_HOME: the Android tools."""
import argparse, glob, os, re, struct, subprocess, sys, zipfile

PACKAGE = "com.teamgrefy.forgottenlibrary"
# the second is Godot's own, made from the package's name, and lets nobody else in
MAY = {"android.permission.VIBRATE", PACKAGE + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"}
DEBUG = "780624cf2132a767ebdb00c79437f93840764d7d531c0c140c2de58f2bfa913e"      # the key of every trial build: public
SIGNS = re.compile(r"META-INF/([^/]+\.(SF|RSA|EC|DSA)|MANIFEST\.MF)$")
NOT_FOR_PLAYERS = re.compile(r"assets/(tests|tools|art_src|docs|build|android)/|\.(keystore|jks|p12|pem|env|py|sh)$|export_presets|export_credentials")
# let through: the trial key's password, known to all, and the wrong one the rehearsal tries on purpose
KEY_FILE = re.compile(r"\.(keystore|jks|p12|pfx|pem|key)$|export_credentials\.cfg$|(^|/)\.env|release\.keystore", re.I)
KEY_WORDS = re.compile(rb"-----BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{50}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}"
                       rb"|(?:KEYSTORE_PASSWORD|storePassword|keyPassword)[\"' ]*[=:][\"' ]*(?!android\b|not-the-password\b)[A-Za-z0-9!@#%^&*_+-]{6,}")
bad = 0


def say(ok, what):
    global bad
    bad += not ok
    print(("PASS " if ok else "FAIL ") + what)


def out(*cmd, **kw):
    # a line the Java tools print about themselves is no answer
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **kw)
    return r.returncode, r.stdout.decode(errors="replace")


def tool(name):
    found = sorted(glob.glob(os.environ["ANDROID_HOME"] + "/build-tools/*/" + name), key=lambda p: [int(x) for x in re.findall(r"\d+", p)])
    return found[-1] if found else sys.exit("no %s in ANDROID_HOME" % name)


def files(path):
    z = zipfile.ZipFile(path)
    say(z.testzip() is None, "every file inside is whole")
    odd = [n for n in z.namelist() if NOT_FOR_PLAYERS.search(n)]
    say(not odd, "holds no tests, tools or keys %s" % odd[:5])


def signed(certs, want):
    say(len(certs) == 1, "one signer")
    cert = certs[0] if certs else ""
    if want:
        say(cert == want.lower(), "signed with the expected key (%s...)" % cert[:16])
        if want.lower() == DEBUG:
            print("NOTE the key is the public trial key: this file is not for a store")
    else:
        say(cert not in ("", DEBUG), "signed with a key of its own, not the trial one (%s...)" % cert[:16])


def wanted(have, a):
    for what, value in (("code", a.code), ("name", a.name), ("target", a.target)):
        if value:
            say(have[what] == value, "%s is %s (%s)" % (what, value, have[what]))


def apk(a):
    code, t = out(tool("apksigner"), "verify", "-v", "--print-certs", a.file)
    kinds = ["v2"] if a.v2 else ["v2", "v3"]
    say(code == 0 and all("(APK Signature Scheme %s): true" % k in t for k in kinds), "the signature holds (%s)" % ", ".join(kinds))
    signed(re.findall(r"certificate SHA-256 digest: ([0-9a-f]{64})", t), a.cert)
    say(out(tool("zipalign"), "-c", "-P", "16", "4", a.file)[0] == 0, "laid out for phones with 16 KB pages")
    b = out(tool("aapt2"), "dump", "badging", a.file)[1]
    one = lambda r: (re.findall(r, b) or [""])[0]
    say(one(r"package: name='([^']+)'") == PACKAGE, "is " + PACKAGE)
    say("application-debuggable" not in b, "cannot be opened by a debugger")
    asks = set(re.findall(r"uses-permission: name='([^']+)'", b))
    say(asks <= MAY, "asks for nothing but vibration %s" % sorted(asks - MAY))
    say("allowBackup(0x01010280)=false" in out(tool("aapt2"), "dump", "xmltree", a.file, "--file", "AndroidManifest.xml")[1], "its save is not copied off the phone")
    wanted({"code": one(r"versionCode='(\d+)'"), "name": one(r"versionName='([^']+)'"), "target": one(r"targetSdkVersion:'(\d+)'")}, a)
    if a.abis:
        abis = {n.split("/")[1] for n in zipfile.ZipFile(a.file).namelist() if n.startswith("lib/")}
        say(abis == set(a.abis.split(",")), "made for %s" % sorted(abis))
    files(a.file)


def aab(a):
    code, t = out("jarsigner", "-verify", a.file)
    say(code == 0 and "jar verified" in t, "the signature holds")
    signed([x.replace(":", "").lower() for x in re.findall(r"SHA256: ([0-9A-F:]{95})", out("keytool", "-printcert", "-jarfile", a.file)[1])][:1], a.cert)
    jar = os.environ["BUNDLETOOL"]
    say(out("java", "-jar", jar, "validate", "--bundle=" + a.file)[0] == 0, "bundletool takes it")
    m = out("java", "-jar", jar, "dump", "manifest", "--bundle=" + a.file)[1]
    one = lambda r: (re.findall(r, m) or [""])[0]
    say(one(r'package="([^"]+)"') == PACKAGE, "is " + PACKAGE)
    say('debuggable="true"' not in m, "cannot be opened by a debugger")
    asks = set(re.findall(r'<uses-permission [^>]*android:name="([^"]+)"', m))
    say(asks <= MAY, "asks for nothing but vibration %s" % sorted(asks - MAY))
    say('allowBackup="false"' in m, "its save is not copied off the phone")
    wanted({"code": one(r'versionCode="(\d+)"'), "name": one(r'versionName="([^"]+)"'), "target": one(r'targetSdkVersion="(\d+)"')}, a)
    files(a.file)


def exe(a):
    d = open(a.file, "rb").read()
    pe = struct.unpack_from("<I", d, 60)[0]
    say(d[:2] == b"MZ" and d[pe:pe + 4] == b"PE\0\0" and struct.unpack_from("<H", d, pe + 4)[0] == 0x8664, "a 64-bit Windows program")
    say(d.rstrip(b"\0")[-4:] == b"GDPC" or b"GDPC" in d[-64:], "the game is inside it")
    for word in ("The Forgotten Library", "Team Grefy") + ((a.name,) if a.name else ()):
        say(word.encode("utf-16-le") in d, "says %s" % word)
    if not struct.unpack_from("<II", d, pe + 24 + 112 + 32)[1]:
        print("NOTE no Windows certificate: SmartScreen will warn whoever opens it")


def same(a):
    lists = [{i.filename: (i.CRC, i.file_size) for i in zipfile.ZipFile(p).infolist() if not SIGNS.match(i.filename)} for p in (a.file, a.other)]
    odd = sorted(k for k in lists[0].keys() | lists[1].keys() if lists[0].get(k) != lists[1].get(k))
    say(not odd and len(lists[0]) > 100, "%d files, the same before and after signing %s" % (len(lists[0]), odd[:5]))


def secrets(_):
    git = lambda *c, **kw: subprocess.run(("git",) + c, stdout=subprocess.PIPE, check=True, **kw).stdout
    say(git("rev-parse", "--is-shallow-repository").strip() == b"false", "the whole history is here to be read")
    objects = [l.split(" ", 1) for l in git("rev-list", "--all", "--objects").decode(errors="replace").splitlines()]
    names = sorted({o[1] for o in objects if len(o) > 1 and KEY_FILE.search(o[1])})
    say(not names, "no key file was ever kept %s" % names)
    name = {o[0]: o[1] if len(o) > 1 else "" for o in objects}
    sizes = git("cat-file", "--batch-check=%(objecttype) %(objectname) %(objectsize)", input="\n".join(name).encode()).decode().splitlines()
    ids = [x[1] for x in map(str.split, sizes) if x[0] == "blob" and int(x[2]) < 2000000]
    data, at, found = git("cat-file", "--batch", input="\n".join(ids).encode()), 0, []
    for i in ids:
        end = data.index(b"\n", at)
        size = int(data[at:end].split()[2])
        if KEY_WORDS.search(data, end + 1, end + 1 + size):
            found.append("%s in %s" % (i[:9], name[i]))         # where, never what
        at = end + size + 2
    say(not found, "no key or password in %d versions of its files %s" % (len(ids), found))


p = argparse.ArgumentParser()
p.add_argument("what", choices=["apk", "aab", "exe", "same", "secrets"])
p.add_argument("file", nargs="?")
p.add_argument("other", nargs="?")
for o in ("cert", "code", "name", "target", "abis"):
    p.add_argument("--" + o)
p.add_argument("--v2", action="store_true")
args = p.parse_args()
globals()[args.what](args)
sys.exit(1 if bad else 0)
