#!/usr/bin/env python3
"""qa_net.py : break the network of a running app on purpose, without editing the app.

  qa_net.py setup <project> --api https://api.site.com [--main lib/main.dart] [--port 8899]
      writes .dart_tool/qa_main.dart (ignored by git) and prints the run command
  qa_net.py serve --api https://api.site.com [--port 8899] [--mode readonly]
      runs until Ctrl+C. The app's API calls pass through it
  qa_net.py mode <pass|readonly|offline|slow|500|401|empty|html> [--port 8899]
      changes what the running app gets, no restart

pass     everything goes to the server, as usual
readonly only GET and HEAD reach the server, the rest gets 403
offline  the connection drops        slow  5 seconds more on every call
500 401  that error, nothing is sent empty GET answers with every list emptied
html     a web page instead of JSON (a server under maintenance)

Listens on this computer only and forwards to the --api host only. Prints method, path
and status: no headers, no query, no bodies.
"""
import argparse, http.client, json, re, ssl, sys, time, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

MODES = ("pass", "readonly", "offline", "slow", "500", "401", "empty", "html")
DART = """// Made by qa-flow. Delete it after the test.
import 'dart:io';
import '%(main)s' as app;

const _api = '%(host)s';
const _apiPort = %(api_port)d;

/// Sends the API host's calls to qa_net.py. Everything else is untouched.
class _QaClient implements HttpClient {
  _QaClient(this._c);
  final HttpClient _c;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    if (url.host != _api || url.port != _apiPort || url.path.contains('socket.io')) return _c.openUrl(method, url);
    return _c.openUrl(method, url.replace(scheme: 'http', host: '127.0.0.1', port: %(port)d));
  }

  @override
  Future<HttpClientRequest> open(String method, String host, int port, String path) =>
      openUrl(method, Uri(scheme: port == 443 ? 'https' : 'http', host: host, port: port).resolve(path));
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);

  @override
  Duration get idleTimeout => _c.idleTimeout;
  @override
  set idleTimeout(Duration v) => _c.idleTimeout = v;
  @override
  Duration? get connectionTimeout => _c.connectionTimeout;
  @override
  set connectionTimeout(Duration? v) => _c.connectionTimeout = v;
  @override
  int? get maxConnectionsPerHost => _c.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? v) => _c.maxConnectionsPerHost = v;
  @override
  bool get autoUncompress => _c.autoUncompress;
  @override
  set autoUncompress(bool v) => _c.autoUncompress = v;
  @override
  String? get userAgent => _c.userAgent;
  @override
  set userAgent(String? v) => _c.userAgent = v;
  @override
  set badCertificateCallback(bool Function(X509Certificate, String, int)? f) => _c.badCertificateCallback = f;
  @override
  set findProxy(String Function(Uri)? f) => _c.findProxy = f;
  @override
  void close({bool force = false}) => _c.close(force: force);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnsupportedError('qa-flow: HttpClient.${i.memberName}');
}

class _Base extends HttpOverrides {}

void main() {
  // The zone wins over an HttpOverrides.global that the app sets for itself.
  HttpOverrides.runZoned<dynamic>(
    () => %(call)s,
    createHttpClient: (context) => _QaClient(_Base().createHttpClient(context)),
  );
}
"""


def api_parts(url):
    u = urlsplit(url)
    if u.scheme not in ("http", "https") or not u.hostname:
        sys.exit("--api needs the full address, such as https://api.site.com")
    return u.scheme, u.hostname, u.port or (443 if u.scheme == "https" else 80)


def setup(a):
    root = Path(a.project).resolve()
    main = root / a.main
    if not (root / "pubspec.yaml").is_file() or not main.is_file():
        sys.exit(f"no pubspec.yaml or no {a.main} in {root}")
    if not (root / ".dart_tool").is_dir():
        sys.exit("run flutter pub get first")
    src = main.read_text(encoding="utf-8")
    m = re.search(r"^\s*(?:[\w<>?]+\s+)?main\s*\(([^)]*)\)", src, re.M)
    if not m:
        sys.exit(f"no main() in {a.main}: pass the file that has it with --main")
    name = re.search(r"^name:\s*(\S+)", (root / "pubspec.yaml").read_text(), re.M).group(1)
    if a.main.startswith("lib/"):
        target = f"package:{name}/{a.main[4:]}"
    else:
        target = main.as_uri()
    _, host, port = api_parts(a.api)
    takes = m.group(1).strip() and not m.group(1).strip().startswith(("[", "{"))
    out = root / ".dart_tool/qa_main.dart"
    out.write_text(DART % dict(main=target, host=host, api_port=port, port=a.port,
                               call="app.main(const <String>[])" if takes else "app.main()"))
    print(f"wrote {out}\n1. qa_net.py serve --api {a.api} --port {a.port}")
    print("2. flutter run -d <device> -t .dart_tool/qa_main.dart   (plus the project's own --flavor and --dart-define)")
    print(f"   Android first: adb reverse tcp:{a.port} tcp:{a.port}")
    print("3. nothing in the server's output after opening a screen = the app uses another host, or a native client")


