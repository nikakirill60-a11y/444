import * as THREE from 'three';
import {OBJLoader} from 'three/addons/loaders/OBJLoader.js';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {CONTEXTS,LABELS,defaults,exportText,importText} from './core.mjs';
const catalog=__ITEMS__,$=id=>document.getElementById(id),status=text=>$('status').textContent=text;
let project=defaults(catalog),item=catalog[0],context=CONTEXTS[0],free=false;
const scene=new THREE.Scene();scene.background=new THREE.Color('#10150f');
const camera=new THREE.PerspectiveCamera(70,1,.01,100);const renderer=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});renderer.setPixelRatio(Math.min(devicePixelRatio,2));renderer.outputColorSpace=THREE.SRGBColorSpace;
$('viewport').append(renderer.domElement);const orbit=new OrbitControls(camera,renderer.domElement);orbit.enableDamping=true;orbit.enabled=false;
scene.add(new THREE.HemisphereLight(0xf2f2dd,0x42473a,2.5));const light=new THREE.DirectionalLight(0xffedcb,3);light.position.set(2,4,5);scene.add(light);
const anchor=new THREE.Group(),display=new THREE.Group(),body=new THREE.Group();scene.add(anchor);anchor.add(display);display.add(body);
const guides=new THREE.Group();scene.add(guides);
const skin=new THREE.MeshStandardMaterial({color:0xc39878,roughness:1}),sleeve=new THREE.MeshStandardMaterial({color:0x505a3d,roughness:1});
for(const side of [-1,1]){const arm=new THREE.Group();const forearm=new THREE.Mesh(new THREE.BoxGeometry(.22,.62,.22),sleeve);forearm.position.y=-.1;arm.add(forearm);const palm=new THREE.Mesh(new THREE.BoxGeometry(.22,.22,.22),skin);palm.position.y=.29;arm.add(palm);arm.position.set(side*.45,-.7,-.65);arm.rotation.x=-.65;guides.add(arm);}
const grid=new THREE.GridHelper(4,32,0x65704d,0x283120);grid.position.y=-1.15;scene.add(grid);
const cache=new Map(),loader=new OBJLoader(),textures=new THREE.TextureLoader();
async function model(entry){
 const group=new THREE.Group();
 const base=entry.parts[0],extent=Math.max(...[0,1,2].map(i=>base.bounds[i+3]-base.bounds[i]));
 group.scale.setScalar(entry.size/extent);
 const centered=new THREE.Group();centered.position.fromArray(base.center).negate();group.add(centered);
 for(const part of entry.parts){const obj=loader.parse(part.obj),materials={};
  await Promise.all(Object.entries(part.textures).map(async([name,url])=>{const map=await textures.loadAsync(url);map.colorSpace=THREE.SRGBColorSpace;materials[name]=new THREE.MeshStandardMaterial({map,side:THREE.DoubleSide,roughness:.8});}));
  obj.traverse(node=>{if(node.isMesh){const replace=m=>{if(!materials[m.name])throw Error('Не найден материал '+m.name);return materials[m.name];};node.material=Array.isArray(node.material)?node.material.map(replace):replace(node.material);}});centered.add(obj);
 }return group;
}
function pose(){return project.items[item.id].display[context];}
function apply(){const p=pose(),left=context.includes('lefthand')?-1:1;
 display.position.set(left*p.translation[0]/16,p.translation[1]/16,p.translation[2]/16);
 // ItemTransformVec3f: translate, rotate Y then X then Z, scale. Left hand mirrors X translation and Y/Z angles.
 display.quaternion.setFromEuler(new THREE.Euler(THREE.MathUtils.degToRad(p.rotation[0]),THREE.MathUtils.degToRad(left*p.rotation[1]),THREE.MathUtils.degToRad(left*p.rotation[2]),'YXZ'));display.scale.fromArray(p.scale);
}
function view(){
 anchor.position.set(0,0,0);anchor.rotation.set(0,0,0);guides.visible=!free&&context.includes('person');grid.visible=free||context==='ground';
 const left=context.includes('lefthand')?-1:1;
 if(context.startsWith('firstperson'))anchor.position.set(left*.56,-.52,-.72);
 else if(context.startsWith('thirdperson')){anchor.position.set(left*.45,-.43,-.65);anchor.rotation.set(0,0,0);}
 if(free){camera.position.set(1.4,.9,2.3);orbit.target.copy(anchor.position);orbit.enabled=true;orbit.update();}
 else{orbit.enabled=false;camera.position.set(0,0,context.startsWith('firstperson')?.55:context.startsWith('thirdperson')?.9:1.2);camera.lookAt(context.includes('person')?new THREE.Vector3(0,0,-1):new THREE.Vector3());}
 apply();
}
const fields=[];
for(const [key,label,min,max,step] of [['translation','Сдвиг · 1/16 блока',-80,80,.05],['rotation','Поворот · градусы',-360,360,.5],['scale','Масштаб',.01,8,.01]]){
 const heading=document.createElement('h3');heading.textContent=label;$('controls').append(heading);
 for(let axis=0;axis<3;axis++){
  const row=document.createElement('label');row.className='axis';row.append('XYZ'[axis]);const range=document.createElement('input'),number=document.createElement('input');range.type='range';number.type='number';
  for(const el of [range,number]){el.min=min;el.max=max;el.step=step;el.setAttribute('aria-label',label+' '+'XYZ'[axis]);row.append(el);}
  function change(el){const value=el.valueAsNumber;if(!Number.isFinite(value)||value<min||value>max){el.setCustomValidity('Допустимо от '+min+' до '+max);return;}el.setCustomValidity('');pose()[key][axis]=value;range.value=number.value=value;apply();status('Есть изменения. Скачай TXT перед закрытием.');}
  range.oninput=()=>change(range);number.oninput=()=>change(number);fields.push({key,axis,range,number});$('controls').append(row);
 }
}
function refresh(){for(const f of fields){f.range.value=f.number.value=pose()[f.key][f.axis];f.number.setCustomValidity('');}$('item-name').textContent=item.name;view();}
let selection=0;
async function choose(){const token=++selection;item=catalog.find(i=>i.id===$('item').value);status('Загрузка модели…');try{if(!cache.has(item.id))cache.set(item.id,model(item));const obj=await cache.get(item.id);if(token!==selection)return;body.clear();body.add(obj);refresh();status('Оригинальная модель готова. Настрой позу и сохрани TXT.');}catch(e){status('Ошибка модели: '+e.message);}}
for(const i of catalog){const o=document.createElement('option');o.value=i.id;o.textContent=i.name;$('item').append(o);}
CONTEXTS.forEach((c,i)=>{const o=document.createElement('option');o.value=c;o.textContent=LABELS[i];$('context').append(o);});
$('item').onchange=choose;$('context').onchange=()=>{context=$('context').value;refresh();};
$('reset').onclick=()=>{if(!confirm('Сбросить только текущую позу?'))return;project.items[item.id].display[context]=defaults(catalog).items[item.id].display[context];refresh();status('Текущая поза сброшена.');};
$('hand').onclick=()=>{free=false;view();};$('orbit').onclick=()=>{free=true;view();};$('camera-reset').onclick=view;
$('fov').oninput=()=>{const v=$('fov').valueAsNumber;if(Number.isFinite(v)&&v>=30&&v<=110){camera.fov=v;camera.updateProjectionMatrix();}};
$('save').onclick=()=>{try{const text=exportText(project,catalog),url=URL.createObjectURL(new Blob([text],{type:'text/plain;charset=utf-8'})),a=document.createElement('a');a.href=url;a.download='MinETRO_items_poses.txt';a.click();setTimeout(()=>URL.revokeObjectURL(url),30000);status('TXT сохранён: все предметы и контексты. Передай этот файл разработчику.');}catch(e){status(e.message);}};
$('load').onchange=async()=>{try{const file=$('load').files[0];if(!file)return;if(file.size>1024*1024)throw Error('TXT больше 1 МиБ.');const next=importText(await file.text(),catalog);if(!confirm('Заменить текущие несохранённые настройки данными из TXT?'))return;project=next;refresh();status('Положения восстановлены из TXT.');}catch(e){status('Не удалось открыть TXT: '+e.message);}finally{$('load').value='';}};
new ResizeObserver(()=>{const box=$('viewport');renderer.setSize(box.clientWidth,box.clientHeight);camera.aspect=box.clientWidth/box.clientHeight;camera.updateProjectionMatrix();}).observe($('viewport'));
renderer.setAnimationLoop(()=>{if(free)orbit.update();renderer.render(scene,camera);});
choose();
