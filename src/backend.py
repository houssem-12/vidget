# -*- coding: utf-8 -*-
import hashlib
import json
import os
import platform
import re
import shutil
import signal
import subprocess
import sys
import tarfile
import threading
import time
import urllib.error
import urllib.request
import zipfile

try:
    import pyotherside
except ImportError:
    class _Stub(object):
        @staticmethod
        def send(name, payload=None):
            print("EVENT %s %s" % (name, json.dumps(payload, ensure_ascii=False)))
    pyotherside = _Stub()

APP_ID = "vidget.houssem12"
UA = "Vidget/1.0 (Ubuntu Touch)"
HOME = os.path.expanduser("~")

DATA = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local", "share"), APP_ID)
CACHE_HOME = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache"), APP_ID)
SAVED = os.path.join(CACHE_HOME, "saved")
ENGINE = os.path.join(DATA, "engine")
TMP = os.path.join(DATA, "tmp")
PARTIAL = os.path.join(DATA, "partial")
CACHE = os.path.join(DATA, "cache")
SETTINGS_FILE = os.path.join(DATA, "settings.json")
STATE_FILE = os.path.join(DATA, "state.json")

_m = platform.machine().lower()
KEY = "arm64" if _m in ("aarch64", "arm64") else ("x64" if _m in ("x86_64", "amd64") else None)

TOOLS = {
    "ytdlp": {
        "repo": "yt-dlp/yt-dlp",
        "assets": {"arm64": r"^yt-dlp_linux_aarch64$", "x64": r"^yt-dlp_linux$"},
    },
    "deno": {
        "repo": "denoland/deno",
        "assets": {"arm64": r"^deno-aarch64-unknown-linux-gnu\.zip$",
                   "x64": r"^deno-x86_64-unknown-linux-gnu\.zip$"},
    },
    "ffmpeg": {
        "repo": "yt-dlp/FFmpeg-Builds",
        "assets": {"arm64": r"^ffmpeg-(N-.*|master-latest)-linuxarm64-gpl\.tar\.xz$",
                   "x64": r"^ffmpeg-(N-.*|master-latest)-linux64-gpl\.tar\.xz$"},
    },
}
TOOL_ORDER = ["ytdlp", "deno", "ffmpeg"]

DEFAULTS = {
    "lang": "auto",
    "auto_update": True,
    "last_check": 0,
    "video_dir": os.path.join(SAVED, "video"),
    "audio_dir": os.path.join(SAVED, "audio"),
}

ENGINE_LOCK = threading.RLock()
STATE_LOCK = threading.Lock()
JOBS = {}
_job_counter = [0]
_job_lock = threading.Lock()
SEM = threading.Semaphore(2)
LAST_HEAL = [0.0]

HEAL_RE = re.compile(
    r"Unable to extract|nsig|signature|HTTP Error (400|403)|Sign in to confirm|"
    r"Requested format is not available|player response|challenge|Unsupported URL|JavaScript",
    re.I)


class EngineError(Exception):
    pass


def send(name, payload=None):
    try:
        pyotherside.send(name, payload)
    except Exception:
        pass


def _mkdirs():
    for d in (DATA, ENGINE, TMP, PARTIAL, CACHE):
        os.makedirs(d, exist_ok=True)


def _read_json(path, default):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return default


def _write_json(path, obj):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=1)
    os.replace(tmp, path)


def load_settings():
    s = dict(DEFAULTS)
    s.update(_read_json(SETTINGS_FILE, {}))
    for k in ("video_dir", "audio_dir"):
        if not str(s.get(k, "")).startswith(SAVED + os.sep):
            s[k] = DEFAULTS[k]
    return s


def load_state():
    return _read_json(STATE_FILE, {})


def _set_state(tool, version):
    with STATE_LOCK:
        st = load_state()
        st[tool] = {"version": version, "time": int(time.time())}
        _write_json(STATE_FILE, st)


def fmt_bytes(n):
    try:
        n = float(n)
    except (TypeError, ValueError):
        return ""
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024 or unit == "GB":
            return ("%.0f %s" % (n, unit)) if unit == "B" else ("%.1f %s" % (n, unit))
        n /= 1024.0
    return ""


