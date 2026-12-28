"""The character flipbook's page: the class/weapon flipbooks' book (same tokens and type), with every spread in the
page at once so review comments stay pinned to the character they are about. One spread shows at a time ("Turn
pages"), or all of them down the page ("All pages"). Each block carries a Comment button that opens the claude.ai
comment composer on that block (the artifact's `comments` capability, composer only); outside claude.ai the
buttons hide and the book works as before.
"""

CHAR_CSS = r"""
body{padding-left:max(16px, env(safe-area-inset-left, 0px));padding-right:max(16px, env(safe-area-inset-right, 0px))}
.views{display:inline-flex;border:1px solid var(--rule);border-radius:6px;overflow:hidden}
.views button{border:0;border-radius:0;background:var(--leaf)}
.views button[aria-pressed=true]{background:var(--accent);color:var(--leaf)}
.book{display:flex;flex-direction:column;gap:26px}
.book.flip .sheet:not(.on){display:none}
.sheet{scroll-margin-top:12px}
.portrait{width:100%;max-width:300px;aspect-ratio:396/492;border:1px solid var(--rule);border-radius:3px;background:var(--leaf2);
  position:relative;display:flex;align-items:center;justify-content:center;overflow:hidden}
.portrait img{width:100%;height:100%;object-fit:cover;display:block}
.portrait .fig{max-width:88%}
.portrait .slot{position:absolute;inset:auto 0 0 0;padding:5px 8px;font-family:var(--f-mono);font-size:.68rem;letter-spacing:.06em;
  text-transform:uppercase;color:var(--muted);background:color-mix(in oklab, var(--leaf) 86%, transparent);border-top:1px dashed var(--rule)}
.who-line{color:var(--muted);font-size:.93rem;margin:0}
.blk{position:relative;padding:6px 8px 8px;margin:-6px -8px -8px;border-radius:4px}
.blk:hover{background:color-mix(in oklab, var(--accent-soft) 40%, transparent)}
.cmt{position:absolute;top:2px;right:4px;font-size:.74rem;padding:1px 8px;color:var(--muted);border-style:dashed;opacity:0;transition:opacity .12s}
.blk:hover .cmt,.blk:focus-within .cmt,.cmt:focus-visible{opacity:1}
@media (hover:none){.cmt{opacity:.85}}
.nocmt .cmt{display:none}
.left .blk{width:100%;text-align:left}
.pair{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.proc{border:1px solid var(--rule);border-radius:4px;padding:8px 10px;display:flex;flex-direction:column;gap:3px;background:var(--leaf2)}
.proc.boon{border-color:var(--good)} .proc.bane{border-color:var(--warn)}
.proc .k{font-family:var(--f-mono);font-size:.7rem;letter-spacing:.08em;text-transform:uppercase}
.proc.boon .k{color:var(--good)} .proc.bane .k{color:var(--warn)}
.proc b{font-family:var(--f-display);font-weight:500;font-size:1.15rem;line-height:1.1}
.proc .pct{font-family:var(--f-mono);font-size:.82rem;font-variant-numeric:tabular-nums}
.proc p{margin:0;font-size:.88rem}
.sup{display:flex;flex-wrap:wrap;gap:5px}
.sup span{font-size:.84rem;padding:1px 8px;border:1px solid var(--rule);border-radius:999px;background:var(--leaf2)}
.sup span.rom{border-color:var(--gold);background:var(--gold-soft)}
.wline{font-family:var(--f-mono);font-size:.82rem;color:var(--muted);font-variant-numeric:tabular-nums}
.totals{font-family:var(--f-mono);font-size:.78rem;color:var(--muted)}
.draft{font-size:.72rem;font-family:var(--f-mono);letter-spacing:.06em;text-transform:uppercase;color:var(--warn)}
@media (max-width:760px){.pair{grid-template-columns:1fr}}
"""

