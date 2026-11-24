from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
import os
ROOT=Path(__file__).resolve().parents[3]
os.chdir(ROOT/".test-runs/street-web")
class Handler(SimpleHTTPRequestHandler):
 def end_headers(self):
  self.send_header("Cross-Origin-Opener-Policy","same-origin")
  self.send_header("Cross-Origin-Embedder-Policy","require-corp")
  super().end_headers()
 def do_POST(self):
  length=min(int(self.headers.get("Content-Length",0)),16384)
  print(self.rfile.read(length).decode("utf-8","replace"),flush=True)
  self.send_response(204);self.end_headers()
ThreadingHTTPServer(("127.0.0.1",8766),Handler).serve_forever()