def fmt_eta(sec):
    try:
        sec = int(float(sec))
    except (TypeError, ValueError):
        return ""
    if sec < 0:
        return ""
    h, r = divmod(sec, 3600)
    m, s = divmod(r, 60)
    return ("%d:%02d:%02d" % (h, m, s)) if h else ("%d:%02d" % (m, s))


def _num(s):
    try:
        return float(s)
    except (TypeError, ValueError):
        return None


def tool_path(name):
    if name == "ytdlp":
        return os.path.join(ENGINE, "yt-dlp")
    if name == "deno":
        return os.path.join(ENGINE, "deno")
    if name == "ffmpeg":
        return os.path.join(ENGINE, "ffmpeg", "ffmpeg")
    raise KeyError(name)


def tool_ok(name):
    p = tool_path(name)
    return os.path.isfile(p) and os.access(p, os.X_OK)


def child_env():
    env = dict(os.environ)
    for k in ("LD_LIBRARY_PATH", "LD_PRELOAD", "PYTHONHOME", "PYTHONPATH",
              "QT_PLUGIN_PATH", "QML2_IMPORT_PATH", "QML_IMPORT_PATH"):
        env.pop(k, None)
    env["TMPDIR"] = TMP
    env["XDG_CACHE_HOME"] = CACHE
    env["PATH"] = ENGINE + os.pathsep + env.get("PATH", "")
    env["PYTHONIOENCODING"] = "utf-8"
    env["LC_ALL"] = "C.UTF-8"
    return env


def _http_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.loads(r.read().decode("utf-8"))


def _http_text(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=25) as r:
        return r.read().decode("utf-8", "replace")


def _latest(name):
    rel = _http_json("https://api.github.com/repos/%s/releases/latest" % TOOLS[name]["repo"])
    pat = re.compile(TOOLS[name]["assets"][KEY])
    asset = None
    for a in rel.get("assets", []):
        if pat.match(a.get("name", "")):
            asset = a
            break
    if asset is None:
        raise EngineError("asset_not_found")
    if name == "ffmpeg":
        version = (asset.get("updated_at") or rel.get("published_at") or "")[:10]
    else:
        version = (rel.get("tag_name") or "").lstrip("v")
    return rel, asset, version


def _expected_sha256(rel, asset):
    d = asset.get("digest") or ""
    if d.startswith("sha256:"):
        return d[7:].lower()
    name = asset["name"]
    for a in rel.get("assets", []):
        n = a.get("name", "")
        if n in ("SHA2-256SUMS", "checksums.sha256", name + ".sha256sum", name + ".sha256"):
            try:
                txt = _http_text(a["browser_download_url"])
            except Exception:
                continue
            for line in txt.splitlines():
                parts = line.split()
                if len(parts) >= 2 and parts[-1].lstrip("*") == name:
                    return parts[0].lower()
                if len(parts) == 1 and n.startswith(name):
                    return parts[0].lower()
    return None


def _download(url, dest, tool, label):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    h = hashlib.sha256()
    done = 0
    last = 0.0
    with urllib.request.urlopen(req, timeout=30) as r, open(dest, "wb") as f:
        total = int(r.headers.get("Content-Length") or 0)
        while True:
            chunk = r.read(256 * 1024)
            if not chunk:
                break
            f.write(chunk)
            h.update(chunk)
            done += len(chunk)
            now = time.time()
            if now - last > 0.3:
                last = now
                pct = (done * 100.0 / total) if total else -1
                send("engine", {"tool": tool, "phase": "download", "pct": pct,
                                "msg": "%s  %s / %s" % (label, fmt_bytes(done), fmt_bytes(total) if total else "?")})
    return h.hexdigest()


def _note(text):
    try:
        with open(os.path.join(DATA, "last-error.txt"), "a", encoding="utf-8") as f:
            f.write(text[:500] + "\n")
    except OSError:
        pass


