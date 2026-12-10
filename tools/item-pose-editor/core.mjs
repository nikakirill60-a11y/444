export const FORMAT='minetro-item-poses';
export const CONTEXTS=['firstperson_righthand','firstperson_lefthand','thirdperson_righthand','thirdperson_lefthand','ground','gui'];
export const LABELS=['1 лицо · правая рука','1 лицо · левая рука','3 лицо · правая рука','3 лицо · левая рука','На земле','В инвентаре'];
export function defaults(catalog){return {format:FORMAT,version:1,units:{translation:'Minecraft display units (1/16 block)',rotation:'degrees',scale:'multiplier'},items:Object.fromEntries(catalog.map(i=>[i.id,{display:Object.fromEntries(CONTEXTS.map(c=>[c,structuredClone(i.display[c]||{translation:[0,0,0],rotation:[0,0,0],scale:[1,1,1]})]))}]))};}
export function validate(input,catalog){
 if(!input||input.format!==FORMAT||input.version!==1||!input.items||typeof input.items!=='object')throw Error('Это не TXT проекта MinETRO Items v1.');
 const result=defaults(catalog),known=new Set(catalog.map(i=>i.id));
 if(Object.keys(input.items).length!==known.size||Object.keys(input.items).some(id=>!known.has(id)))throw Error('Набор предметов не совпадает с редактором.');
 for(const id of known)for(const c of CONTEXTS)for(const [key,min,max] of [['translation',-80,80],['rotation',-360,360],['scale',.01,8]]){
  const v=input.items[id]?.display?.[c]?.[key];if(!Array.isArray(v)||v.length!==3||v.some(n=>typeof n!=='number'||!Number.isFinite(n)||n<min||n>max))throw Error('Неверное значение: '+id+' / '+c+' / '+key);
  result.items[id].display[c][key]=[...v];
 }return result;
}
export function exportText(project,catalog){return JSON.stringify(validate(project,catalog),null,2)+'\n';}
export function importText(text,catalog){if(text.length>1024*1024)throw Error('TXT больше 1 МиБ.');return validate(JSON.parse(text),catalog);}
