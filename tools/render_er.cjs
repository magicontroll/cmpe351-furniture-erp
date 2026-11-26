const fs = require('fs');
const path = require('path');
// Resolve the bundled package through NODE_PATH; no installation is needed.
const { instance } = require('@viz-js/viz');
const root = path.resolve(__dirname, '..');
const text = fs.readFileSync(path.join(root, 'docs/ER_MODEL.md'), 'utf8');
const entities = text.split('## Entity dictionary')[1].split('## Relationships')[0]
 .split('\n').filter(x => /^\| [A-Z]/.test(x) && !x.startsWith('| Entity'))
 .map(x => x.split('|').slice(1,-1).map(v => v.trim()));
const relations = text.split('## Relationships')[1].split('## Mapping')[0]
 .split('\n').filter(x => /^\| [A-Z]/.test(x) && !x.startsWith('| Parent'))
 .map(x => x.split('|').slice(1,-1).map(v => v.trim()));
const id = s => s.replace(/\(.*?\)/g, '').trim();
const quote = s => JSON.stringify(s);
const nodes = entities.map(([name, attrs]) => {
 const label = name + '\\n' + attrs.split('; ').join('\\l') + '\\l';
 return `${name} [label="${label}"];`;
});
const edges = relations.map(([a,b,many,one]) => `${id(a)} -> ${id(b)} [label=${quote(one + ' / ' + many)}];`);
const dot = `digraph ERP { graph [rankdir=LR, bgcolor="white", pad=0.5, nodesep=0.7, ranksep=2.0, label="S1 Furniture ERP - v1 | arrows: parent -> child | labels: parents per child / children per parent\\nA minimum of 1 means total participation | Item specialisation: TOTAL and DISJOINT | weak lines: owner + line_no", labelloc=t, fontsize=20]; node [shape=box, style="rounded,filled", fillcolor="#edf3fa", color="#365a7a", fontname="Arial", fontsize=12, margin=0.18]; edge [color="#64748b", fontname="Arial", fontsize=10, arrowsize=0.6]; ${nodes.join('\n')} ${edges.join('\n')} }`;
fs.writeFileSync(path.join(root,'docs/ER.dot'), dot);
instance().then(viz => {
 fs.writeFileSync(path.join(root,'docs/ER.svg'), viz.renderString(dot,{format:'svg'}));
 console.log(`ER: ${entities.length} entities, ${relations.length} relationships`);
});