def _smoke(path, args):
    try:
        r = subprocess.run([path] + args, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                           timeout=120, env=child_env())
        return r.returncode == 0, r.stdout.decode("utf-8", "replace").strip()
    except Exception as e:  # noqa
        return False, str(e)


def _swap(new, dest):
    if os.path.exists(dest):
        try:
            os.replace(dest, dest + ".prev")
        except OSError:
            pass
    os.replace(new, dest)


def install_tool(name, force=False):
    if KEY is None:
        raise EngineError("unsupported_arch")
    _mkdirs()
    with ENGINE_LOCK:
        send("engine", {"tool": name, "phase": "check", "pct": -1, "msg": name})
        rel, asset, version = _latest(name)
        installed = load_state().get(name, {}).get("version")
        if not force and tool_ok(name) and installed == version:
            return False
        sha = _expected_sha256(rel, asset)
        if not sha:
            raise EngineError("no_checksum")
        tmpf = os.path.join(TMP, asset["name"])
        try:
            got = _download(asset["browser_download_url"], tmpf, name, name)
            if got != sha:
                raise EngineError("checksum_mismatch")
            send("engine", {"tool": name, "phase": "install", "pct": -1, "msg": name})
            if name == "ytdlp":
                dest = tool_path("ytdlp")
                new = dest + ".new"
                shutil.move(tmpf, new)
                os.chmod(new, 0o755)
                ok, out = _smoke(new, ["--version"])
                if not ok:
                    _note("smoke " + name + ": " + str(out))
                    os.remove(new)
                    raise EngineError("smoke_failed")
                _swap(new, dest)
            elif name == "deno":
                dest = tool_path("deno")
                new = dest + ".new"
                with zipfile.ZipFile(tmpf) as z:
                    with z.open("deno") as src, open(new, "wb") as out_f:
                        shutil.copyfileobj(src, out_f)
                os.chmod(new, 0o755)
                ok, out = _smoke(new, ["--version"])
                if not ok:
                    _note("smoke " + name + ": " + str(out))
                    os.remove(new)
                    raise EngineError("smoke_failed")
                _swap(new, dest)
            elif name == "ffmpeg":
                d = os.path.dirname(tool_path("ffmpeg"))
                os.makedirs(d, exist_ok=True)
                news = []
                with tarfile.open(tmpf, "r:xz") as tar:
                    for m in tar:
                        base = os.path.basename(m.name)
                        if m.isfile() and base in ("ffmpeg", "ffprobe") and "/bin/" in m.name:
                            new = os.path.join(d, base + ".new")
                            with tar.extractfile(m) as src, open(new, "wb") as out_f:
                                shutil.copyfileobj(src, out_f)
                            os.chmod(new, 0o755)
                            news.append((new, os.path.join(d, base)))
                if len(news) < 1:
                    raise EngineError("archive_invalid")
                for new, dest in news:
                    if os.path.basename(dest) == "ffmpeg":
                        ok, _o = _smoke(new, ["-version"])
                        if not ok:
                            for n2, _d in news:
                                try:
                                    os.remove(n2)
                                except OSError:
                                    pass
                            raise EngineError("smoke_failed")
                for new, dest in news:
                    _swap(new, dest)
            _set_state(name, version)
            return True
        finally:
            try:
                os.remove(tmpf)
            except OSError:
                pass


def installed_version(name):
    if not tool_ok(name):
        return ""
    return load_state().get(name, {}).get("version", "?")


def status():
    tools = {}
    for n in TOOL_ORDER:
        tools[n] = {"installed": tool_ok(n), "version": installed_version(n)}
    return {"supported": KEY is not None, "arch": _m, "tools": tools}


def init():
    _mkdirs()
    s = load_settings()
    threading.Thread(target=_startup_task, daemon=True).start()
    return {"status": status(), "settings": s}


def get_settings():
    return load_settings()


def set_settings(new):
    s = load_settings()
    for k in DEFAULTS:
        if k in new:
            s[k] = new[k]
    _write_json(SETTINGS_FILE, s)
    return s


