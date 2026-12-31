"""Runs the app's models for tool/*_bench.dart, so the Dart pipeline can be measured on a PC."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import glob, os, numpy as np, onnxruntime as ort
S = {os.path.basename(f)[:-5]: ort.InferenceSession(f) for f in glob.glob('/m/**/*.onnx', recursive=True)}
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        x = np.frombuffer(self.rfile.read(int(self.headers['content-length'])), np.float32)
        s = S[self.path[1:]]
        y = s.run(None, {s.get_inputs()[0].name: x.reshape([int(v) for v in self.headers['x-shape'].split(',')])})[0]
        b = y.astype(np.float32).tobytes()
        self.send_response(200); self.send_header('x-shape', ','.join(map(str, y.shape)))
        self.send_header('content-length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
ThreadingHTTPServer(('0.0.0.0', 8000), H).serve_forever()
