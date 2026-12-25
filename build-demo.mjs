import {readFileSync,writeFileSync} from "node:fs"
const src=readFileSync("_build/js/release/build/web/web.js","utf8")
const template=readFileSync("web/template.html","utf8")
const match=src.match(/export\s*\{\s*(\w+)\s+as plan\s*\}/)
if(!match) throw Error("Expected a single named JS export for plan")
const engine=src.replace(match[0],"const plan = "+match[1]+";")
writeFileSync("demo.html",template.replace("/* ENGINE */",()=>engine))