def _startup_task():
    try:
        s = load_settings()
        if not s.get("auto_update") or KEY is None or not tool_ok("ytdlp"):
            return
        if time.time() - float(s.get("last_check") or 0) < 12 * 3600:
            return
        changed = install_tool("ytdlp")
        s["last_check"] = int(time.time())
        _write_json(SETTINGS_FILE, s)
        if changed:
            send("engine_done", {"ok": True, "updated": ["ytdlp"], "error": "", "status": status()})
    except Exception:
        pass


def install(names):
    def work():
        updated, err = [], ""
        for n in names:
            if n not in TOOLS:
                continue
            try:
                if install_tool(n, force=not tool_ok(n)):
                    updated.append(n)
            except EngineError as e:
                err = str(e)
            except Exception as e:  # network etc.
                err = "network" if isinstance(e, (urllib.error.URLError, OSError)) else str(e)
        send("engine_done", {"ok": not err, "updated": updated, "error": err, "status": status()})
    threading.Thread(target=work, daemon=True).start()
    return True


def check_updates():
    def work():
        res = {}
        for n in TOOL_ORDER:
            try:
                _rel, _asset, ver = _latest(n)
                cur = installed_version(n)
                if not cur:
                    avail = False
                elif n == "ffmpeg":
                    avail = _days_between(cur, ver) >= 60
                else:
                    avail = (cur != ver)
                res[n] = {"latest": ver, "available": avail}
            except Exception:
                res[n] = {"latest": "", "available": False}
        s = load_settings()
        s["last_check"] = int(time.time())
        _write_json(SETTINGS_FILE, s)
        send("updates", res)
    threading.Thread(target=work, daemon=True).start()
    return True


def _days_between(a, b):
    try:
        t1 = time.mktime(time.strptime(a, "%Y-%m-%d"))
        t2 = time.mktime(time.strptime(b, "%Y-%m-%d"))
        return int((t2 - t1) / 86400)
    except Exception:
        return 0


def classify(err):
    e = (err or "").lower()
    if "drm" in e:
        return "drm"
    if "unsupported url" in e:
        return "unsupported"
    if "not available in your country" in e or "geo" in e or "blocked it in your" in e:
        return "geo"
    if "sign in" in e or "log in" in e or "login" in e or "private video" in e or "members-only" in e \
            or "confirm your age" in e or "age-restricted" in e:
        return "login"
    if "unable to extract" in e or "nsig" in e or "signature" in e or "player response" in e:
        return "extract"
    if "timed out" in e or "unable to download" in e or "connection" in e or "name or service" in e \
            or "temporary failure" in e or "getaddrinfo" in e or "network" in e:
        return "network"
    return "other"


def _valid_url(u):
    return isinstance(u, str) and re.match(r"^https?://\S+$", u.strip()) is not None


def _base_args():
    a = [tool_path("ytdlp"), "--no-colors", "--no-warnings",
         "--socket-timeout", "20", "--retries", "5", "--fragment-retries", "5",
         "--extractor-retries", "3", "--no-playlist", "--no-mtime"]
    ck = os.path.join(DATA, "cookies.txt")
    if os.path.isfile(ck):
        a += ["--cookies", ck]
    if tool_ok("deno"):
        a += ["--js-runtimes", "deno:" + tool_path("deno")]
    if tool_ok("ffmpeg"):
        a += ["--ffmpeg-location", os.path.dirname(tool_path("ffmpeg"))]
    return a


def _heal():
    if KEY is None or time.time() - LAST_HEAL[0] < 1800:
        return False
    LAST_HEAL[0] = time.time()
    try:
        return install_tool("ytdlp")
    except Exception:
        return False