CHAR_PAGE = """<title>{title}</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Alegreya+SC:wght@400;500;700&family=Alegreya+Sans:wght@400;500;700&family=IBM+Plex+Mono:wght@400;500&display=swap">
<style>{css}</style>
<div class="wrap nocmt" id="wrap">
  <header class="top">
    <div><h1>{title}</h1><p class="sub">{sub}</p></div>
    <div class="tools">
      <input type="search" id="q" placeholder="Find by name" aria-label="Find by name">
      <span class="views" role="group" aria-label="View"><button id="v-flip" aria-pressed="true">Turn pages</button><button id="v-all" aria-pressed="false">All pages</button></span>
      <button id="toc" aria-expanded="false" aria-controls="drawer">Contents</button>
    </div>
  </header>
  <div class="chips" id="chips" role="group" aria-label="Filter"></div>
  <div class="drawer" id="drawer" hidden></div>
  <div class="pager" id="pager"><button id="prev" aria-label="Previous page">&larr; Back</button><input type="range" id="range" min="0" max="0" value="0" aria-label="Page"><span class="count" id="count"></span><button id="next" aria-label="Next page">Next &rarr;</button></div>
  <main class="book flip" id="book"></main>
  <p class="hint">{hint}</p>
</div>
<script>
const DATA={data};
{engine}
{extra}
{script}
</script>
"""

