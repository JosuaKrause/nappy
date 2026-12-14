"""Serves the exported street, opens it in a headless Chrome and waits for the numbers it posts back.

python3 web_run.py WEB_DIR QUERY OUT.json CHROME PROFILE SECONDS [chrome flags]

PROFILE is a throwaway profile folder as Chrome is to be told it. The server is this machine's own; the
browser is stopped by that folder's name, which no other browser has.
"""

import functools
import http.server
import subprocess
import sys
import threading


POWERSHELL = "/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"


def main() -> int:
    web, query, out, chrome, profile, seconds = sys.argv[1:7]
    came = threading.Event()

    class Handler(http.server.SimpleHTTPRequestHandler):
        def do_POST(self) -> None:
            body = self.rfile.read(int(self.headers["Content-Length"]))
            if self.path == "/result":
                with open(out, "wb") as file:
                    file.write(body)
                came.set()
            else:
                print("PAGE", body.decode(errors="replace")[:400], flush=True)
            self.send_response(200)
            self.end_headers()

        def log_message(self, *_args: object) -> None:
            pass

    server = http.server.ThreadingHTTPServer(("0.0.0.0", 0), functools.partial(Handler, directory=web))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    page = f"http://localhost:{server.server_port}/index.html?{query}"
    flags = ["--headless=new", "--no-first-run", "--no-default-browser-check", "--disable-extensions"]
    flags += ["--window-size=1300,860", "--force-device-scale-factor=1", f"--user-data-dir={profile}"]
    log = open(out + ".log", "wb")
    browser = subprocess.Popen([chrome, *flags, *sys.argv[7:], page], stdout=log, stderr=log)
    ok = came.wait(float(seconds))
    if chrome.endswith(".exe"):
        find = (
            "Get-CimInstance Win32_Process -Filter \"Name='chrome.exe'\" | Where-Object "
            f"{{ $_.CommandLine -like '*{profile}*' }} | ForEach-Object {{ Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }}"
        )
        subprocess.run([POWERSHELL, "-NoProfile", "-Command", find], check=False, timeout=60)
    else:
        browser.terminate()
    server.shutdown()
    print("numbers came" if ok else "no numbers in time", page)
    return 0 if ok else 1


sys.exit(main())