def get_info(url, req):
    def work():
        if not _valid_url(url) or not tool_ok("ytdlp"):
            send("info", {"req": req, "ok": False, "code": "unsupported" if tool_ok("ytdlp") else "no_engine"})
            return
        healed = False
        while True:
            try:
                r = subprocess.run(_base_args() + ["--skip-download", "-J", "--", url.strip()],
                                   stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                   timeout=150, env=child_env())
                out = r.stdout.decode("utf-8", "replace")
                err = r.stderr.decode("utf-8", "replace")
                if r.returncode == 0 and out.strip():
                    j = json.loads(out)
                    heights = sorted({f.get("height") for f in j.get("formats", [])
                                      if f.get("height") and f.get("vcodec") not in (None, "none")}, reverse=True)
                    send("info", {"req": req, "ok": True, "title": j.get("title") or "",
                                  "uploader": j.get("uploader") or j.get("channel") or "",
                                  "duration": int(j.get("duration") or 0),
                                  "thumb": j.get("thumbnail") or "",
                                  "site": j.get("extractor_key") or "",
                                  "heights": heights})
                    return
                if not healed and HEAL_RE.search(err) and _heal():
                    healed = True
                    continue
                send("info", {"req": req, "ok": False, "code": classify(err), "detail": err.strip()[-300:]})
                return
            except subprocess.TimeoutExpired:
                send("info", {"req": req, "ok": False, "code": "network", "detail": "timeout"})
                return
            except Exception as e:  # noqa
                send("info", {"req": req, "ok": False, "code": "other", "detail": str(e)})
                return
    threading.Thread(target=work, daemon=True).start()
    return True


def build_download_args(opts, outdir):
    mode = "audio" if opts.get("mode") == "audio" else "video"
    q = str(opts.get("quality", "best"))
    height = int(q) if q.isdigit() else None
    afmt = opts.get("afmt") if opts.get("afmt") in ("m4a", "mp3", "opus") else "m4a"
    has_ff = tool_ok("ffmpeg")
    a = _base_args()
    a += ["--newline", "--quiet", "--progress",
          "--progress-template", "download:VGP|%(progress.status)s|%(progress.downloaded_bytes)s|"
                                 "%(progress.total_bytes)s|%(progress.total_bytes_estimate)s|"
                                 "%(progress.speed)s|%(progress.eta)s",
          "--progress-template", "postprocess:VGQ|%(progress.postprocessor)s",
          "--print", "before_dl:VGT|%(title)s",
          "--print", "after_move:VGF|%(filepath)s",
          "--restrict-filenames",
          "-P", outdir, "-P", "temp:" + PARTIAL,
          "-o", "%(title).60B [%(id)s].%(ext)s"]
    if mode == "audio":
        if has_ff:
            a += ["-f", "ba/b", "-x", "--audio-format", afmt, "--audio-quality", "0", "--embed-metadata"]
            if afmt in ("mp3", "m4a"):
                a += ["--embed-thumbnail", "--convert-thumbnails", "jpg"]
        else:
            a += ["-f", "ba[ext=m4a]/ba/b"]
    else:
        if has_ff:
            cap = ("[height<=%d]" % height) if height else ""
            a += ["-f", "bv*%s+ba/b%s" % (cap, cap), "-S", "vcodec:h264,acodec:m4a",
                  "--merge-output-format", "mp4"]
        else:
            cap = ("[height<=%d]" % height) if height else ""
            a += ["-f", "b[ext=mp4]%s/b%s/b" % (cap, cap)]
    return a, mode, has_ff


def start_download(opts):
    with _job_lock:
        _job_counter[0] += 1
        jid = _job_counter[0]
    JOBS[jid] = {"proc": None, "cancel": False}
    threading.Thread(target=_run_job, args=(jid, dict(opts)), daemon=True).start()
    return jid


def cancel(jid):
    job = JOBS.get(int(jid))
    if not job:
        return False
    job["cancel"] = True
    p = job.get("proc")
    if p and p.poll() is None:
        try:
            os.killpg(p.pid, signal.SIGTERM)
        except Exception:
            try:
                p.terminate()
            except Exception:
                pass
    return True


def _emit(jid, **kw):
    kw["id"] = jid
    send("job", kw)


