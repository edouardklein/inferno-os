from graph import *
import xml.etree.ElementTree as ET


def generate(neutral):
    source=render(neutral=neutral)
    stem='inferno-forks-neutral' if neutral else 'inferno-forks'
    raw=s.run(['dot','-Tsvg'],input=source.encode(),check=True,stdout=s.PIPE).stdout.decode()
    (D/f"{stem}.dot").write_text(source)
    (D/f"{stem}.svg").write_text(raw)
    svg=raw[raw.index('<svg'):]
    coords={}
    labs=set()
    for node in ET.fromstring(svg).iter('{http://www.w3.org/2000/svg}g'):
        if node.get('class')!='node':continue
        n=node[0].text
        if n.startswith('l'):
            labs.add(n[1:])
            continue
        text=next(node.iter('{http://www.w3.org/2000/svg}text'))
        coords[n[1:]]=float(text.get('x'))
    assert coords[sac_source]<coords[ae_import]
    assert 'class="edge transfer"' in svg
    assert labs==set(labels) and set(coords)==set(members)
    assert all(coords[p]<coords[h] for p,h in edges)
    return svg


def explorer(neutral):
    legend='' if neutral else '<span style="color:#d56500">● Limited AI</span><span style="color:#c21c30">● Heavy AI</span>'
    return '''<!doctype html><meta charset="utf-8"><title>Inferno · development history</title>
<style>body{overflow:hidden;height:100vh;display:flex;flex-direction:column;margin:0;color:#153d57;font:15px system-ui}header{display:flex;align-items:center;gap:14px;padding:12px;background:white;flex-wrap:wrap;border-bottom:1px solid #ddd}select,input,button{padding:7px;max-width:40vw}svg{display:block;width:100vw;flex:1;min-height:0;cursor:grab}svg.overview .edge path{vector-effect:non-scaling-stroke;stroke-width:0.75;opacity:0.65}svg.overview .edge path[stroke="#007960"]{stroke-width:2.5;opacity:1}svg.overview .edge.transfer path{stroke-width:2;opacity:1}#transfer{color:#1454c3;background:white;border:1px dashed currentColor;cursor:pointer}svg.overview .node polygon,svg.overview .node ellipse{vector-effect:non-scaling-stroke;stroke-width:1.9}svg.overview .node.tip polygon{stroke-width:4}g.node{cursor:pointer}footer{padding:6px 12px}.off{visibility:hidden}g.node:hover text{font-weight:bold}</style>
<header><strong>INFERNO / HISTORY</strong><input placeholder="Filter forks or commits" id="filter"><select id="branch"></select><button id="go">Go to tip</button><button id="fit">Fit</button><label><input id="focusOnly" type="checkbox"> Ancestry only</label><button id="transfer" title="Zoom to Acme SAC → Archive Edition">┄➤ Selective import</button><span style="color:#007960">━ Master</span>'''+legend+'''</header>
'''+generate(neutral)+'''<footer>Drag to pan · Wheel to zoom · Click a node to trace its ancestry · Ellipses count grouped commits · Layout dates in UTC · Hover for recorded dates</footer>
<script>
const data='''+json.dumps({k:[h,' '.join(names(k)),desc(k)] for k,h in B.items() if h in tips or h==master}).replace('<','\\u003c')+''';
const get=id=>document.getElementById(id),sel=get('branch');
const svg=document.querySelector('svg'),v=svg.viewBox.baseVal,orig=[v.x,v.y,v.width,v.height];
const nodes={},parents={},edges=[],layer=svg.querySelector('g.graph');
for(let g of svg.querySelectorAll('g.node,g.edge')){
 const t=g.querySelector('title').textContent;
 if(g.classList.contains('transfer'))continue;
 if(t.includes('->')){let [a,b]=t.split('->').map(n=>n.slice(1));if(a!==b)(parents[b]??=[]).push(a);edges.push([g,a,b])}
 else{let h=t.slice(1);(nodes[h]??=[]).push(g);g.onclick=()=>{if(!moved){get("focusOnly").checked=true;trace(h);center(h)}}}
}
for(const [h] of Object.values(data))nodes[h][0].classList.add('tip');
function contrast(){svg.classList.toggle('overview',v.width>svg.clientWidth*6)}
new MutationObserver(contrast).observe(svg,{attributes:true,attributeFilter:['viewBox']});
contrast();
const contained='''+json.dumps({k:units[h] for k,h in B.items() if h not in tips and h!=master})+''';
let chosen=null,moved=false,down;
function trace(h){chosen=h;let visible=new Set([h]);for(let a of visible)for(let p of parents[a]||[])visible.add(p);
 const only=get('focusOnly').checked;
 svg.querySelector('g.transfer').classList.toggle('off',only);
 for(let [n,gs] of Object.entries(nodes))for(let g of gs)g.classList.toggle('off',only&&!visible.has(n));
 for(let [g,a,b] of edges)g.classList.toggle('off',only&&!visible.has(b))}
function overview(){chosen=null;get('focusOnly').checked=false;
 for(const g of svg.querySelectorAll('.off'))g.classList.remove('off');
 svg.setAttribute('viewBox',orig.join(' '))}
function go(){if(!data[sel.value])return overview();let h=data[sel.value][0];trace(h);center(h)}
function center(h){
 let el=nodes[h][0],b=el.querySelector('polygon,ellipse').getBBox(),p=new DOMPoint(b.x+b.width/2,b.y+b.height/2).matrixTransform(el.getCTM()).matrixTransform(svg.getCTM().inverse());
 v.width=1040;v.height=1040*svg.clientHeight/svg.clientWidth;v.x=p.x-620;v.y=p.y-v.height/2}
function options(){let q=get('filter').value.toLowerCase();sel.replaceChildren(new Option('All '+(Object.keys(data).length-1)+' tips + master',''));for(let k of Object.keys(data).sort())if((k+' '+data[k].join(' ')).toLowerCase().includes(q))sel.add(new Option(k+' · '+data[k][2],k))}
get('filter').oninput=()=>{options();if(get('filter').value&&sel.length>1)sel.selectedIndex=1};get('filter').onkeydown=e=>{if(e.key=='Enter')go()};sel.onchange=go;get('go').onclick=go;get('focusOnly').onchange=()=>{if(!chosen&&sel.length>1)sel.selectedIndex=1;if(chosen){trace(chosen);center(chosen)}else go()};
get('fit').onclick=()=>{
 if(!get('focusOnly').checked)return svg.setAttribute('viewBox',orig.join(' '));
 let boxes=[...svg.querySelectorAll('g.node:not(.off)')].map(g=>g.getBBox());
 frame(boxes)};
function frame(boxes){
 if(!boxes.length)return;
 let x=Math.min(...boxes.map(b=>b.x)),y=Math.min(...boxes.map(b=>b.y)),
 w=Math.max(...boxes.map(b=>b.x+b.width))-x,h=Math.max(...boxes.map(b=>b.y+b.height))-y;
 let m=layer.transform.baseVal.consolidate().matrix;
 svg.setAttribute('viewBox',[x+m.e-30,y+m.f-30,w+60,h+60].join(' '))};
function showTransfer(){
 overview();sel.selectedIndex=0;
 const edge=svg.querySelector('g.transfer');
 const ends=edge.querySelector('title').textContent.split('->').map(n=>nodes[n.slice(1)][0]);
 frame([edge,...ends].map(g=>g.getBBox()))}
get('transfer').onclick=showTransfer;
svg.onwheel=e=>{e.preventDefault();let p=new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse()),f=e.deltaY>0?1.2:1/1.2;v.x=p.x+(v.x-p.x)*f;v.y=p.y+(v.y-p.y)*f;v.width*=f;v.height*=f};
svg.onpointerdown=e=>{down=[e.clientX,e.clientY,v.x,v.y];moved=false};
window.onpointerup=()=>down=null;window.onpointermove=e=>{if(!down)return;let r=svg.getScreenCTM().a,dx=e.clientX-down[0],dy=e.clientY-down[1];moved=Math.abs(dx)+Math.abs(dy)>4;v.x=down[2]-dx/r;v.y=down[3]-dy/r};
options();
const initial=decodeURIComponent(location.hash.slice(1));
if(initial==='acme-sac-to-ae')showTransfer();
else if(Object.hasOwn(contained,initial)){trace(contained[initial]);center(contained[initial])}
else {sel.value=Object.hasOwn(data,initial)?initial:'';go()}
</script>'''
page=explorer(neutral=False)
for filename in ('explore.html','explorer.html'):
    (D/filename).write_text(page)
(D/'explorer-neutral.html').write_text(explorer(neutral=True))
