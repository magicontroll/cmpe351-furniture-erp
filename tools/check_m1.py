"""Independent small checks for the M1 mathematical claims and artifact counts."""
from itertools import combinations
from pathlib import Path
from pypdf import PdfReader
from PIL import Image, ImageOps, ImageDraw
ROOT=Path(__file__).resolve().parents[1]

def keys(attributes,fds):
    found=[]
    for n in range(1,len(attributes)+1):
        for values in combinations(sorted(attributes),n):
            s=set(values)
            if any(k<=s for k in found): continue
            closure=set(s)
            while True:
                old=set(closure)
                for lhs,rhs in fds:
                    if set(lhs)<=closure: closure.update(rhs)
                if old==closure: break
            if closure==attributes: found.append(s)
    return found

fds=[({'O'},{'D','C','R','W'}),({'C'},{'CN','CC'}),({'R'},{'RN'}),
     ({'P'},{'PN','LP'}),({'W'},{'WC'}),({'O','P'},{'UP','Q'})]
attributes=set().union(*(a|b for a,b in fds))
assert keys(attributes,fds)==[{'O','P'}]
assert keys(set('MSB'),[({'M','S'},{'B'}),({'B'},{'S'})])==[{'B','M'},{'M','S'}]
print('PASS: exhaustive B2 and B3 candidate-key enumeration')
for name in ['REQUIREMENTS','NORMALIZATION','ER_NOTES','ER']:
    reader=PdfReader(ROOT/f'docs/{name}.pdf')
    text='\n'.join(p.extract_text() for p in reader.pages)
    assert len(text)>200, name
    print(f'{name}.pdf: {len(reader.pages)} page(s), {len(text)} extracted characters')
files=sorted(p for p in (ROOT/'tmp/pdfs').glob('*.png')
             if p.name.startswith(('REQUIREMENTS-','NORMALIZATION-','ER_NOTES-')))
if not files:
    print('PDF preview images absent; contact sheet skipped (validation above passed).')
    raise SystemExit(0)
thumbs=[]
for file in files:
    if file.stem=='ER': continue
    im=Image.open(file).convert('RGB'); im.thumbnail((330,480))
    tile=Image.new('RGB',(350,510),'#ddd'); tile.paste(im,((350-im.width)//2,25))
    ImageDraw.Draw(tile).text((10,5),file.name,fill='black'); thumbs.append(tile)
sheet=Image.new('RGB',(350*4,510*((len(thumbs)+3)//4)),'white')
for i,im in enumerate(thumbs): sheet.paste(im,((i%4)*350,(i//4)*510))
sheet.save(ROOT/'tmp/pdfs/contact.png')
