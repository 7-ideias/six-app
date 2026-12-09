#!/usr/bin/env python3
"""Composed local web: explicit rebuild, immutable published snapshots, normal Chrome."""
import fcntl
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time

from dev_web_production_server import create_http_server, validate_build

ROOT = Path(__file__).resolve().parents[1]
STATE = ROOT / ".dart_tool/six_web_local"


def main():
    os.chdir(ROOT)
    STATE.mkdir(parents=True, exist_ok=True)
    request = STATE / "update"
    if "--update" in sys.argv:
        probe = (STATE / "lock").open("w")
        try:
            fcntl.flock(probe, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            pass
        else:
            raise SystemExit("Six Web Local não está iniciado. Execute o Run principal.")
        pending = STATE / f"update-{os.getpid()}.tmp"
        pending.write_text(str(time.time_ns()))
        pending.replace(request)
        print("[SIX LOCAL] Atualização solicitada. Aguarde o aviso no Run principal e pressione F5.")
        return

    lock = (STATE / "lock").open("w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raise SystemExit("Six Web Local já está em execução.")
    stopped = threading.Event()
    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, lambda *_: stopped.set())
    env = dict(os.environ)
    env.setdefault("SIXAPP_PUBLIC_API_BASE_URL", env.get("API_BASE_URL", "http://localhost:8082"))
    env.setdefault("SIXAPP_WEB_OPTIMIZATION", "1")
    env.setdefault("SIXAPP_REUSE_WEB_BUILD", "1")
    log_path = STATE / "build.log"

    def build():
        print("[SIX LOCAL] Preparando atualização…", flush=True)
        started = time.monotonic()
        with log_path.open("w") as log:
            process = subprocess.Popen(["bash", "scripts/build_web_with_public_home.sh"],
                                       env=env, stdout=log, stderr=subprocess.STDOUT,
                                       start_new_session=True)
            while process.poll() is None:
                if stopped.wait(.2):
                    os.killpg(process.pid, signal.SIGTERM)
                    try:
                        process.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        os.killpg(process.pid, signal.SIGKILL)
                        process.wait()
                    return False
            if process.returncode:
                print(log_path.read_text(), file=sys.stderr, flush=True)
                print("[SIX LOCAL] Falha. Última versão preservada. Corrija e execute Six Web Atualizar.",
                      file=sys.stderr, flush=True)
                return False
        print(f"[SIX LOCAL] Build validado em {time.monotonic() - started:.1f}s.", flush=True)
        return True

    # Reserve the port before compiling; never stop an unrelated process.
    server = create_http_server("127.0.0.1", int(env.get("SIXAPP_WEB_PORT", "39441")), ROOT / "build/web")
    handler = server.RequestHandlerClass
    original_end_headers = handler.end_headers

    def end_headers(self):
        self.send_header("Cache-Control", "no-store, max-age=0")
        original_end_headers(self)

    handler.end_headers = end_headers
    handler._log_route = lambda *args: None
    # Capture the published root once per HTTP request, including keep-alive.
    original_handle = handler._handle_request

    def handle(self, send_body):
        self.web_root = handler.web_root
        return original_handle(self, send_body)

    handler._handle_request = handle
    thread = None
    running = STATE / "running"
    with tempfile.TemporaryDirectory(prefix="snapshots-", dir=STATE) as directory:
        generation = 0

        def publish():
            nonlocal generation
            generation += 1
            target = Path(directory) / str(generation)
            # Other build invocations must not modify files during the snapshot.
            with (ROOT / ".dart_tool/six_web_build/build.lock").open("a") as build_lock:
                while True:
                    try:
                        fcntl.flock(build_lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                        break
                    except BlockingIOError:
                        if stopped.wait(.2):
                            return False
                expected = ROOT / ".dart_tool/six_web_build/outputs"
                actual = subprocess.check_output(
                    ["python3", "scripts/lib/web_build_fingerprint.py", "outputs"], text=True).strip()
                if env.get("SIXAPP_REUSE_WEB_BUILD") == "1" and (
                    not expected.exists() or expected.read_text().strip() != actual
                ):
                    print("[SIX LOCAL] Build alterado externamente. Execute Six Web Atualizar.",
                          file=sys.stderr, flush=True)
                    return False
                shutil.copytree(ROOT / "build/web", target)
                validate_build(target)
            # Local-only worker replaces any old caching worker at the same URL.
            (target / "flutter_service_worker.js").write_text(
                "self.addEventListener('install',()=>self.skipWaiting());"
                "self.addEventListener('activate',e=>e.waitUntil((async()=>{"
                "for(const k of await caches.keys())if(k.startsWith('flutter-'))await caches.delete(k);"
                "await self.clients.claim();await self.registration.unregister();})()));")
            handler.web_root = target
            print("[SIX LOCAL] Versão publicada. Pressione F5 nos navegadores.", flush=True)
            return True

        try:
            running.write_text(str(os.getpid()))
            seen = request.read_text() if request.exists() else ""
            if not build():
                print("[SIX LOCAL] Aguardando Six Web Atualizar para tentar novamente.", flush=True)
            elif publish():
                thread = threading.Thread(target=server.serve_forever, daemon=True)
                thread.start()
            opened = False
            while not stopped.is_set():
                if thread is not None and not opened:
                    url = f"http://localhost:{server.server_address[1]}/"
                    chrome = shutil.which("google-chrome") or shutil.which("google-chrome-stable")
                    if chrome:
                        # Detached normal browser invocation: no custom profile, no Flutter Chrome.
                        subprocess.Popen([chrome, url], stdout=subprocess.DEVNULL,
                                         stderr=subprocess.DEVNULL, start_new_session=True)
                    else:
                        print("[SIX LOCAL] Chrome ausente; abra manualmente: " + url, flush=True)
                    print("[SIX LOCAL] " + url, flush=True)
                    opened = True
                current = request.read_text() if request.exists() else ""
                if current != seen:
                    seen = current
                    if build() and publish():
                        if thread is None:
                            thread = threading.Thread(target=server.serve_forever, daemon=True)
                            thread.start()
                stopped.wait(.25)
        finally:
            running.unlink(missing_ok=True)
            if thread:
                server.shutdown()
                thread.join()
            server.server_close()


if __name__ == "__main__":
    main()
