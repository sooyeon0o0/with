
const body=await figma.getNodeByIdAsync(BODYID);
const C={};for(const [k,id]of Object.entries(COMPID)){C[k]=await figma.getNodeByIdAsync(id);}
const actions=[],blocks=[];
for(const [idx,item]of ITEMS){
 let node;
 if(item.type==='card'){node=inst(C[item.tone||'card'],body,'Card / '+item.title,{Title:item.title,Value:item.value,Detail:item.detail});if(item.bind){const text=node.findAllWithCriteria({types:['TEXT']}).find(n=>n.name==='Value');text.setBoundVariable('characters',V[item.bind]);}}
 if(item.type==='note'){node=t(body,'Note',item.text,'Caption','muted',364);}
 if(item.type==='button'){node=inst(C[item.tone||'button'],body,'Action / '+item.label,{Label:item.label});}
 if(item.type==='section'||item.type==='timeline'||item.type==='toggles'){
 node=f(body,item.type==='timeline'?'Surgery timeline':item.title,364,'VERTICAL','surface');rounded(node);space(node,16,8);
 if(item.type!=='timeline')t(node,'Section title',item.title,'Heading','ink',332);
 if(item.type==='section')for(const [index,title,detail,status]of item.rows){const row=inst(C.row,node,'Row / '+title,{Index:index,Title:title,Detail:detail,Status:status});row.findAllWithCriteria({types:['TEXT']}).find(n=>n.name==='Index').fontSize=11;}
 if(item.type==='timeline'){const steps=['수술 전 준비','수술장 이동','수술 전 대기','수술실 입실','마취 준비','수술 진행','회복실 관찰','병실 복귀'];for(let i=0;i<steps.length;i++){const complete=i<item.stage||(i===7&&item.stage===7);const current=i===item.stage&&!complete;const row=inst(C.row,node,'Step / '+i,{Index:String(i+1).padStart(2,'0'),Title:steps[i],Detail:complete?'확인이 끝났어요':current?'현재 진행 중이에요':'다음 안내를 기다려 주세요',Status:complete?'완료':current?'진행 중':'예정'});if(current){paint(row,'soft');rounded(row);}if(i>item.stage)row.opacity=0.65;}}
 if(item.type==='toggles'){for(let i=0;i<item.items.length;i++){const [label,checked]=item.items[i];const row=inst(C.toggle,node,'Sharing / '+i,{Label:label,Checked:checked});actions.push({node:row.id,toggle:i,checked});}}
 }
 if(item.to||item.action||item.set)actions.push({node:node.id,to:item.to,action:item.action,set:item.set,route:item.route});
 blocks.push({id:node.id,index:idx,type:item.type});
}
return {createdNodeIds:ids,blocks,actions};
