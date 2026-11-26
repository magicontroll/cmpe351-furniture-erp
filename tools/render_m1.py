"""Rebuild the editable M1 sources as PDFs; requires ReportLab.

ER.svg is generated separately by render_er.cjs using bundled @viz-js/viz.
"""
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape
from reportlab.pdfgen import canvas
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Preformatted

ROOT = Path(__file__).resolve().parents[1]
FONT = Path('C:/Windows/Fonts')
pdfmetrics.registerFont(TTFont('Arial',str(FONT/'arial.ttf')))
pdfmetrics.registerFont(TTFont('Arial-Bold',str(FONT/'arialbd.ttf')))
styles = getSampleStyleSheet()
for style in styles.byName.values():
    style.fontName='Arial'; style.leading=14
styles.add(ParagraphStyle(name='BodySmall',fontName='Arial',fontSize=9,leading=13,spaceAfter=6))

def document(source, output):
    story=[]; code=[]; in_code=False
    for line in source.read_text(encoding='utf8').splitlines():
        if line.startswith('```'):
            if in_code:
                for item in code:
                    # Wrap code explicitly so no long relation is clipped.
                    import textwrap
                    for part in textwrap.wrap(item, width=86, subsequent_indent='  ') or [' ']:
                        story.append(Preformatted(part,ParagraphStyle(name='CodeRow',fontName='Courier',fontSize=8,leading=11)))
                story.append(Spacer(1,8)); code=[]
            in_code=not in_code; continue
        if in_code: code.append(line); continue
        if not line.strip(): continue
        if re.match(r'^\|\s*-',line): continue
        if line.startswith('|'): line=' / '.join(x.strip() for x in line.strip('|').split('|'))
        level=len(line)-len(line.lstrip('#'))
        style=styles['Heading'+str(min(level,3))] if level else styles['BodySmall']
        content=escape(line.lstrip('#').strip()).replace('`','')
        content=re.sub(r'\*\*(.*?)\*\*',r'<b>\1</b>',content)
        story.append(Paragraph(content,style))
    def footer(c,doc):
        c.setFont('Arial',8); c.setFillColor(colors.HexColor('#64748b'))
        c.drawString(42,25,'S1 Furniture ERP | M1 working draft | 26 November 2026')
        c.drawRightString(A4[0]-42,25,str(doc.page))
    SimpleDocTemplate(str(output),pagesize=A4,rightMargin=42,leftMargin=42,topMargin=38,bottomMargin=42).build(story,onFirstPage=footer,onLaterPages=footer)

def diagram():
    """Draw Graphviz's basic SVG primitives into a vector PDF."""
    svg=ET.parse(ROOT/'docs/ER.svg').getroot()
    _,_,w,h=map(float,svg.attrib['viewBox'].split())
    c=canvas.Canvas(str(ROOT/'docs/ER.pdf'),pagesize=(w,h))
    c.translate(0,h); c.scale(1,-1)
    def draw(el):
        tag=el.tag.split('}')[-1]; c.saveState()
        trans=el.get('transform','')
        for name,arg in re.findall(r'(scale|translate|rotate)\(([^)]*)\)',trans):
            v=list(map(float,re.split(r'[, ]+',arg.strip())))
            if name=='translate': c.translate(v[0],v[1] if len(v)>1 else 0)
            elif name=='scale': c.scale(v[0],v[1] if len(v)>1 else v[0])
            elif name=='rotate': c.rotate(v[0])
        fill=el.get('fill','none'); stroke=el.get('stroke','none')
        if fill!='none': c.setFillColor(colors.toColor(fill))
        if stroke!='none': c.setStrokeColor(colors.toColor(stroke))
        c.setLineWidth(float(el.get('stroke-width',1)))
        if tag=='polygon':
            nums=list(map(float,re.findall(r'-?\d*\.?\d+',el.get('points','')))); p=c.beginPath()
            p.moveTo(*nums[:2])
            for i in range(2,len(nums),2): p.lineTo(*nums[i:i+2])
            p.close(); c.drawPath(p,stroke=int(stroke!='none'),fill=int(fill!='none'))
        elif tag=='path':
            tokens=re.findall(r'[A-Za-z]|-?\d*\.?\d+(?:e[-+]?\d+)?',el.get('d','')); p=c.beginPath(); i=0; cmd=None
            while i<len(tokens):
                if tokens[i].isalpha(): cmd=tokens[i]; i+=1
                if cmd in ('Z','z'): p.close(); cmd=None; continue
                count={'M':2,'L':2,'C':6}.get(cmd)
                if count is None: raise ValueError(f'Unsupported SVG path command {cmd}')
                vals=list(map(float,tokens[i:i+count])); i+=count
                {'M':p.moveTo,'L':p.lineTo,'C':p.curveTo}[cmd](*vals)
                if cmd=='M': cmd='L'
            c.drawPath(p,stroke=int(stroke!='none'),fill=int(fill!='none'))
        elif tag=='text':
            x=float(el.get('x',0)); y=float(el.get('y',0)); size=float(el.get('font-size',12))
            c.translate(x,y); c.scale(1,-1); c.setFont('Arial',size)
            c.setFillColor(colors.toColor(el.get('fill','black')))
            text=''.join(el.itertext()); anchor=el.get('text-anchor')
            if anchor=='middle': c.drawCentredString(0,0,text)
            elif anchor=='end': c.drawRightString(0,0,text)
            else: c.drawString(0,0,text)
        for child in el: draw(child)
        c.restoreState()
    draw(svg); c.showPage(); c.save()

if __name__=='__main__':
    document(ROOT/'docs/REQUIREMENTS.md',ROOT/'docs/REQUIREMENTS.pdf')
    document(ROOT/'docs/NORMALIZATION.md',ROOT/'docs/NORMALIZATION.pdf')
    document(ROOT/'docs/ER_MODEL.md',ROOT/'docs/ER_NOTES.pdf')
    diagram()
    print('Generated REQUIREMENTS.pdf, NORMALIZATION.pdf, ER_NOTES.pdf, ER.pdf')
