"""The flipbooks' figures: folded-paper stick people, what they carry, and what they ride.

JS_HELD   one drawing per pair weapon (canon's req_arts weapons), used in a class's hand and in the weapon flipbook.
JS_FIGURES the people and their mounts. figureSvg(c) needs name, tier, movement, arts, art2raw and, for a class's own
          weapon and mount, id (cls_*).

The wyverns are settled (Dragoon: ledger Q467). The rest of the MOUNT and WINGS tables are drafted guesses.
"""

JS_HELD = r"""
// Each is drawn upright with the hand at 0,0. mid/zoom centre it when the weapon flipbook lays it on its side (hangs: left upright).
const STEEL='fill="var(--m-steel)" class="ink"', GOLD='fill="var(--gold)" class="ink"', DARK='fill="color-mix(in oklab, var(--ink) 75%, var(--leaf))" class="ink"';
const pole=(a,b)=>'<rect x="-1.8" y="'+b+'" width="3.6" height="'+(a-b)+'" fill="var(--m-worn)" class="ink"/>';
const star4=(x,y,r,k,p)=>'<path d="M'+x+' '+(y-r)+' L'+(x+k)+' '+(y-k)+' L'+(x+r)+' '+y+' L'+(x+k)+' '+(y+k)+' L'+x+' '+(y+r)+' L'+(x-k)+' '+(y+k)+' L'+(x-r)+' '+y+' L'+(x-k)+' '+(y-k)+'Z" '+p+'/>';
const HELD={
  wpn_halberd:{mid:-36,zoom:1.6,d:H=>pole(44,-94)+'<path d="M0 -120 L6 -93 L-6 -93Z" '+STEEL+'/><path d="M1 -90 L22 -98 L28 -78 L20 -62 L1 -68Z" '+STEEL+'/><path d="M-1 -86 L-16 -78 L-1 -74Z" '+STEEL+'/>'},
  wpn_maul:{mid:-24,zoom:1.7,d:H=>pole(34,-60)+'<path d="M-22 -84 L22 -84 L26 -72 L22 -58 L-22 -58 L-26 -72Z" '+STEEL+'/><path d="M-22 -84 L-14 -72 L-22 -58 M22 -84 L14 -72 L22 -58" fill="none" class="ink"/>'},
  wpn_hammer:{mid:-22,zoom:1.7,d:H=>pole(34,-58)+'<path d="M-20 -80 L8 -80 L26 -70 L8 -58 L-20 -58Z" '+STEEL+'/><path d="M-5 -80 h10 v22 h-10z" '+GOLD+'/><path d="M-3 24 h6 M-3 28 h6" class="ink" fill="none"/>'},
  wpn_labrys:{mid:-26,zoom:1.7,d:H=>pole(36,-84)+'<path d="M1 -70 L16 -86 L24 -62 L16 -38 L1 -54Z" '+STEEL+'/><path d="M-1 -70 L-16 -86 L-24 -62 L-16 -38 L-1 -54Z" '+STEEL+'/><path d="M1 -70 L24 -62 L1 -54 M-1 -70 L-24 -62 L-1 -54" fill="none" class="ink"/><circle cx="0" cy="-62" r="4" fill="var(--h-reason)" class="ink"/>'},
  wpn_bardiche:{mid:-30,zoom:1.7,d:H=>pole(42,-76)+'<path d="M1 -28 L10 -34 L24 -60 L16 -108 L8 -84 L1 -72Z" '+STEEL+'/><path d="M10 -34 L12 -62 L16 -108" fill="none" class="ink"/>'},
  wpn_glaive:{mid:-36,zoom:1.6,d:H=>pole(44,-78)+'<path d="M-5 -78 L-5 -94 L4 -112 L17 -122 L15 -98 L6 -78Z" '+STEEL+'/><path d="M-5 -94 L6 -78 M17 -122 L1 -90" fill="none" class="ink"/><rect x="-6" y="-79" width="13" height="5" '+GOLD+'/>'},
  wpn_vesper:{mid:-36,zoom:1.6,d:H=>pole(44,-82)+star4(0,-98,22,5,'fill="var(--gold)" class="ink"')+'<path d="M0 -120 L0 -76 M-22 -98 L22 -98" fill="none" class="ink"/><path d="M-2 -72 L-14 -64 L-10 -52 L-2 -62Z" fill="var(--h-faith)" class="ink"/>'},
  wpn_atlatl:{mid:-32,zoom:1.6,d:H=>'<g transform="rotate(10)"><path d="M0 44 L0 -100" fill="none" class="ink"/><path d="M0 -116 L6 -98 L0 -92 L-6 -98Z" '+STEEL+'/><path d="M0 44 L-7 34 L0 24 L7 34Z" fill="var(--h-lance)" class="ink"/><path d="M3 -22 L9 -20 L9 40 L1 48 L3 38Z" fill="var(--m-worn)" class="ink"/></g>'},
  wpn_reliquary_sword:{mid:-28,zoom:2,d:H=>'<path d="M-4 -8 L-4 -66 L0 -78 L4 -66 L4 -8Z" '+STEEL+'/><path d="M0 -76 L0 -10" fill="none" class="ink"/><path d="M-16 -9 L16 -9 L12 -3 L-12 -3Z" '+GOLD+'/><rect x="-2.2" y="-3" width="4.4" height="15" fill="var(--h-sword)" class="ink"/><path d="M0 10 L7 17 L0 25 L-7 17Z" '+GOLD+'/><circle cx="0" cy="17.5" r="2.6" fill="var(--leaf)" class="ink"/>'},
  wpn_athame:{mid:-16,zoom:2.8,d:H=>'<path d="M0 -50 L6 -34 L4 -4 L-4 -4 L-6 -34Z" '+STEEL+'/><path d="M0 -50 L0 -5" fill="none" class="ink"/><path d="M-9 -5 L9 -5 L6 0 L-6 0Z" '+DARK+'/><path d="M-3 0 L3 0 L4 16 L-4 16Z" '+DARK+'/>'+star4(13,-42,6,1.6,'fill="var(--h-reason)" class="ink"')},
  wpn_pata:{mid:-28,zoom:2,d:H=>'<path d="M-3.5 -10 L-3.5 -66 L0 -78 L3.5 -66 L3.5 -10Z" '+STEEL+'/><path d="M-10 -14 L10 -14 L12 2 L7 18 L-7 18 L-12 2Z" fill="var(--h-brawl)" class="ink"/><path d="M-10 -14 L0 2 L10 -14 M0 2 L0 18" fill="none" class="ink"/>'},
  wpn_tiger_shuriken:{mid:0,zoom:4,d:H=>'<g transform="rotate(18)">'+star4(0,0,15,4.5,STEEL)+'<circle cx="0" cy="0" r="2.6" fill="var(--leaf)" class="ink"/><path d="M-3 -9 L2 -7 M7 -2 L5 3 M3 9 L-2 7 M-7 2 L-5 -3" fill="none" class="ink"/></g>'},
  wpn_katar:{mid:-18,zoom:2.5,d:H=>'<path d="M0 -56 L9 -14 L-9 -14Z" '+STEEL+'/><path d="M0 -56 L0 -14" fill="none" class="ink"/><path d="M-10 -14 h4 v28 h-4z M6 -14 h4 v28 h-4z" '+STEEL+'/><path d="M-6 -4 h12 M-6 2 h12" fill="none" class="ink"/><path d="M-10 -16 h20 v4 h-20z" fill="var(--h-brawl)" class="ink"/>'},
  wpn_vajra:{mid:0,zoom:3,d:H=>[0,180].map(a=>'<g transform="rotate('+a+')"><path d="M0 -32 L3 -20 L0 -7 L-3 -20Z" '+GOLD+'/><path d="M2 -7 L12 -16 L10 -26 L0 -32 L7 -24 L7 -17Z M-2 -7 L-12 -16 L-10 -26 L0 -32 L-7 -24 L-7 -17Z" '+GOLD+'/></g>').join("")+'<path d="M-5 -6 L5 -6 L7 0 L5 6 L-5 6 L-7 0Z" fill="var(--h-faith)" class="ink"/>'},
  wpn_slingshot:{mid:-10,zoom:2.8,d:H=>'<path d="M-3 24 L-3 -8 L-16 -32 L-11 -35 L0 -16 L11 -35 L16 -32 L3 -8 L3 24Z" fill="var(--m-worn)" class="ink"/><path d="M-13 -33 L-22 -6 M13 -33 L-18 -4" fill="none" class="ink"/><path d="M-26 -8 L-17 -8 L-16 0 L-24 1Z" fill="var(--h-brawl)" class="ink"/>'},
  wpn_bayonet:{mid:-24,zoom:1.9,d:H=>'<path d="M-4 32 L4 32 L3 -46 L-3 -46Z" fill="var(--m-worn)" class="ink"/><path d="M-30 -20 Q-20 -42 0 -40 Q20 -42 30 -20 Q18 -33 0 -32 Q-18 -33 -30 -20Z" fill="var(--h-bow)" class="ink"/><path d="M-30 -20 L0 -4 L30 -20" fill="none" class="ink"/><path d="M-3 -46 L-5 -70 L6 -88 L8 -60 L3 -46Z" '+STEEL+'/>'},
  wpn_bow_blade:{mid:0,zoom:1.5,d:H=>'<path d="M2 -70 L22 -40 L30 0 L22 40 L2 70 L12 36 L17 0 L12 -36Z" '+STEEL+'/><path d="M22 -40 L12 -36 M30 0 L17 0 M22 40 L12 36" fill="none" class="ink"/><path d="M2 -70 L2 70" fill="none" class="ink"/><rect x="15" y="-8" width="15" height="16" fill="var(--h-sword)" class="ink"/>'},
  wpn_indulgence:{mid:0,zoom:1.5,d:H=>'<path d="M2 -66 L22 -38 L28 0 L22 38 L2 66 L16 36 L21 0 L16 -36Z" fill="var(--h-bow)" class="ink"/><path d="M2 -66 L2 66" fill="none" class="ink"/><path d="M15 -4 L35 -4 L35 30 L29 26 L25 32 L20 26 L15 30Z" fill="var(--leaf)" class="ink"/><path d="M19 3 h12 M19 8 h12 M19 13 h8" fill="none" class="ink"/><circle cx="30" cy="19" r="4.6" fill="var(--warn)" class="ink"/>'},
  wpn_astrolabe:{hangs:true,mid:20,zoom:2.6,d:H=>'<path d="M0 -4 L0 4" fill="none" class="ink"/><circle cx="0" cy="24" r="20" '+GOLD+'/><circle cx="0" cy="24" r="14.5" fill="var(--leaf)" class="ink"/><circle cx="2" cy="27" r="8" fill="none" class="ink"/><path d="M-13 14 L13 34 L14 32 L-12 12Z" fill="var(--h-reason)" class="ink"/>'+star4(-3,31,5,1.3,GOLD)+star4(7,16,4,1,GOLD)},
  wpn_lamin:{hangs:true,mid:20,zoom:2.6,d:H=>'<path d="M0 0 L-9 9 M0 0 L9 9" fill="none" class="ink"/><path d="M-10 7 L10 7 L19 24 L10 41 L-10 41 L-19 24Z" '+STEEL+'/><path d="M0 13 L0 35 M-7 18 L7 18 M-5 30 L0 24 L5 30" fill="none" stroke="var(--h-reason)" stroke-width="1.8" stroke-linejoin="round"/><circle cx="0" cy="24" r="12.5" fill="none" stroke="var(--h-reason)" stroke-width="1.8"/>'},
  wpn_censer:{hangs:true,mid:18,zoom:2.3,d:H=>'<path d="M0 0 L-9 20 M0 0 L9 20 M0 0 L0 16" fill="none" class="ink"/><path d="M-7 20 L0 13 L7 20Z" '+GOLD+'/><path d="M-13 20 L13 20 L15 32 L6 42 L-6 42 L-15 32Z" '+GOLD+'/><path d="M-15 32 L15 32 M-13 20 L0 32 L13 20" fill="none" class="ink"/><path d="M18 22 q8 -7 1 -15 q-6 -8 2 -15" fill="none" stroke="var(--muted)" stroke-width="1.8" stroke-linecap="round"/>'}
};
"""

