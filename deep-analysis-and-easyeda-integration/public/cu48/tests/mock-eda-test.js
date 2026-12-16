// node harness: mock EDA with a small symbol model, run H.build on a 555 blinker spec (single-line flattened code as the bridge may do)
const fs=require('fs');
const ps=fs.readFileSync(__dirname+'/../src/eda.ps1','utf8');
const m=ps.match(/\$script:C46H = @'\n([\s\S]*?)\n'@/);
let H=m[1];
const flat=process.argv[2]==='flat';
if(flat)H=H.replace(/\r?\n/g,' ');
const lib={
 'NE555':{name:'NE555P',pins:[['1','GND','L',0],['2','TRIG','L',1],['3','OUT','R',0],['4','RESET','L',2],['5','CTRL','R',1],['6','THR','L',3],['7','DIS','R',2],['8','VCC','L',4]]},
 'R':{name:'0603WAF1002T5E 10k',pins:[['1','1','T',0],['2','2','B',0]]},
 'C':{name:'CL10B104KB8NNNC 100nF',pins:[['1','1','T',0],['2','2','B',0]]},
 'LED':{name:'LED red',pins:[['1','K','T',0],['2','A','B',0]]}};
const state={comps:[],wires:[],flags:[],n:0};
const mkPins=(c)=>{const def=lib[c.key];return def.pins.map(([num,name,side,idx])=>{let x=c.x,y=c.y;if(side==='L'){x=c.x;y=c.y-idx*10}else if(side==='R'){x=c.x+300;y=c.y-idx*10}else if(side==='T'){x=c.x;y=c.y+(num==='1'?100:0)}else{x=c.x;y=c.y-0}if(def.pins.length==2){x=c.x;y=c.y+(num==='1'?0:-100)}return {getState_PinNumber:()=>num,getState_PinName:()=>name,getState_X:()=>x,getState_Y:()=>y,getState_Rotation:()=>0}})};
const eda={
 dmt_Schematic:{getAllSchematicPagesInfo:async()=>[{uuid:'p1',name:'Page1'}]},
 dmt_EditorControl:{openDocument:async()=>'tab1',activateDocument:async()=>{}},
 lib_Device:{search:async(k)=>{const key=/555/i.test(k)?'NE555':/led/i.test(k)?'LED':/cap|100n|uf|nf/i.test(k)?'C':/res|10k|1k|k/i.test(k)?'R':null;if(!key)return [];const d=lib[key];return [{uuid:'u-'+key,libraryUuid:'L',name:d.name,supplierId:'C'+(100+key.length),description:k,footprint:'x',key}]},searchByProperties:async()=>[]},
 sch_PrimitiveComponent:{
  create:async(item,x,y)=>{const c={id:'c'+(++state.n),key:item.key,x,y,des:'?'};state.comps.push(c);return {getState_PrimitiveId:()=>c.id}},
  modify:async(id,o)=>{const c=state.comps.find(c=>c.id===id);if(o.designator)c.des=o.designator;if(o.x!==undefined){c.x=o.x;c.y=o.y}return {}},
  getAllPinsByPrimitiveId:async(id)=>mkPins(state.comps.find(c=>c.id===id)),
  createNetFlag:async(k,net,x,y,rot)=>{state.flags.push({k,net,x,y,rot});return {}}},
 sch_PrimitiveWire:{create:async(pts,net)=>{state.wires.push({pts,net});return {}}},
 sch_Document:{save:async()=>true},
 sch_Netlist:{getNetlist:async(t)=>{if(t!=='Protel2')throw new Error('bad type');const nets={};for(const w of state.wires){const [x,y]=w.pts;for(const c of state.comps){for(const p of mkPins(c)){if(Math.abs(p.getState_X()-x)<0.5&&Math.abs(p.getState_Y()-y)<0.5){(nets[w.net]=nets[w.net]||[]).push(c.des+'-'+p.getState_PinNumber())}}}}return '[\nR1\n]\n'+Object.keys(nets).map(k=>'(\n'+k+'\n'+nets[k].join('\n')+'\n)').join('\n')}}
};
const body=H+`
const spec={parts:[{ref:'U1',search:'NE555'},{ref:'R1',search:'0603 10k resistor',value:'10k'},{ref:'R2',search:'0603 10k resistor',value:'10k'},{ref:'C1',search:'100nF capacitor'},{ref:'C2',search:'100nF capacitor'},{ref:'D1',search:'LED red'},{ref:'R3',search:'1k resistor'}],nets:['VCC: U1.8 U1.4 R1.1 R3.1','GND: U1.1 C1.2 C2.2 D1.K','DIS: U1.7 R1.2 R2.1','THR: U1.6 U1.2 R2.2 C1.1','OUT: U1.3 R3.2','LEDA: D1.A C2.1','CTRL: U1.5']};
const r=await H.build(spec);return r;`;
const AF=Object.getPrototypeOf(async function(){}).constructor;
(async()=>{try{const f=new AF('eda',body);const r=await f(eda);console.log(JSON.stringify({ok:r.ok,errors:r.errors,warnings:r.warnings,verify:r.verify,unconn:r.unconnectedPins,placed:r.placed.length,wires:state.wires.length,flags:state.flags.map(f=>f.k+':'+f.net+'@'+f.rot).slice(0,4)},null,1));
 // overlap check: no two stubs of different nets overlap
 let bad=0;for(let i=0;i<state.wires.length;i++)for(let j=i+1;j<state.wires.length;j++){const a=state.wires[i],b=state.wires[j];if(a.net===b.net)continue;const [ax1,ay1,ax2,ay2]=a.pts,[bx1,by1,bx2,by2]=b.pts;const ox=Math.min(Math.max(ax1,ax2),Math.max(bx1,bx2))>=Math.max(Math.min(ax1,ax2),Math.min(bx1,bx2));const oy=Math.min(Math.max(ay1,ay2),Math.max(by1,by2))>=Math.max(Math.min(ay1,ay2),Math.min(by1,by2));if(ox&&oy){bad++;console.log('TOUCH',a.net,a.pts,b.net,b.pts)}}console.log('touching stubs of different nets:',bad)}catch(e){console.log('CRASH',e.stack)}})();