def emptied(x):
    if isinstance(x, dict):
        return {k: emptied(v) for k, v in x.items()}
    return [] if isinstance(x, list) else x


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    mode, api = "pass", None

    def log_message(self, *a):
        pass

    def reply(self, code, body, kind="application/json", note=""):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)
        self.say(code, note)

    def say(self, code, note=""):
        print(f"{time.strftime('%H:%M:%S')} [{Handler.mode}] {self.command} {urlsplit(self.path).path} -> {code} {note}", flush=True)

    def body(self):
        if "chunked" in self.headers.get("Transfer-Encoding", "").lower():
            out = b""
            while True:
                n = int(self.rfile.readline().split(b";")[0], 16)
                chunk = self.rfile.read(n)
                self.rfile.readline()
                if not n:
                    return out
                out += chunk
        n = int(self.headers.get("Content-Length") or 0)
        return self.rfile.read(n) if n else b""

    def handle_any(self):
        if self.path.startswith("/__qa/"):
            new = self.path[6:]
            if new not in MODES:
                return self.reply(400, b"unknown mode")
            Handler.mode = new
            return self.reply(200, b"ok")
        data, mode = self.body(), Handler.mode
        fail = lambda c, m: self.reply(c, json.dumps({"message": m, "status": "fail"}).encode())
        if mode == "offline":
            self.say("dropped")
            self.close_connection = True
            return self.connection.close()
        if mode in ("500", "401"):
            return fail(int(mode), "Server Error" if mode == "500" else "Unauthenticated.")
        if mode == "html":
            return self.reply(200, b"<html><body>Under maintenance</body></html>", "text/html")
        if mode == "readonly" and self.command not in ("GET", "HEAD"):
            return fail(403, "blocked by qa-flow")
        if mode == "slow":
            time.sleep(5)
        scheme, host, port = Handler.api
        head = {k: v for k, v in self.headers.items()
                if k.lower() not in ("host", "connection", "transfer-encoding", "content-length", "accept-encoding")}
        head["Host"] = host if port in (80, 443) else f"{host}:{port}"
        try:
            c = (http.client.HTTPSConnection(host, port, timeout=60, context=ssl.create_default_context())
                 if scheme == "https" else http.client.HTTPConnection(host, port, timeout=60))
            c.request(self.command, self.path, data or None, head)
            r = c.getresponse()
            out = r.read()
        except (OSError, http.client.HTTPException) as e:
            return self.reply(502, b"{}", note=f"real server: {type(e).__name__}")
        note = ""
        if mode == "empty" and self.command == "GET" and "json" in (r.getheader("Content-Type") or ""):
            try:
                out, note = json.dumps(emptied(json.loads(out))).encode(), "lists emptied"
            except ValueError:
                pass
        self.send_response(r.status)
        for k, v in r.getheaders():
            if k.lower() not in ("connection", "transfer-encoding", "content-length", "date", "server"):
                self.send_header(k, v)
        self.send_header("Content-Length", str(len(out)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(out)
        self.say(r.status, note)

    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = do_HEAD = do_OPTIONS = handle_any


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
s = p.add_subparsers(dest="cmd", required=True)
x = s.add_parser("setup"); x.add_argument("project"); x.add_argument("--api", required=True)
x.add_argument("--main", default="lib/main.dart"); x.add_argument("--port", type=int, default=8899)
x = s.add_parser("serve"); x.add_argument("--api", required=True); x.add_argument("--port", type=int, default=8899)
x.add_argument("--mode", choices=MODES, default="pass")
x = s.add_parser("mode"); x.add_argument("mode", choices=MODES); x.add_argument("--port", type=int, default=8899)
a = p.parse_args()
if a.cmd == "setup":
    setup(a)
elif a.cmd == "mode":
    try:
        urllib.request.urlopen(f"http://127.0.0.1:{a.port}/__qa/{a.mode}", timeout=5).read()
    except OSError as e:
        sys.exit(f"no qa_net.py server on port {a.port}: {e}")
    print("mode", a.mode)
else:
    Handler.api, Handler.mode = api_parts(a.api), a.mode
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    srv.daemon_threads = True
    print(f"127.0.0.1:{a.port} -> {a.api} [{a.mode}]", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
