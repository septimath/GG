// Offline texture/geometry compiler. Raw source assets stay outside the game.
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
import { pathToFileURL } from 'node:url'
const dir = process.argv[2]
const require = createRequire(path.join(dir, 'manifest.json'))
const sharp = require('sharp')
const { MeshoptSimplifier: reduce } = await import(pathToFileURL(require.resolve('meshoptimizer')).href)
await reduce.ready
const { parts, textures, kind } = JSON.parse(fs.readFileSync(path.join(dir, 'manifest.json')))
const layouts = {
  coat:[0,0,512], skin:[512,0,512], face:[512,512,512],
  hair:[0,512,320], eye:[320,512,192], shoes:[320,704,192],
  brow:[0,832,192], lash:[192,896,128]
}
const layers=[]
for (const [key,[x,y,w]] of Object.entries(layouts)) {
  const src=sharp(textures[key==='face'?'skin':key])
  if (key==='face') {
    const {width,height}=await src.metadata()
    const left=Math.round(width*.68)
    src.extract({left,top:Math.round(height*.32),width:width-left,height:Math.round(height*.36)})
  }
  // Bake a mip-safe border around every island. Cutout areas remain in
  // the alpha channel of the single opaque/cutout material.
  const tile=await src.resize(w-8,w-8,{fit:'fill'}).extend({top:4,bottom:4,right:4,left:4,extendWith:'copy'}).png().toBuffer()
  layers.push({input:tile,left:x,top:y})
}
await sharp({create:{width:1024,height:1024,channels:4,background:'#00000000'}})
  .composite(layers).webp({quality:87,alphaQuality:85,effort:5}).toFile(path.join(dir,'out.webp'))

const vertices=[], normals=[], tex=[], joints=[], color=[]
const lods=[[],[],[]]
// Each accessory has a separate simplification budget. Don't lose the
// iris, brows, shoe soles or hand silhouette to a high-error jacket fold.
const budgets = {
  coat:[6300,1050,220],shoes:[1700,260,50],skin:[9500,1100,175],
  hair:[3250,460,64],eye:[740,88,0],lash:[260,0,0],brow:[210,34,0],kit:[2800,320,54]
}
const materials=['skin','coat','hair','eye','lash','brow','shoes','kit']
const quant=(x,d)=>Math.round(x*d)/d
for (const key of parts) {
  const raw=fs.readFileSync(path.join(dir,key+'.v'))
  const v=new Float32Array(raw.buffer,raw.byteOffset,raw.length/4)
  const idx=fs.readFileSync(path.join(dir,key+'.i'))
  const original=new Uint32Array(idx.buffer,idx.byteOffset,idx.length/4)
  const stride=key==='kit'?12:13
  const pos=[],atts=[]
  for (let i=0;i<v.length;i+=stride) {
    pos.push(v[i],v[i+1],v[i+2])
    atts.push(v[i+3],v[i+4],v[i+5],v[i+6],v[i+7],v[i+9]*v[i+10])
  }
  const p=new Float32Array(pos), a=new Float32Array(atts)
  const remap=new Map()
  let previous=original
  for (let j=0;j<3;j++) {
    const target=budgets[key][j]*3
    if (!target) continue
    if (previous.length>target) {
      const flags=j===0?[]:['Permissive','Prune']
      const w=j===0?[.014,.014,.014,.25,.25,.15]:[.006,.006,.006,.046,.046,.062]
      const [simplified]=reduce.simplifyWithAttributes(previous,p,3,a,6,w,null,target,[.006,.08,.24][j],flags)
      if(simplified.length) previous=simplified
    }
    for(const id of previous){
      if (!remap.has(id)){
        const i=id*stride
        const [x,y,width]=layouts[v[i+8]===1?'face':key]||[0,0,512]
        const mat=materials.indexOf(key)
        remap.set(id,vertices.length/3)
        for(let c=0;c<3;c++){
          vertices.push(quant(v[i+c],8192))
          normals.push(quant(v[i+c+3],128))
        }
        // Whole U tiles encode material id, the fraction is the atlas UV.
        tex.push(mat+quant((x+4+Math.min(1,Math.max(0,v[i+6]))*(width-8))/1024,8192),
          quant((y+4+Math.min(1,Math.max(0,v[i+7]))*(width-8))/1024,8192))
        const joint=v[i+9]
        joints.push(joint===0?4:13,joint)
        if(key==='kit') color.push(quant(v[i+6],256),quant(v[i+7],256),quant(v[i+8],256),1)
        else color.push(quant(v[i+10],128),quant(v[i+11],128),v[i+8]>1?1:0,quant(v[i+12],64))
      }
      lods[j].push(remap.get(id))
    }
  }
}
const buffer=x=>Buffer.from(x.buffer,x.byteOffset,x.byteLength)
const data=[buffer(new Uint32Array([vertices.length/3,...lods.map(l=>l.length)]))]
for(const arr of [vertices,normals,tex,joints,color])data.push(buffer(new Float32Array(arr)))
for(const ids of lods)data.push(buffer(new Uint32Array(ids)))
fs.writeFileSync(path.join(dir,'out.mesh'),Buffer.concat(data))
console.log('Actor',kind,vertices.length/3,'verts, triangles',lods.map(l=>l.length/3))
