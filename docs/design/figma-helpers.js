
await Promise.all(['Regular','Medium','Bold'].map(style=>figma.loadFontAsync({family:'Noto Sans KR',style})));
const ids=[];const V=Object.fromEntries((await figma.variables.getLocalVariablesAsync()).map(v=>[v.name,v]));
const ST=Object.fromEntries((await figma.getLocalTextStylesAsync()).map(v=>[v.name.split(' / ')[1],v]));
function paint(n,key,stroke=false){const p=figma.variables.setBoundVariableForPaint({type:'SOLID',color:{r:0,g:0,b:0}},'color',V[key]);if(stroke)n.strokes=[p];else n.fills=[p];}
function space(n,p=16,g=12){for(const f of ['paddingTop','paddingBottom','paddingLeft','paddingRight'])n.setBoundVariable(f,V['space/'+p]);n.setBoundVariable('itemSpacing',V['space/'+g]);}
function rounded(n){for(const f of ['topLeftRadius','topRightRadius','bottomLeftRadius','bottomRightRadius'])n.setBoundVariable(f,V['radius/16']);}
function f(parent,name,w=364,dir='VERTICAL',bg=null){const n=figma.createAutoLayout(dir);n.name=name;n.resize(w,10);n.primaryAxisSizingMode='AUTO';n.counterAxisSizingMode='FIXED';n.fills=[];if(parent)parent.appendChild(n);if(bg)paint(n,bg);ids.push(n.id);return n;}
function t(parent,name,chars,style='Body',color='ink',w=324){const n=figma.createText();n.name=name;n.fontName={family:'Noto Sans KR',style:'Regular'};n.textStyleId=ST[style].id;n.characters=chars;n.resize(w,10);paint(n,color);parent.appendChild(n);n.textAutoResize='HEIGHT';ids.push(n.id);return n;}
function property(c,n,label){const key=c.addComponentProperty(label,'TEXT',n.characters);n.componentPropertyReferences={characters:key};return key;}
function c(name,w=364){const n=figma.createComponent();n.name=name;n.resize(w,10);n.layoutMode='VERTICAL';n.primaryAxisSizingMode='AUTO';n.counterAxisSizingMode='FIXED';ids.push(n.id);return n;}
function props(n,values){const owner=n.type==='INSTANCE'?n.mainComponent:n; const def=owner.parent?.type==='COMPONENT_SET'?owner.parent.componentPropertyDefinitions:owner.componentPropertyDefinitions;const p={};for(const [k,v]of Object.entries(values)){const key=Object.keys(def).find(x=>x.split('#')[0]===k);if(key)p[key]=v;}n.setProperties(p);}
function inst(comp,parent,name,values={}){const n=comp.createInstance();n.name=name;parent.appendChild(n);props(n,values);ids.push(n.id);return n;}
