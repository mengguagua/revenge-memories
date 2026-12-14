"""Serve just the local review bundle, including single-range MP4 seeks."""
import os,re
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit,unquote
base=Path(__file__).resolve().parents[1]
class Review(SimpleHTTPRequestHandler):
    def send_head(self):
        path=unquote(urlsplit(self.path).path)
        if path=='/':path='/index.html'
        item=(base/path[1:]).resolve()
        if not (item in (base/'index.html',base/'source'/'records.js',base/'source'/'player.js') or (item.parent==base/'media' and item.suffix in ('.webp','.mp4'))) or not item.is_file():
            return self.send_error(404)
        total=item.stat().st_size
        part=re.fullmatch(r'bytes=(\d*)-(\d*)',self.headers.get('Range',''))
        a,b=0,total-1
        if part:
            x,y=part.groups()
            if x:a=int(x);b=min(int(y),b) if y else b
            elif y:a=max(0,total-int(y))
            if a>b:return self.send_error(416)
        f=item.open('rb');f.seek(a)
        self.send_response(206 if part else 200)
        if part:self.send_header('Content-Range',f'bytes {a}-{b}/{total}')
        self.send_header('Accept-Ranges','bytes')
        self.send_header('Cache-Control','no-cache')
        self.send_header('Content-Type',self.guess_type(str(item)))
        self.remaining=b-a+1
        self.send_header('Content-Length',str(self.remaining))
        self.end_headers()
        return f
    def copyfile(self,source,outputfile):
        try:
            while self.remaining:
                buf=source.read(min(131072,self.remaining))
                if not buf:break
                outputfile.write(buf)
                self.remaining-=len(buf)
        except (BrokenPipeError,ConnectionResetError):pass
    def log_message(self,*a):pass
ThreadingHTTPServer(('127.0.0.1',8795),Review).serve_forever()
