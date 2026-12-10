import {build} from 'esbuild';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {zipSync,strToU8} from 'fflate';
import {fileURLToPath} from 'node:url';
import path from 'node:path';
const here=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(here,'../..'),assets=path.join(root,'src/main/resources/assets/metroport');
const meshes=JSON.parse(readFileSync(path.join(assets,'blackrazid_gadget_meshes.json')));
const items=[['blackrazid_lamp','Фонарик','flashlight',.48],['blackrazid_flyashka','Фляга','flyashka',.32],['blackrazid_power','Динамо-зарядка','dynamo',.40]].map(([id,name,mesh,size])=>{
 const source=JSON.parse(readFileSync(path.join(assets,'models/item/'+id+'.json')));
 const parts=(mesh==='dynamo'?['dynamo','meh','strelka']:[mesh]).map(key=>({key,...meshes[key],obj:gunzipSync(readFileSync(path.join(assets,'models/blackrazid/gadgets/'+key+'.obj.gz'))).toString(),textures:Object.fromEntries(Object.entries(meshes[key].materials).map(([mat,res])=>[mat,'data:image/png;base64,'+readFileSync(path.join(assets,res.replace('metroport:',''))).toString('base64')]))}));
 return {id:'minetro:'+id,name,mesh,size,display:source.display,parts};
});
const result=await build({entryPoints:[path.join(here,'app.mjs')],bundle:true,minify:true,write:false,format:'iife',target:['chrome100','firefox100'],define:{__ITEMS__:JSON.stringify(items)}});
const html=readFileSync(path.join(here,'index.html'),'utf8').replace('/*STYLE*/',()=>readFileSync(path.join(here,'style.css'),'utf8')).replace('/*APP*/',()=>result.outputFiles[0].text.replaceAll('</script','<\\/script'));
const out=path.join(root,'artifacts/item-pose-editor');mkdirSync(out,{recursive:true});writeFileSync(path.join(out,'MinETRO_Items_Editor.html'),html);
const files={'MinETRO_Items_Editor.html':strToU8(html),'ИНСТРУКЦИЯ.txt':new Uint8Array(readFileSync(path.join(here,'README_RU.txt'))),'LICENSE_THREE.txt':new Uint8Array(readFileSync(path.join(here,'node_modules/three/LICENSE'))),'LICENSE_FFLATE.txt':new Uint8Array(readFileSync(path.join(here,'node_modules/fflate/LICENSE')))};
mkdirSync(path.join(root,'downloads'),{recursive:true});writeFileSync(path.join(root,'downloads/MinETRO_Items_Editor_v1.zip'),zipSync(files,{level:9}));console.log('Built offline editor:',html.length,'characters; 3 original items / 5 meshes.');
