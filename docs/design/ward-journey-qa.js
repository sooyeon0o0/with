await figma.setCurrentPageAsync(await figma.getNodeByIdAsync('0:1'));
const vm={"stage":"VariableID:7:45","role":"VariableID:7:46","connected":"VariableID:7:47","revoked":"VariableID:7:48","delay":"VariableID:7:49","schedule":"VariableID:7:50","approved":"VariableID:7:51","stageLabel":"VariableID:7:52","share/stage":"VariableID:11:837","share/time":"VariableID:11:838","share/delay":"VariableID:11:839","share/reason":"VariableID:11:840","share/location":"VariableID:11:841","share/exam":"VariableID:11:842","share/health":"VariableID:11:843","share/diagnosis":"VariableID:11:844","draft/stage":"VariableID:11:845","draft/time":"VariableID:11:846","draft/delay":"VariableID:11:847","draft/reason":"VariableID:11:848","draft/location":"VariableID:11:849","draft/exam":"VariableID:11:850","draft/health":"VariableID:11:851","draft/diagnosis":"VariableID:11:852","entryRange":"VariableID:12:1468","queueDetail":"VariableID:12:1469","guardianExpected":"VariableID:12:1470","stepStatus0":"VariableID:12:1471","stepDetail0":"VariableID:12:1472","stepStatus1":"VariableID:12:1473","stepDetail1":"VariableID:12:1474","stepStatus2":"VariableID:12:1475","stepDetail2":"VariableID:12:1476","stepStatus3":"VariableID:12:1477","stepDetail3":"VariableID:12:1478","stepStatus4":"VariableID:12:1479","stepDetail4":"VariableID:12:1480","stepStatus5":"VariableID:12:1481","stepDetail5":"VariableID:12:1482","stepStatus6":"VariableID:12:1483","stepDetail6":"VariableID:12:1484","stepStatus7":"VariableID:12:1485","stepDetail7":"VariableID:12:1486","share/summary":"VariableID:18:1686","share/delayCard":"VariableID:18:1687"};
const actualVars=(await figma.variables.getLocalVariablesAsync()).filter(v=>v.variableCollectionId==='VariableCollectionId:7:44');
const initial=Object.fromEntries(actualVars.map(v=>[v.id,Object.values(v.valuesByMode)[0]]));
let state={...initial},dest=null;const checks=[];
function val(x){if(x.type==='VARIABLE_ALIAS')return state[x.value.id];if(x.type!=='EXPRESSION')return x.value;const a=x.value.expressionArguments.map(val);switch(x.value.expressionFunction){case'EQUALS':return a[0]===a[1];case'LESS_THAN':return a[0]<a[1];case'NOT_EQUAL':return a[0]!==a[1];case'AND':return a.every(Boolean);case'OR':return a.some(Boolean);case'NOT':return !a[0];default:throw Error(x.value.expressionFunction);}}
function run(as){for(const a of as){if(a.type==='SET_VARIABLE')state[a.variableId]=val(a.variableValue);else if(a.type==='NODE')dest=a.destinationId;else if(a.type==='CONDITIONAL'){for(const b of a.conditionalBlocks){if(!b.condition||val(b.condition)){run(b.actions);break;}}}}}
async function click(id){dest=null;const n=await figma.getNodeByIdAsync(id);for(const r of n.reactions)if(r.trigger.type==='ON_CLICK')run(r.actions);return dest;}
function check(name,ok,detail){checks.push({name,ok,detail});}
await click('8:43');check('initial patient',dest==='7:68',dest);
state={...initial};await click('8:47');await click('10:1412');check('premature recovery denied',dest==='10:648'&&state[vm.stage]===0,dest);
await click('10:1410');check('nurse waiting',state[vm.stage]===1,state[vm.stage]);
await click('10:1410');check('duplicate waiting denied',dest==='10:648',dest);
await click('8:49');await click('10:2162');check('admission',state[vm.stage]===2,state[vm.stage]);await click('10:2164');await click('10:2166');await click('10:2168');check('surgery sequence',state[vm.stage]===5,state[vm.stage]);
await click('8:47');await click('10:1412');await click('8:43');check('patient recovery',dest==='10:138',dest);
await click('8:47');await click('10:1414');await click('8:43');check('patient ward',dest==='10:154',dest);
await click('20:1468');check('reset',state[vm.stage]===0&&!state[vm.revoked]&&!state[vm.delay],state[vm.stage]);
await click('8:47');await click('10:1621');await click('8:43');check('patient delayed',dest==='10:68',dest);
await click('8:49');await click('10:889');await click('8:43');check('doctor schedule reflected',dest==='10:514',dest);
await click('8:45');await click('10:873');check('guardian connected and current',state[vm.connected]&&dest==='10:530',dest);
await click('8:43');await click('10:600');await click('10:606');await click('10:664');check('sharing save',state[vm['share/stage']]===false&&state[vm['share/time']]===false&&state[vm['share/summary']]===false,{stage:state[vm['share/stage']],time:state[vm['share/time']],summary:state[vm['share/summary']]});
await click('10:758');await click('8:45');await click('10:873');check('revoked guardian blocked',state[vm.revoked]&&dest==='10:170',dest);
await click('20:1468');await click('8:47');await click('10:1621');check('journey delay time',state['VariableID:37:1474']==='15:40–\n16:30',state['VariableID:37:1474']);await click('10:1410');check('waiting preserves updated estimate',state['VariableID:37:1474']==='15:40–\n16:30',state['VariableID:37:1474']);await click('8:49');await click('10:2162');check('admission records actual time',state['VariableID:37:1474']==='15:40',state['VariableID:37:1474']);
state={...initial};await click('8:45');await click('10:873');await click('10:1057');check('guardian early journey',dest==='54:1286',dest);
state[vm.stage]=6;await click('10:1057');check('guardian recovery journey',dest==='10:546',dest);
state[vm.stage]=7;await click('10:1057');check('guardian ward journey',dest==='10:562',dest);
state[vm.revoked]=true;await click('10:1057');check('revoked journey denied',dest==='10:170',dest);
state={...initial};check('ward private defaults',['VariableID:52:1268','VariableID:52:1270','VariableID:52:1272'].every(id=>state[id]===false));
await click('53:1298');await click('10:664');check('only medication consent saved',state['VariableID:52:1268']===true&&state['VariableID:52:1270']===false&&state['VariableID:52:1272']===false);
await click('53:1298');await click('53:1305');await click('53:1291');await click('10:664');check('independent ward consent',!state['VariableID:52:1268']&&state['VariableID:52:1270']&&state['VariableID:52:1272']);
await click('20:1468');check('ward consent reset',['VariableID:52:1268','VariableID:52:1270','VariableID:52:1272'].every(id=>state[id]===false));
await click('8:47');await click('10:1621');await click('8:49');await click('10:889');check('rounds update reflected',state['VariableID:52:1274']==='내일 오전 9:30–10:30');
const bounds=[];for(const id of ['10:154','10:562','54:1286','8:300']){const f=figma.getNodeById(id);const body=f.findOne(n=>n.name==='Content');bounds.push({id,bodyHeight:body.height,width:body.width,horizontalOverflow:body.children.filter(n=>n.visible&&n.x+n.width>body.width+1).map(n=>n.id)});}
return {checks,bounds,screenCount:figma.currentPage.children.filter(n=>n.type==='FRAME').length};
