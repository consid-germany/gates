#!/usr/bin/env python3
"""Records a server's stdio traffic for test fakes (spiker, docs/testing.md "Fakes of third-party servers").

The spike client starts this script as the server command. It starts the real server, passes stdin/stdout/stderr
through unchanged and writes each direction as a JSON line into the recording:
  {"t": <ms since start>, "dir": "in"|"out"|"err", "msg": <JSON message or text>}
Messages with Content-Length framing (LSP, DAP, JSON-RPC) are split per message, otherwise per line.
Placeholders replace paths containing user names: --placeholder /home/me/spike=SCRATCH. The home directory is always
replaced by HOME.

Usage: record-stdio.py [--placeholder path=NAME]... <recording.jsonl> -- <server> [arguments...]
Exit: the server's exit code; 2 usage error; 3 the recording is incomplete (write error).
"""
import json, os, subprocess, sys, threading, time

def main():
    args = sys.argv[1:]
    places = []
    while args and args[0] == "--placeholder":
        if len(args) < 2 or "=" not in args[1]:
            sys.exit(2)
        path, name = args[1].split("=", 1)
        places.append((path, name))
        args = args[2:]
    if len(args) < 3 or args[1] != "--":
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    out_path, command = args[0], args[2:]
    places.sort(key=lambda p: -len(p[0]))
    places.append((os.path.expanduser("~"), "HOME"))

    start = time.monotonic()
    lock = threading.Lock()
    broken = []
    rec = open(out_path, "w", encoding="utf-8")

    def scrub(text):
        for path, name in places:
            text = text.replace(path, name)
        return text

    def write(direction, payload):
        text = scrub(payload.decode("utf-8", "replace"))
        try:
            msg = json.loads(text)
        except ValueError:
            msg = text
        line = json.dumps({"t": int((time.monotonic() - start) * 1000), "dir": direction, "msg": msg})
        with lock:
            try:
                rec.write(line + "\n")
                rec.flush()
            except OSError:
                broken.append(True)

    def pump(src, dst, direction):
        buf = b""
        while True:
            chunk = os.read(src.fileno(), 65536)
            if not chunk:
                break
            dst.write(chunk)
            dst.flush()
            buf += chunk
            while True:
                if buf.startswith(b"Content-Length:"):
                    head, sep, rest = buf.partition(b"\r\n\r\n")
                    if not sep:
                        break
                    length = int(head.split(b"\r\n")[0].split(b":")[1])
                    if len(rest) < length:
                        break
                    write(direction, rest[:length])
                    buf = rest[length:]
                elif b"\n" in buf:
                    line, _, buf = buf.partition(b"\n")
                    if line.strip():
                        write(direction, line)
                else:
                    break
        if buf.strip():
            write(direction, buf)
        try:
            dst.close()
        except OSError:
            pass

    proc = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    threads = [
        threading.Thread(target=pump, args=(sys.stdin.buffer, proc.stdin, "in"), daemon=True),
        threading.Thread(target=pump, args=(proc.stdout, sys.stdout.buffer, "out")),
        threading.Thread(target=pump, args=(proc.stderr, sys.stderr.buffer, "err")),
    ]
    for t in threads:
        t.start()
    code = proc.wait()
    for t in threads[1:]:
        t.join()
    write("end", json.dumps({"exit": code}).encode())
    rec.close()
    sys.exit(3 if broken else code)

if __name__ == "__main__":
    main()
