import {readFileSync,writeFileSync} from "node:fs"
const src=readFileSync("_build/js/release/build/web/web.js","utf8")
const template=readFileSync("web/template.html","utf8")
const match=src.match(/export\s*\{([^{}]+)\}\s*;?\s*$/)
if(!match) throw Error("Cannot find JS exports in the MoonBit bundle")
const declarations=match[1].split(',').filter(item=>item.trim()).map(item=>{
  const pair=item.trim().match(/^([\w$]+)\s+as\s+([\w$]+)$/)
  if(!pair) throw Error("Unexpected export: "+item)
  return "const "+pair[2]+" = "+pair[1]+";"
})
const engine=src.slice(0,match.index)+declarations.join("\n")
writeFileSync("demo.html",template.replace("/* ENGINE */",()=>engine))
