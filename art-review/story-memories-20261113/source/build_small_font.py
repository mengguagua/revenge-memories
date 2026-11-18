from pathlib import Path
import json,sys
sys.path.insert(0,'/private/tmp/memories-font-libs')
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

root=Path(__file__).resolve().parents[3];out=Path(__file__).resolve().parents[1]
chars=set(''.join((out/n).read_text() for n in ['index.html','app.js','content.js']))
chars.update(chr(i) for i in range(32,127));chars.update('０１２３４５６７８９主线支线背景故事旅程未收录继续未完待续这一页下下一则上上一页目录已全部之则文字插图第章序一二三四五六七八九十共收录返回第一章结束尚未写下的故事')
spec=json.loads((root/'actual/data/legacy/font_small_zh.json').read_text());atlas=json.loads((out/'source/small-glyph-pixels.json').read_text())
font=FontBuilder(800,isTTF=True);order=['.notdef']+[f'u{ord(c):04X}' for c in sorted(chars) if c in spec['glyphs']];font.setupGlyphOrder(order)
glyphs={};metrics={};cmap={}
for c in ['']+[c for c in sorted(chars) if c in spec['glyphs']]:
 name=f'u{ord(c):04X}' if c else '.notdef';pen=TTGlyphPen(None);advance=600
 if c:
  g=spec['glyphs'][c];x,y,w,h=g['rect'];im=atlas[c];advance=int(g['advance'])*100
  for yy in range(h):
   xx=0
   while xx<w:
    if im[yy][xx]=='0':xx+=1;continue
    start=xx
    while xx<w and im[yy][xx]=='1':xx+=1
    x0=start*100;x1=xx*100;y0=(7-yy)*100;y1=(8-yy)*100
    pen.moveTo((x0,y0));pen.lineTo((x0,y1));pen.lineTo((x1,y1));pen.lineTo((x1,y0));pen.closePath()
  cmap[ord(c)]=name
 glyphs[name]=pen.glyph();metrics[name]=(advance,0)
font.setupCharacterMap(cmap);font.setupGlyf(glyphs);font.setupHorizontalMetrics(metrics);font.setupHorizontalHeader(ascent=800,descent=0,lineGap=0)
font.setupNameTable({'familyName':'Memory Pixel Small','styleName':'Regular','uniqueFontIdentifier':'MemoryPixel-20261113','fullName':'Memory Pixel Small Regular','psName':'MemoryPixelSmall-Regular','version':'Version 1.0','licenseDescription':'SIL Open Font License 1.1; pixel contours directly derived from the project Fusion Pixel Font glyph atlas.'})
font.setupOS2(sTypoAscender=800,sTypoDescender=0,sTypoLineGap=0,usWinAscent=800,usWinDescent=0);font.setupPost();font.setupMaxp()
font.font.flavor='woff';font.save(out/'media/memory-pixel-small.woff')
print('Font glyphs',len(cmap),'bytes',(out/'media/memory-pixel-small.woff').stat().st_size)
