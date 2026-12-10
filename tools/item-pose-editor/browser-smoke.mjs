import assert from 'node:assert/strict';
import {resolve} from 'node:path';
import {readFile,mkdir} from 'node:fs/promises';
const {chromium}=await import(process.env.PLAYWRIGHT_MODULE||'playwright');
const pack=process.env.CHROMIUM_MODULE?(await import(process.env.CHROMIUM_MODULE)).default:null;
const browser=await chromium.launch({headless:true,executablePath:pack?await pack.executablePath():undefined,args:pack?[...pack.args.filter(a=>!['--single-process','--disable-web-security'].includes(a)),'--enable-unsafe-swiftshader']:['--no-sandbox','--enable-unsafe-swiftshader']});
try{
 const page=await browser.newPage({acceptDownloads:true,viewport:{width:1360,height:960}}),errors=[],network=[];
 page.on('pageerror',e=>errors.push(e.message));await page.route(/^https?:/,route=>{network.push(route.request().url());return route.abort();});
 await page.goto('file://'+resolve('artifacts/item-pose-editor/MinETRO_Items_Editor.html'));
 await page.locator('#status').filter({hasText:'Оригинальная модель готова'}).waitFor({timeout:60000});
 for(const id of ['minetro:blackrazid_lamp','minetro:blackrazid_flyashka','minetro:blackrazid_power']){
  await page.selectOption('#item',id);await page.locator('#status').filter({hasText:'Оригинальная модель готова'}).waitFor({timeout:60000});
  await page.locator('.axis input[type=number]').first().fill('3.25');await page.locator('.axis input[type=number]').first().dispatchEvent('input');
 }
 const downloadPromise=page.waitForEvent('download');await page.click('#save');const download=await downloadPromise;
 const text=await readFile(await download.path(),'utf8'),project=JSON.parse(text);
 assert.equal(Object.keys(project.items).length,3);for(const item of Object.values(project.items))assert.equal(item.display.firstperson_righthand.translation[0],3.25);
 await page.locator('#load').setInputFiles({name:'bad.txt',mimeType:'text/plain',buffer:Buffer.from('{}')});await page.locator('#status').filter({hasText:'Не удалось открыть TXT'}).waitFor();
 page.once('dialog',dialog=>dialog.accept());await page.locator('#load').setInputFiles({name:'good.txt',mimeType:'text/plain',buffer:Buffer.from(text)});await page.locator('#status').filter({hasText:'восстановлены'}).waitFor();
 await page.click('#orbit');await page.click('#hand');await page.selectOption('#item','minetro:blackrazid_lamp');await page.locator('#status').filter({hasText:'Оригинальная модель готова'}).waitFor();
 await mkdir('artifacts/item-pose-editor',{recursive:true});await page.screenshot({path:'artifacts/item-pose-editor/PREVIEW.png'});
 await page.setViewportSize({width:390,height:844});assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth),false);
 assert.deepEqual(errors,[]);assert.deepEqual(network,[]);
 console.log('PASS offline file:// · all 3 models · TXT export/import · malformed TXT · camera modes · 390px layout · no network');
}finally{await browser.close();}