def _run_job(jid, opts):
    job = JOBS[jid]
    url = (opts.get("url") or "").strip()
    _emit(jid, st="queued", url=url, title=url, mode=opts.get("mode", "video"), pct=0, speed="", eta="",
          size="", file="", err="")
    if not _valid_url(url):
        _emit(jid, st="failed", err="unsupported")
        return
    if not tool_ok("ytdlp"):
        _emit(jid, st="failed", err="no_engine")
        return
    SEM.acquire()
    try:
        s = load_settings()
        healed = False
        while True:
            if job["cancel"]:
                _emit(jid, st="cancelled")
                return
            outdir = s["audio_dir"] if opts.get("mode") == "audio" else s["video_dir"]
            try:
                os.makedirs(outdir, exist_ok=True)
            except OSError:
                _emit(jid, st="failed", err="folder")
                return
            args, mode, has_ff = build_download_args(opts, outdir)
            streams = 2 if (mode == "video" and has_ff) else 1
            stage = 0
            outfile, last_err = "", ""
            _emit(jid, st="downloading", err="")
            try:
                proc = subprocess.Popen(args + ["--", url], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        env=child_env(), start_new_session=True)
            except Exception as e:  # noqa
                _emit(jid, st="failed", err="other", detail=str(e))
                return
            job["proc"] = proc
            for raw in iter(proc.stdout.readline, b""):
                line = raw.decode("utf-8", "replace").rstrip("\r\n")
                if line.startswith("VGP|"):
                    p = line.split("|")
                    if len(p) >= 7:
                        status_, down, tot, est, spd, eta = p[1], _num(p[2]), _num(p[3]), _num(p[4]), _num(p[5]), p[6]
                        total = tot or est
                        if status_ == "finished":
                            stage += 1
                            _emit(jid, st="processing" if stage >= streams else "downloading",
                                  pct=min(100.0, stage * 100.0 / streams))
                        elif down is not None and total:
                            frac = max(0.0, min(1.0, down / total))
                            _emit(jid, st="downloading", pct=(stage + frac) * 100.0 / streams,
                                  speed=(fmt_bytes(spd) + "/s") if spd else "", eta=fmt_eta(eta),
                                  size=fmt_bytes(total))
                        elif down is not None:
                            _emit(jid, st="downloading", speed=(fmt_bytes(spd) + "/s") if spd else "",
                                  size=fmt_bytes(down))
                elif line.startswith("VGQ|"):
                    _emit(jid, st="processing", speed="", eta="")
                elif line.startswith("VGT|"):
                    _emit(jid, title=line[4:])
                elif line.startswith("VGF|"):
                    outfile = line[4:]
                elif line.startswith("ERROR"):
                    last_err = line
            rc = proc.wait()
            job["proc"] = None
            if job["cancel"]:
                _emit(jid, st="cancelled", speed="", eta="")
                return
            if rc == 0:
                try:
                    fsize = fmt_bytes(os.path.getsize(outfile)) if outfile else ""
                except OSError:
                    fsize = "missing"
                _note("done file=%s size=%s outdir=%s" % (outfile, fsize, outdir))
                _emit(jid, st="done", pct=100, speed="", eta="", file=outfile, fsize=fsize, err="")
                return
            if not healed and HEAL_RE.search(last_err):
                _emit(jid, st="downloading", speed="", eta="", err="updating")
                healed = True
                if _heal():
                    continue
            _emit(jid, st="failed", speed="", eta="", err=classify(last_err), detail=last_err[-300:])
            return
    finally:
        SEM.release()


# manual test: python3 backend.py status | install ytdlp | info URL | dl URL [audio]
if __name__ == "__main__":
    _mkdirs()
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "status":
        print(json.dumps(status(), indent=1))
    elif cmd == "install":
        for t in sys.argv[2:]:
            print(t, "changed" if install_tool(t) else "up-to-date")
    elif cmd == "check":
        check_updates()
        time.sleep(15)
    elif cmd == "info":
        get_info(sys.argv[2], 1)
        time.sleep(60)
    elif cmd == "dl":
        j = start_download({"url": sys.argv[2], "mode": sys.argv[3] if len(sys.argv) > 3 else "video"})
        while any(t.name != "MainThread" and t.is_alive() and not t.daemon for t in threading.enumerate()):
            time.sleep(1)
        time.sleep(1)
        while threading.active_count() > 1:
            time.sleep(1)