JS_FIGURES = r"""
function propSvg(art,x,y,s){
  const H=HUE[art]||HUE.none; let d="";
  if(HELD[art]) d=HELD[art].d(H);
  else if(art==="sword") d='<path d="M-3 0 L-3 -64 L0 -76 L3 -64 L3 0Z" '+STEEL+'/><rect x="-11" y="-3" width="22" height="5" rx="1" fill="'+H+'" class="ink"/><rect x="-2.2" y="2" width="4.4" height="13" fill="'+H+'" class="ink"/>';
  else if(art==="lance") d='<path d="M0 44 L0 -100" class="ink" fill="none"/><path d="M0 -118 L7 -96 L-7 -96Z" '+STEEL+'/><path d="M0 -94 L18 -89 L0 -82Z" fill="'+H+'" class="ink"/>';
  else if(art==="axe") d='<path d="M0 34 L0 -72" class="ink" fill="none"/><path d="M0 -74 Q24 -76 24 -52 Q24 -38 0 -34 Q9 -54 0 -74Z" '+STEEL+'/>';
  else if(art==="bow") d='<path d="M2 -66 Q40 0 2 66" class="ink" fill="none"/><path d="M2 -66 L2 66" fill="none" stroke="var(--ink)" stroke-width="1"/>';
  else if(art==="brawl") d='<rect x="-10" y="-12" width="20" height="17" rx="5" fill="'+H+'" class="ink"/><path d="M-6 -12 L-6 -4 M0 -12 L0 -4 M6 -12 L6 -4" class="ink" fill="none"/>';
  else if(art==="reason") d='<rect x="-15" y="-26" width="30" height="26" rx="2" fill="'+H+'" class="ink"/><path d="M-9 -26 L-9 0" class="ink" fill="none"/><path d="M4 -17 l2 4 4 .5 -3 3 .8 4 -3.8-2 -3.8 2 .8-4 -3-3 4-.5z" fill="var(--leaf)" stroke="none"/>';
  else if(art==="faith") d='<path d="M0 0 L0 -26" class="ink" fill="none"/><circle cx="0" cy="-36" r="10" fill="'+H+'" class="ink"/><path d="M-5 -36 h10 M0 -41 v10" class="ink" fill="none"/><path d="M0 -50 q-7 -8 0 -15 q7 -8 0 -16" fill="none" stroke="var(--muted)" stroke-width="1.6" stroke-linecap="round"/>';
  else if(art==="authority") d='<rect x="-18" y="-10" width="36" height="12" rx="6" fill="var(--leaf)" class="ink"/><path d="M-12 -4 h24" class="ink" fill="none"/>';
  else d='<path d="M0 36 L0 -58" class="ink" fill="none"/>';
  return '<g transform="translate('+x+' '+y+') scale('+s+')">'+d+'</g>';
}
// The pair weapon each class carries: Nick's word where he gave one, else the only weapon that needs its two skills.
const GEAR={cls_billman:"wpn_halberd",cls_templar:"wpn_hammer",cls_spellblade:"wpn_athame",cls_battlemage:"wpn_labrys",cls_sagittarian:"wpn_astrolabe",
  cls_chevalier:"wpn_glaive",cls_monk:"wpn_vajra",cls_cestus:"wpn_pata",cls_guardian:"wpn_katar",cls_warden:"wpn_bayonet",cls_kyudoka:"wpn_slingshot",
  cls_vanguard:"wpn_bardiche",cls_astrata:"wpn_vesper",cls_ash_ascetic:"wpn_lamin",cls_pardoner:"wpn_indulgence",cls_miasma_warden:"wpn_censer",
  cls_jaguar_knight:"wpn_maul",cls_fianna:"wpn_bow_blade",cls_immortal:"wpn_atlatl",cls_exarch:"wpn_reliquary_sword"};
const WIDE=["wpn_labrys","wpn_maul","wpn_hammer","wpn_bayonet"];   // held a little further out, clear of the face
const OFFHAND={cls_cestus:"wpn_tiger_shuriken"};
// Drafted: what each flying class rides, and the two paragons who wear their own wings.
const MOUNT={cls_falcon_knight:"pegasus",cls_sky_archer:"pegasus",cls_seraph_knight:"pegasus",cls_wyvern_lord:"wyvern",cls_dragoon:"wyvern"};
const MOUNT_SETTLED=["cls_dragoon","cls_wyvern_lord"];   // Dragoon: Nick, ledger Q467
const WINGS={cls_eagle_knight:"eagle",cls_tzitzimitl:"star"};
const mountOf=c=>c.movement==="riding"?"horse":c.movement==="flying"?(WINGS[c.id]?null:MOUNT[c.id]||"pegasus"):null;

// Folded paper: every facet is a flat polygon in one of three tones of the same sheet.
function paper(col){
  const t=['color-mix(in oklab, '+col+' 55%, var(--leaf))','color-mix(in oklab, '+col+' 82%, var(--leaf))','color-mix(in oklab, '+col+' 82%, var(--ink))'];
  return (pts,tone)=>'<polygon points="'+pts+'" fill="'+t[tone]+'" class="ink"/>';
}
// A feathered wing: long folds fanned from the arm (root, elbow), then the arm laid over them.
function featherWing(f,g,root,elbow,wrist,tips){
  const n=tips.length; let s="";
  for(let i=n-1;i>=0;i--){
    const u=i/(n-1), hx=wrist[0]+(root[0]-wrist[0])*u, hy=wrist[1]+(root[1]-wrist[1])*u;
    const nx=wrist[0]+(root[0]-wrist[0])*Math.min(1,u+1.5/(n-1)), ny=wrist[1]+(root[1]-wrist[1])*Math.min(1,u+1.5/(n-1));
    const t=tips[i], m=[(hx+t[0])/2+(nx-hx)*.55,(hy+t[1])/2+(ny-hy)*.55];
    s+=f(hx+","+hy+" "+t+" "+m+" "+nx+","+ny, i%2?1:0)+(i<4?g((hx+(t[0]-hx)*.62)+","+(hy+(t[1]-hy)*.62)+" "+t+" "+m,0):"");
  }
  return s+f(root+" "+elbow+" "+wrist+" "+[(root[0]+wrist[0])/2,(root[1]+wrist[1])/2+6],0);
}
// A skin wing: fingers from the wrist, with the sheet pulled in between them.
function skinWing(f,root,wrist,tips){
  let s=""; const e=tips.concat([root]);
  for(let i=0;i<e.length-1;i++){
    const a=e[i],b=e[i+1],m=[(a[0]+b[0])/2+(wrist[0]-(a[0]+b[0])/2)*.24,(a[1]+b[1])/2+(wrist[1]-(a[1]+b[1])/2)*.24];
    s+=f(wrist+" "+a+" "+m,i%2)+f(wrist+" "+m+" "+b,i%2?0:1);
  }
  const claw=[wrist[0]+(wrist[0]<root[0]?-3:3),wrist[1]-13];
  return s+f(root+" "+[wrist[0]-3,wrist[1]]+" "+claw+" "+[wrist[0]+4,wrist[1]+2]+" "+[root[0]+7,root[1]],2);
}
const mir=(p,c)=>[2*c-p[0],p[1]];
function horseBody(f,m,air){
  // f the hide, m the mane and tail
  let s=m("54,154 36,158 "+(air?"8,172 -8,194 22,184 48,172":"26,174 20,204 34,192 46,174"),1)+m("54,154 36,158 "+(air?"8,172":"26,174")+" 46,172",0);
  s+=air
    ? f("124,176 138,178 160,188 152,206 146,203 150,191 126,188",2)+f("76,178 62,190 40,198 30,212 25,207 36,192 58,176",2)
      +f("130,172 144,170 172,176 170,196 163,195 163,183 136,186",1)+f("66,170 52,186 28,190 12,202 9,196 24,182 46,176 52,164",1)
    : f("116,180 127,180 124,216 117,216",2)+f("74,180 85,184 82,216 75,216",2)
      +f("126,176 142,172 160,190 152,212 146,210 150,193 130,188",1)+f("52,172 70,180 63,200 67,216 59,216 53,200",1);
  s+=f("52,154 94,152 136,150 128,180 66,182",1)+f("66,182 128,180 98,192",2);
  s+=f("52,154 46,168 60,186 82,166",0)+f("136,150 148,164 138,184 116,176",0);
  s+=f("118,152 158,104 150,160",0)+f("158,104 172,114 150,160",1);
  s+=m("160,100 148,102 149,111 138,114 139,124 128,128 129,139 116,152 136,146 158,112",2);
  s+=f("162,102 166,84 171,99",1)+f("156,104 171,97 186,112 166,122",0)+f("186,112 197,124 189,132 166,122",1);
  return s+'<circle cx="173" cy="108" r="1.8" fill="var(--ink)"/><path d="M188 118 L166 122" fill="none" class="ink"/>';
}
const cloth=(f)=>f("84,150 118,149 124,174 102,180 80,176",1)+f("84,150 102,180 80,176",0);
function mountSvg(kind,H,c){
  const near={root:[104,158],elbow:[74,96],wrist:[26,58]}, seraph=c.id==="cls_seraph_knight";
  const tint=paper(H), back=[],front=[];
  if(kind==="horse"){
    const hide=paper("var(--m-worn)"), mane=paper("color-mix(in oklab, var(--m-worn) 60%, var(--ink))");
    front.push(horseBody(hide,mane,false),cloth(tint));
  } else if(kind==="pegasus"){
    const white=paper("color-mix(in oklab, var(--m-silver) 60%, var(--leaf))"), far=paper("color-mix(in oklab, var(--m-silver) 85%, var(--m-iron))");
    back.push(featherWing(far,tint,[126,156],[150,92],[192,44],[[236,14],[240,38],[238,60],[232,80],[222,96],[208,108],[190,118]]));
    if(seraph) back.push(featherWing(white,tint,[96,164],[64,150],[20,146],[[-26,150],[-20,166],[-8,178],[8,188],[28,192]]));
    front.push(horseBody(white,paper("color-mix(in oklab, "+H+" 45%, var(--m-silver))"),true));
    front.push(featherWing(white,tint,near.root,near.elbow,near.wrist,[[-26,26],[-30,52],[-26,76],[-16,98],[0,118],[20,134],[42,146]]),cloth(tint));
  } else {
    const hide=paper("color-mix(in oklab, "+H+" 75%, var(--m-iron))"), skin=paper("color-mix(in oklab, "+H+" 60%, var(--gold-soft))"), dim=paper("color-mix(in oklab, "+H+" 55%, var(--m-iron))");
    back.push(skinWing(dim,[126,156],[172,60],[[238,34],[236,76],[216,108],[186,128]]));
    let b=hide("72,158 36,170 10,192 -8,188 14,176 40,156 74,150",1)+hide("72,158 74,150 40,156 30,166",0)+hide("-8,188 -28,176 -22,196 -30,208 -6,200 10,192",2);
    b+=hide("106,176 122,178 128,194 118,206 124,214 112,212 110,204 116,194",2)+hide("84,176 102,182 98,198 86,206 92,216 78,214 77,204 86,194 74,184",1);
    b+=hide("70,154 104,150 140,152 132,178 92,188 74,176",1)+skin("92,188 132,178 140,152 120,176",0);
    b+=hide("70,154 74,176 96,168",0)+hide("122,152 146,140 152,112 164,104 162,136 140,164",1)+skin("162,136 140,164 146,140 154,126",0);
    b+=hide("160,100 138,86 144,82 168,94",2)+hide("164,96 150,74 156,72 174,92",2);
    b+=hide("152,112 160,98 176,90 192,98 182,114 164,118",0)+hide("192,98 212,108 210,114 182,114",1)+hide("164,118 182,114 204,118 198,123 176,126",2);
    b+='<path d="M196 114 l2 5 2.5 -5 M203 114 l1.5 4 2.5 -4" fill="var(--leaf)" class="ink"/><path d="M175 101 l7 1 -5 4z" fill="var(--gold)" class="ink"/>';
    b+=[[128,146],[138,136],[144,122]].map(p=>hide((p[0]-4)+","+(p[1]+5)+" "+(p[0]-9)+","+(p[1]-8)+" "+(p[0]+4)+","+(p[1]-3),2)).join("");
    front.push(b,skinWing(skin,near.root,[36,62],[[-28,42],[-28,88],[-4,124],[36,146]]),cloth(tint));
  }
  return back.join("")+front.join("");
}
function ownWings(kind,H){
  if(kind==="eagle"){
    const f=paper("color-mix(in oklab, var(--m-worn) 75%, "+H+")"), g=paper("var(--m-silver)");
    const L=[[92,104],[62,74],[20,60],[[-24,46],[-26,72],[-20,94],[-8,114],[8,130],[28,142],[50,148]]];
    return featherWing(f,g,...L)+featherWing(f,g,mir(L[0],100),mir(L[1],100),mir(L[2],100),L[3].map(p=>mir(p,100)));
  }
  // bare bones, a star at every fingertip
  const tips=[[-24,40],[-26,82],[-8,118],[24,140]], w=[36,62], r=[92,106], n=paper("color-mix(in oklab, "+H+" 55%, var(--ink))"), bone='fill="none" stroke="var(--m-silver)" stroke-width="3.4" stroke-linecap="round"', edge='fill="none" stroke="var(--ink)" stroke-width="5.6" stroke-linecap="round"';
  return [p=>p,p=>mir(p,100)].map(m=>{
    const W=m(w),R=m(r),T=tips.map(m), line="M"+R+" L"+W+T.map(t=>" M"+W+" L"+t).join("");
    return skinWing(n,R,W,T)+'<path d="'+line+'" '+edge+'/><path d="'+line+'" '+bone+'/>'+T.map(t=>star4(t[0],t[1],9,2.4,GOLD)).join("");
  }).join("");
}
function figureSvg(c){
  const mv=c.movement, tier=c.tier, arts=c.arts||[], a1=arts[0]||null, a2=arts[1]||null;
  const raw2=c.art2raw, H=a1?HUE[a1]:HUE.none;
  const body='color-mix(in oklab, '+H+' 58%, var(--leaf))', trim='var(--gold)';
  const mount=mountOf(c), arm=mv==="armor", fly=mv==="flying", own=fly?WINGS[c.id]:null;
  const cape=tier==="order"||tier==="paragon"||tier==="hybrid"||tier==="shadow";
  const capeFill='fill="color-mix(in oklab, '+(tier==="shadow"?'var(--ink)':'var(--accent)')+' 62%, var(--leaf))" class="ink"';
  const box=fly?"-34 -24 278 264":mount?"-4 -20 212 250":"0 -10 200 240";
  let s='<svg class="fig" viewBox="'+box+'" role="img" aria-label="'+esc(c.name)+', '+(mount?'riding a '+mount:own?'on '+(own==="eagle"?'eagle':'bone')+' wings':'an '+esc(mv)+' figure')+'">';
  s+='<ellipse class="shadow" cx="100" cy="'+(fly?232:216)+'" rx="'+(mount?66:own?30:44)+'" ry="'+(fly?4:6)+'"/>';
  s+='<g transform="translate(0 '+(own?-14:0)+')">';
  if(own) s+=ownWings(own,H);
  if(mount) s+=mountSvg(mount,H,c);
  if(cape) s+=mount?'<path d="M86 90 L58 108 L34 142 L62 138 L70 150 L92 126Z" '+capeFill+'/><path d="M86 90 L62 138" fill="none" class="ink"/>':'<path d="M80 92 Q54 150 60 206 L96 176Z" '+capeFill+'/>';
  s+=mount?'<path d="M106 150 L118 168 L112 196 L123 198" class="ink" fill="none"/>'
    :'<path d="M91 152 L88 '+(own?196:208)+' M109 152 L112 '+(own?196:208)+'" class="ink" fill="none"/>';
  s+='<g transform="translate(0 '+(mount?-4:0)+')">';
  if(arm) s+='<path d="M72 92 Q100 82 128 92 L134 156 L66 156Z" fill="'+body+'" class="ink"/><circle cx="70" cy="98" r="13" fill="color-mix(in oklab, '+H+' 40%, var(--m-iron))" class="ink"/><circle cx="130" cy="98" r="13" fill="color-mix(in oklab, '+H+' 40%, var(--m-iron))" class="ink"/>';
  else s+='<path d="M84 92 Q100 85 116 92 L121 154 L79 154Z" fill="'+body+'" class="ink"/>';
  if(tier==="trained") s+='<path d="M84 94 L118 152" class="ink" fill="none"/>';
  if(tier==="commoner") s+='<path d="M92 128 h16 v12 h-16z" fill="var(--leaf)" class="ink"/>';
  if(tier==="order"||tier==="paragon") s+='<circle cx="116" cy="100" r="4.5" fill="'+trim+'" class="ink"/>';
  if(tier==="hybrid") s+='<path d="M100 88 L121 154 L100 154Z" fill="color-mix(in oklab, '+HUE[a2||a1||"none"]+' 58%, var(--leaf))" class="ink"/><circle cx="94" cy="100" r="4.5" fill="'+HUE[a1||"none"]+'" class="ink"/><circle cx="106" cy="100" r="4.5" fill="'+HUE[a2||a1||"none"]+'" class="ink"/>';
  if(tier==="personal") s+='<circle cx="100" cy="124" r="8" fill="none" stroke="'+trim+'" stroke-width="2"/><path d="M100 116 L103 124 L100 132 L97 124Z" fill="'+trim+'"/>';
  s+='<path d="M'+(arm?70:84)+' 98 L72 130" class="ink" fill="none"/><path d="M'+(arm?130:116)+' 98 L'+(WIDE.includes(GEAR[c.id])?135:128)+' 118" class="ink" fill="none"/>';
  // head
  if(tier==="shadow") s+='<circle cx="100" cy="72" r="13" fill="var(--ink)" class="ink"/><path d="M84 78 Q100 38 116 78 Q100 64 84 78Z" fill="var(--ink)" class="ink"/>';
  else if(own==="star") s+='<path d="M88 66 L93 58 L107 58 L112 66 L110 78 L105 80 L105 87 L95 87 L95 80 L90 78Z" fill="var(--m-silver)" class="ink"/><path d="M92 68 l6 1 -2 6 -4 -1z M108 68 l-6 1 2 6 4 -1z M100 76 l2 4 -4 0z" fill="var(--ink)"/><path d="M98 82 v5 M102 82 v5" class="ink" fill="none"/>';
  else if(arm) s+='<circle cx="100" cy="72" r="14" fill="var(--m-iron)" class="ink"/><rect x="90" y="68" width="20" height="5" fill="var(--ink)"/>';
  else s+='<circle cx="100" cy="72" r="13" fill="var(--skin)" class="ink"/>'+(own==="eagle"
    ?'<path d="M84 88 L82 64 L92 52 L108 52 L118 60 L110 62 L113 70 L100 64 L90 72 L92 86Z" fill="var(--m-silver)" class="ink"/><path d="M108 52 L126 60 L124 72 L118 65 L110 62Z" '+GOLD+'/><circle cx="104" cy="57.5" r="1.8" fill="var(--ink)"/>'
    :'<path d="M87 70 Q100 52 113 70 Q100 62 87 70Z" fill="color-mix(in oklab, var(--ink) 80%, var(--leaf))"/>');
  if(tier==="paragon") s+='<circle cx="100" cy="68" r="27" fill="none" stroke="'+trim+'" stroke-width="2.6"/><path d="M100 30 l3 7 7 .8 -5.4 4.6 1.8 7 -6.4 -3.8 -6.4 3.8 1.8 -7 -5.4 -4.6 7 -.8z" fill="'+trim+'" class="ink"/>';
  s+='</g>';
  // hands: the class's own pair weapon if it has one, else one thing per art
  const hx=arm?134:128, hy=mount?114:arm?116:118, ox=arm?66:72, oy=mount?126:130, gear=GEAR[c.id];
  if(gear){
    s+=propSvg(gear,hx+(WIDE.includes(gear)?7:0),hy,1);
    if(OFFHAND[c.id]) s+=propSvg(OFFHAND[c.id],ox-4,oy+2,.9);
    else if(arts.includes("brawl")) s+=propSvg("brawl",ox,oy,1);
  } else {
    if(a1==="brawl"){ s+=propSvg(a2||"brawl",hx,hy,1)+propSvg("brawl",ox,oy,1); }
    else s+=propSvg(a1||(raw2==="authority"?raw2:"none"),hx+(a1==="bow"?4:0),hy+(a1||raw2==="authority"?0:6),1)+(a2?propSvg(a2,ox-2,oy,.72):"");
    if(raw2==="authority"&&a1) s+=propSvg("authority",64,134,.8);
  }
  return s+'</g></svg>';
}
"""
