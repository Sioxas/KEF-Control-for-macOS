"""Local KEF HTTP fixture. No access to the LAN."""
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

nodes = {
    'settings:/kef/host/modelName': ('string_', 'SP4041'),
    'settings:/deviceName': ('string_', 'Test LSX II'),
    'player:volume': ('i32_', 50),
    'settings:/mediaPlayer/mute': ('bool_', False),
    'settings:/kef/play/physicalSource': ('kefPhysicalSource', 'usb'),
}

class Speaker(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def reply(self, obj, code=200):
        data = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlparse(self.path)
        query = parse_qs(url.query)
        assert url.path == '/api/getData' and query['roles'] == ['value']
        key, value = nodes[query['path'][0]]
        self.reply([{'type':key, key:value}])

    def do_POST(self):
        assert self.path == '/api/setData'
        assert self.headers.get_content_type() == 'application/json'
        body = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        path = body['path']
        key = nodes[path][0]
        assert body['role'] == 'value' and body['value']['type'] == key
        value = body['value'][key]
        if key == 'i32_':
            assert type(value) is int and 0 <= value <= 100
            if value == 37:
                return self.reply({'error': 'test failure'}, 500)
        elif key == 'bool_':
            assert type(value) is bool
        else:
            assert key == 'kefPhysicalSource' and value in ('usb','wifi','tv','optical','analog','bluetooth')
        nodes[path] = key, value
        self.reply({})

with ThreadingHTTPServer(('127.0.0.1', 0), Speaker) as server:
    with open(sys.argv[1], 'w') as out:
        print(server.server_port, file=out)
    server.serve_forever()
