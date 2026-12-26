from graph import *
import xml.etree.ElementTree as ET
s.run(['neato','-n2','-Tsvg',str(D/'inferno-forks.dot'),'-o',str(D/'inferno-forks.svg')],check=True)
svg=(D/'inferno-forks.svg').read_text();svg=svg[svg.index('<svg'):]
coords={};labels2=set()
for node in ET.fromstring(svg).iter('{http://www.w3.org/2000/svg}g'):
 if node.get('class')!='node':continue
 n=node[0].text
 if n.startswith('l'):labels2.add(n[1:]);continue
 text=next(node.iter('{http://www.w3.org/2000/svg}text'))
 coords[n[1:]]=float(text.get('x'))
assert labels2==set(tips)
assert len(coords)==len(members)
assert len(set((coords[h],y[h]) for h in coords))==len(coords)
assert len({coords[h]-x[h] for h in fixed if abs(coords[h]-x[h])>1e6})==0
ordered=sorted(fixed,key=T.get)
for a,b in zip(ordered,ordered[1:]):assert (coords[a]==coords[b] if T[a]==T[b] else coords[a]<coords[b])
page='''<!doctype html><meta charset="utf-8"><title>Inferno · development history</title>
<style>body{overflow:hidden;height:100vh;display:flex;flex-direction:column;margin:0;color:#153d57;font:15px system-ui}header{display:flex;align-items:center;gap:14px;padding:12px;background:white;flex-wrap:wrap;border-bottom:1px solid #ddd}select,input,button{padding:7px;max-width:40vw}svg{display:block;width:100vw;flex:1;min-height:0;cursor:grab}g.node{cursor:pointer}footer{padding:6px 12px}.off{visibility:hidden}g.node:hover text{font-weight:bold}</style>
<header><strong>INFERNO / HISTORY</strong><input placeholder="Filter forks or commits" id="filter"><select id="branch"></select><button id="go">Go to tip</button><button id="fit">Fit</button><label><input id="focusOnly" type="checkbox" checked> Ancestry only</label><span style="color:#d56500">● Limited AI</span><span style="color:#c21c30">● Heavy AI</span></header>
'''+svg+'''<footer>Drag to pan · Wheel to zoom · Click a node to trace its ancestry · Ellipses count grouped commits · Dates in UTC</footer>
<script>
const data='''+json.dumps({k:[h,' '.join(names(k)),desc(k)] for k,h in B.items()}).replace('<','\\u003c')+''';
const svg=document.querySelector('svg'),v=svg.viewBox.baseVal,orig=[v.x,v.y,v.width,v.height],get=id=>document.getElementById(id),sel=get('branch'),nodes={},parents={},edges=[];
for(let g of svg.querySelectorAll('g.node,g.edge')){
 const t=g.querySelector('title').textContent;
 if(t.includes('->')){let [a,b]=t.split('->').map(n=>n.slice(1));(parents[b]??=[]).push(a);edges.push([g,a,b])}
 else{let h=t.slice(1);(nodes[h]??=[]).push(g);g.onclick=()=>{if(!moved){trace(h);center(h)}}}
}
const xy={},layer=svg.querySelector('g.graph'),ns='http://www.w3.org/2000/svg',paths=document.createElementNS(ns,'g');
layer.insertBefore(paths,layer.querySelector('.edge'));
for(const [k,gs] of Object.entries(nodes)){const box=gs[0].querySelector('polygon,ellipse').getBBox();xy[k]=[box.x+box.width/2,box.y+box.height/2]}
function compact(visible,only){
 paths.replaceChildren();
 for(const gs of Object.values(nodes))for(let g of gs)g.removeAttribute('transform');
 if(!only)return;
 const keys=[...visible].sort((a,b)=>xy[a][0]-xy[b][0]),pos={},ends=[],tracks={},ranks=new Map();
 let x=0;
 let first={},pending=[chosen],lane=0;
 while(pending.length){
  let h=pending.shift();if(h in first)continue;
  while(h&&!(h in first)){first[h]=lane;let pp=parents[h]||[];pending.push(...pp.slice(1));h=pp[0]}
  lane++
 }
 for(const k of keys){
  const [ox,oy]=xy[k],gs=nodes[k],w=gs[1]?.querySelector('polygon').getBBox().width||0,ht=gs[1]?.querySelector('polygon').getBBox().height||0;
  let row=first[k];
  if(!ranks.has(ox)){x+=116+Math.min(w/2,240);ranks.set(ox,x)}
  let nx=ranks.get(ox);
  while(ends[row]!==undefined&&ends[row]+Math.min(w/2,240)>nx)row++;
  tracks[oy]=row;ends[row]=nx+60+w;
  let ny=110*row;
  pos[k]=[nx,ny];for(const g of gs)g.setAttribute('transform','translate('+(nx-ox)+' '+(ny-oy)+')');
 }
 for(const [g,a,b] of edges)if(pos[a]&&pos[b]){
  let [x,y]=pos[a],[u,v]=pos[b],line=document.createElementNS(ns,'path'),c=g.querySelector('path').getAttribute('stroke');
  let dx=u-x,dy=v-y,L=Math.hypot(dx,dy)||1;
  let t=Math.min((nodes[b][0].querySelector('polygon')?38:27)/Math.abs(dx||.001),17/Math.abs(dy||.001)),tx=u-dx*t,ty=v-dy*t;
  line.setAttribute('d','M'+x+' '+y+' L'+tx+' '+ty+' l'+((-7*dx+3*dy)/L)+' '+((-7*dy-3*dx)/L)+' M'+tx+' '+ty+' l'+((-7*dx-3*dy)/L)+' '+((-7*dy+3*dx)/L));
  line.setAttribute('stroke',c);line.setAttribute('fill','none');line.setAttribute('stroke-width','1.6');paths.appendChild(line);
 }
}
let chosen=data.master[0],moved=false,down;
function trace(h){chosen=h;let visible=new Set([h]);for(let a of visible)for(let p of parents[a]||[])visible.add(p);
 const only=get('focusOnly').checked;
 for(let [n,gs] of Object.entries(nodes))for(let g of gs)g.classList.toggle('off',only&&!visible.has(n));
 for(let [g,a,b] of edges)g.classList.toggle('off',only);compact(visible,only)}
function go(){if(!data[sel.value])return;let h=data[sel.value][0];trace(h);center(h)}
function center(h){
 let el=nodes[h][0],b=el.querySelector('polygon,ellipse').getBBox(),p=new DOMPoint(b.x+b.width/2,b.y+b.height/2).matrixTransform(el.getCTM()).matrixTransform(svg.getCTM().inverse());
 v.width=1040;v.height=1040*svg.clientHeight/svg.clientWidth;v.x=p.x-620;v.y=p.y-v.height/2}
function options(){let q=get('filter').value.toLowerCase();sel.replaceChildren();for(let k of Object.keys(data).sort())if((k+' '+data[k].join(' ')).toLowerCase().includes(q))sel.add(new Option(k+' · '+data[k][2],k))}
get('filter').oninput=options;get('filter').onkeydown=e=>{if(e.key=='Enter')go()};sel.onchange=go;get('go').onclick=go;get('focusOnly').onchange=go;
get('fit').onclick=()=>{if(!get('focusOnly').checked)svg.setAttribute('viewBox',orig.join(' '));else {let b=paths.getBBox(),m=layer.transform.baseVal.consolidate().matrix;svg.setAttribute('viewBox',[b.x+m.e-100,b.y+m.f-250,b.width+650,b.height+500].join(' '))}};
svg.onwheel=e=>{e.preventDefault();let p=new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse()),f=e.deltaY>0?1.2:1/1.2;v.x=p.x+(v.x-p.x)*f;v.y=p.y+(v.y-p.y)*f;v.width*=f;v.height*=f};
svg.onpointerdown=e=>{down=[e.clientX,e.clientY,v.x,v.y];moved=false};
window.onpointerup=()=>down=null;window.onpointermove=e=>{if(!down)return;let r=svg.getScreenCTM().a,dx=e.clientX-down[0],dy=e.clientY-down[1];moved=Math.abs(dx)+Math.abs(dy)>4;v.x=down[2]-dx/r;v.y=down[3]-dy/r};
options();sel.value=decodeURIComponent(location.hash.slice(1))||'master';go()
</script>'''
(D/'explore.html').write_text(page)