CHAR_JS = r"""
const GROUPS=[["diadem","Diadem"],["assembly","Assembly"],["both","Both routes"],["veteran","Veterans"],["guest","Guests"],["prologue","Prologue cast"]];
const GROUPN=Object.fromEntries(GROUPS);
const ROUTEN={diadem:"Diadem route",assembly:"Assembly route",both:"Both routes"};
const TIERN={commoner:"Commoner",trained:"Trained",order:"Order",hybrid:"Hybrid",paragon:"Paragon",personal:"Personal class",shadow:"Shadow class",prologue:"Prologue"};
const PROFILE_CUE={"Bruiser":"thick through the shoulders, built to take a hit","Armor":"heavy, slow, planted","Cavalry":"a rider's build: long legs, light frame",
  "Flier":"light and quick, grows toward the air","Archer":"steady hands, a lean build","Mage":"slight; the strength is in the head",
  "Healer":"slight, quick, steady","Frail and lucky":"small and quick, lives on luck","Veteran":"seasoned, already at their peak","Avatar":"an even build, nothing exceptional yet"};
const items=DATA.characters;
const hashOf=c=>c.id.replace(/_/g,"-");
const cmtBtn=label=>'<button class="cmt" type="button" data-label="'+esc(label)+'">Comment</button>';
function blk(id,title,inner,label){return '<section class="blk" data-comment-target data-blk="'+id+'"><h3>'+esc(title)+'</h3>'+cmtBtn(label)+inner+'</section>';}
function portraitHtml(c){
  const inner=c.portrait?'<img src="'+c.portrait+'" alt="Portrait of '+esc(c.name)+'">'
    :figureSvg({id:c.cls.id,name:c.name,movement:c.cls.movement,tier:c.cls.tier,arts:c.cls.arts,art2raw:c.cls.art2raw})+'<span class="slot">Portrait slot · art/portraits/'+esc(c.id)+'.png</span>';
  return '<div class="portrait">'+inner+'</div>';
}
function brief(c){
  const rows=[];
  rows.push(['Kit', c.weapon?esc(c.weapon.name)+(c.cls.arts.length>1?' (also '+esc(c.cls.arts.slice(1).join(", "))+')':''):'no weapon art: fights with what the class does on the map']);
  rows.push(['Moves', c.cls.movement==="riding"?'mounted: the horse is part of the figure':c.cls.movement==="flying"?'flying: the mount is part of the figure':c.cls.movement==="armor"?'armored infantry':'on foot'+(c.move?' (move '+c.move+')':'')]);
  if(c.growth) rows.push(['Build', esc(PROFILE_CUE[c.growth.profile]||c.growth.profile)+' <span class="totals">(the '+esc(c.growth.profile.toLowerCase())+' growth profile)</span>']);
  if(c.birth) rows.push(['Sign', esc(c.birth.sign)+', '+esc(c.birth.element)+', '+esc(c.birth.season)]);
  if(c.route&&c.route!=="both") rows.push(['Palette', c.route==="diadem"?'the Diadem\'s (Balkan) side':'the Assembly\'s side']);
  if(c.role) rows.push(['Role', esc(c.role)]);
  return '<dl class="kv">'+rows.map(r=>'<dt>'+r[0]+'</dt><dd>'+r[1]+'</dd>').join("")+'</dl><span class="draft">Drafted from canon: a starting point for the art, not lore</span>';
}
function leftLeaf(c,n,total){
  const arts=c.cls.arts.map(a=>'<span class="tag art" style="color:'+HUE[a]+'">'+esc(a)+'</span>').join("");
  let joins="";
  if(c.join) joins='<p class="who-line">Joins at <b>'+esc(c.join.title)+'</b> (Act '+esc(c.join.act)+(c.join.route?', '+esc(c.join.route):'')+')'+(c.joinHow&&c.joinHow!=="start"&&c.joinHow!=="auto"?': '+esc(c.joinHow):c.joinHow==="start"?', from the start':'')+'.</p>';
  else if(c.kind==="prologue"&&c.flashback) joins='<p class="who-line">'+esc(c.flashback)+'</p>';
  return '<div class="plate">Plate '+n+' of '+total+' · '+esc(GROUPN[c.group])+'</div>'+
    '<section class="blk" data-comment-target data-blk="portrait" style="display:flex;flex-direction:column;align-items:center;gap:8px">'+cmtBtn(c.name+": portrait")+portraitHtml(c)+'</section>'+
    '<h2>'+esc(c.name)+'</h2><span class="tier">'+esc(c.cls.name)+' · '+esc(TIERN[c.cls.tier]||c.cls.tier)+'</span>'+
    '<div class="meta">'+(c.route?'<span class="tag">'+esc(ROUTEN[c.route])+'</span>':'')+'<span class="tag">'+esc(c.cls.movement)+'</span>'+(arts||'<span class="tag">no art</span>')+
      (c.status==="jagen"?'<span class="tag">veteran</span>':'')+'</div>'+joins+
    blk("brief","Art brief",brief(c),c.name+": art brief");
}
function statsBlock(c){
  if(!c.stats) return blk("stats","Starting stats",'<p class="small">Canon gives no stats yet.'+(c.statsLike?'':' None are borrowed from another unit.')+'</p>',c.name+": starting stats");
  const rows=DATA.stats.map(s=>({l:STATN[s],v:c.stats[s],show:c.stats[s],max:s==="hp"?40:20}));
  const head='<p class="totals">'+(c.level?'Level '+c.level+' · ':'')+(c.move?'Move '+c.move+' · ':'')+'total '+c.statTotal+(c.statsLike?' · stats as '+esc(c.statsLike):'')+'</p>';
  return blk("stats","Starting stats",head+bars(rows,20),c.name+": starting stats");
}
function growthBlockC(c){
  if(!c.growth) return "";
  const g=c.growth;
  const rows=DATA.stats.map(s=>({l:STATN[s],v:g.rates[s]-g.bonus,bonus:g.bonus,show:g.rates[s]+"%"}));
  return blk("growth","Growth rates",'<p class="totals">'+esc(g.profile)+' profile · total '+g.total+'%'+(g.bonus?' · +'+g.bonus+' from a certified class, in gold':'')+'</p>'+bars(rows,100),c.name+": growth rates");
}
function weaponBlock(c){
  if(!c.weapon) return "";
  const w=c.weapon;
  return blk("weapon","Starting weapon",'<p style="margin:0;display:flex;flex-wrap:wrap;gap:4px 10px;align-items:baseline"><b>'+esc(w.name)+'</b><span class="wline">might '+w.might+' · hit '+w.hit+' · crit '+w.crit+' · wt '+w.weight+' · '+w.uses+' uses · range '+(w.range[0]===w.range[1]?w.range[0]:w.range[0]+"–"+w.range[1])+'</span></p>'+
    (c.cls.signature?'<p class="small" style="margin:0">Signature skill: '+esc(c.cls.signature)+'</p>':'')+
    (c.cls.actions.length?'<div class="meta" style="justify-content:flex-start">'+c.cls.actions.map(a=>'<span class="tag">'+esc(a)+'</span>').join("")+'</div>':''),c.name+": starting weapon");
}
function procHtml(p,kind){
  if(!p) return '<div class="proc '+kind+'"><span class="k">'+(kind==="boon"?"Boon":"Bane")+'</span><p>None.</p></div>';
  return '<div class="proc '+kind+'"><span class="k">'+(kind==="boon"?"Boon · blessing":"Bane · curse")+'</span><b>'+esc(p.name)+'</b><span class="pct">'+p.chance+'% a time, to start</span><p>'+esc(p.desc)+'</p></div>';
}
function birthBlock(c){
  const b=c.birth; if(!b) return "";
  const lean=b.lean>0?"Born toward the angel (blessings likelier)":b.lean<0?"Born toward the demon (curses likelier)":"Born balanced";
  const pat=b.patron?'<p class="small" style="margin:0">Patron pair '+b.patron.number+': the angel '+esc(b.patron.angel)+' and '+esc(b.patron.demon)+', a '+esc(String(b.patron.rank).toLowerCase())+' (days '+b.patron.days[0]+'–'+b.patron.days[1]+'). '+esc(lean)+'; conduct moves it.</p>':'';
  return blk("birth","Boons and banes",'<p class="totals">Born under '+esc(b.sign)+', day '+b.day+'</p><div class="pair">'+procHtml(b.blessing,"boon")+procHtml(b.curse,"bane")+'</div>'+pat+
    '<dl class="kv"><dt>Virtue</dt><dd>'+esc(b.virtue)+'</dd><dt>Failing</dt><dd>'+esc(b.failure)+'</dd><dt>The sign</dt><dd>'+esc(b.archetype)+'</dd></dl>',c.name+": boons and banes");
}
function supportBlock(c){
  if(!c.supports.length) return "";
  const rom=c.supports.filter(s=>s.romance).length;
  return blk("supports","Supports ("+c.supports.length+")",'<div class="sup">'+c.supports.map(s=>'<span class="'+(s.romance?'rom':'')+'">'+esc(s.name)+'</span>').join("")+'</div>'+(rom?'<p class="totals">Gold: can reach a romantic ending ('+rom+')</p>':''),c.name+": supports");
}
function storyBlock(c){
  const li=[];
  if(c.does) li.push('<li>On the map: '+esc(c.does)+'.</li>');
  if(c.teaches) li.push('<li>Teaches: '+esc(c.teaches)+'.</li>');
  if(c.ancestor) li.push('<li>Ancestor of '+esc(c.ancestor)+'.</li>');
  if(c.deputy) li.push('<li>A candidate for deputy.</li>');
  if(c.venerated) li.push('<li>A candidate for the Venerated.</li>');
  if(c.defection) li.push('<li>Can leave the company ('+esc(c.defection.kind)+', '+esc(c.defection.act)+'): '+esc(c.defection.trigger)+'.'+(c.defection.back==="yes"?' Can be won back.':c.defection.back==="no"?' Does not come back.':'')+'</li>');
  if(c.kind==="guest"&&c.joinHow) li.push('<li>Joins: '+esc(c.joinHow)+'</li>');
  if(c.leaves) li.push('<li>Leaves: '+esc(c.leaves)+'</li>');
  if(!li.length&&!c.note) return "";
  return blk("story","In the story",(li.length?'<ul class="plain">'+li.join("")+'</ul>':'')+(c.note?'<p class="note">'+esc(c.note)+'</p>':''),c.name+": story notes");
}
function rightLeaf(c){return statsBlock(c)+growthBlockC(c)+weaponBlock(c)+birthBlock(c)+supportBlock(c)+storyBlock(c);}

// ---- the book: every spread in the page; one shown at a time, or all
const book=$("#book");
book.innerHTML=items.map((c,i)=>'<article class="sheet" id="'+hashOf(c)+'" data-i="'+i+'" aria-label="'+esc(c.name)+'"><section class="leaf left">'+leftLeaf(c,i+1,items.length)+'</section><section class="leaf right">'+rightLeaf(c)+'</section></article>').join("");
const sheets=[...book.children];
let filter="all", query="", list=[], cur=0, mode="flip";
const visible=()=>items.map((c,i)=>i).filter(i=>(filter==="all"||items[i].group===filter)&&(!query||items[i].name.toLowerCase().includes(query)));
function paint(scroll){
  sheets.forEach((s,i)=>{const inList=list.includes(i); s.hidden=!inList; s.classList.toggle("on",inList&&list[cur]===i);});
  $("#pager").hidden=mode!=="flip";
  const it=items[list[cur]];
  $("#count").textContent=list.length?(cur+1)+" / "+list.length:"0 / 0"; $("#range").max=Math.max(0,list.length-1); $("#range").value=cur;
  document.querySelectorAll("#drawer button").forEach(b=>b.setAttribute("aria-current",it&&b.dataset.id===it.id));
  if(it&&mode==="flip"){try{history.replaceState(null,"","#"+hashOf(it))}catch(e){}}
  if(scroll&&it) sheets[list[cur]].scrollIntoView({block:"start",behavior:matchMedia("(prefers-reduced-motion: reduce)").matches?"auto":"smooth"});
}
function go(n){ if(!list.length) return; cur=Math.max(0,Math.min(list.length-1,n)); paint(mode==="all"); }
function refresh(){ const id=list[cur]; list=visible(); const k=list.indexOf(id); cur=k>=0?k:0; paint(false); }
$("#prev").onclick=()=>go(cur-1); $("#next").onclick=()=>go(cur+1); $("#range").oninput=e=>go(+e.target.value);
addEventListener("keydown",e=>{
  if(e.target.matches("input,textarea")) return;
  if(e.key==="ArrowRight"||e.key==="PageDown"){ if(mode==="flip"){go(cur+1);e.preventDefault();} }
  else if(e.key==="ArrowLeft"||e.key==="PageUp"){ if(mode==="flip"){go(cur-1);e.preventDefault();} }
});
$("#q").oninput=e=>{query=e.target.value.trim().toLowerCase();refresh();};
function setMode(m){mode=m; book.classList.toggle("flip",m==="flip"); $("#v-flip").setAttribute("aria-pressed",m==="flip"); $("#v-all").setAttribute("aria-pressed",m==="all"); paint(m==="flip");}
$("#v-flip").onclick=()=>setMode("flip"); $("#v-all").onclick=()=>setMode("all");
const chips=$("#chips");
chips.innerHTML=[["all","All"]].concat(GROUPS).map(f=>'<button class="chip" data-f="'+f[0]+'" aria-pressed="'+(f[0]==="all")+'">'+esc(f[1])+' <span class="n">'+(f[0]==="all"?items.length:items.filter(i=>i.group===f[0]).length)+'</span></button>').join("");
chips.onclick=e=>{const b=e.target.closest("button"); if(!b) return; filter=b.dataset.f; chips.querySelectorAll("button").forEach(x=>x.setAttribute("aria-pressed",x===b)); refresh();};
const dr=$("#drawer");
dr.innerHTML=GROUPS.map(g=>'<div><h4>'+esc(g[1])+'</h4><div class="row">'+items.filter(i=>i.group===g[0]).map(i=>'<button data-id="'+i.id+'">'+esc(i.name)+'</button>').join("")+'</div></div>').join("");
dr.onclick=e=>{const b=e.target.closest("button"); if(!b) return; filter="all"; query=""; $("#q").value=""; chips.querySelectorAll("button").forEach(x=>x.setAttribute("aria-pressed",x.dataset.f==="all")); list=visible(); cur=Math.max(0,list.indexOf(items.findIndex(x=>x.id===b.dataset.id))); paint(true);};
$("#toc").onclick=()=>{dr.hidden=!dr.hidden; $("#toc").setAttribute("aria-expanded",!dr.hidden);};
function fromHash(){const h=(location.hash||"").slice(1); const i=items.findIndex(x=>hashOf(x)===h); if(i>=0){const k=list.indexOf(i); if(k>=0){cur=k; paint(mode==="all");}}}
list=visible(); cur=0; fromHash(); paint(false);
addEventListener("hashchange",fromHash);

// ---- review comments: each block's Comment button opens the claude.ai composer on that block
(async()=>{
  const use=window.claude&&window.claude.use; if(!use) return;
  let comments=null; try{comments=await window.claude.use("comments");}catch(e){}
  if(!comments) return;
  $("#wrap").classList.remove("nocmt");
  book.addEventListener("click",async e=>{
    const b=e.target.closest(".cmt"); if(!b) return;
    try{ await comments.openComposer({element:b.closest(".blk")}); }
    catch(err){ if(err&&["unavailable","not_granted","capability_disabled","capability_removed"].includes(err.code)) $("#wrap").classList.add("nocmt"); }
  });
})();
"""
