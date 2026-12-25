// Exercise the actual JS compiled by MoonBit and the offline artifact shipped
// to users. No browser, account or network is needed for these checks.
import {readFileSync} from "node:fs"
import assert from "node:assert/strict"
const html=readFileSync("demo.html","utf8")
assert.ok(!/<script[^>]+src=|https?:\/\//i.test(html))
const js=readFileSync("_build/js/release/build/web/web.js","utf8")
const {plan,collective,importTimes,toCalendar}=await import("data:text/javascript;base64,"+Buffer.from(js).toString("base64"))
assert.equal(plan(840,1020,60,"860-900,900-925,990-1020",0,0),"65|925-930")
assert.equal(plan(840,1020,60,"860-900,900-925,990-1020",0,6),"59")
assert.equal(importTimes("9:20至10:00\n14：00–15：30"),"560-600,840-930")
assert.equal(importTimes("9:30–11:00\n12:30-11:55"),"error 2")
const trio=".\n17:30–18:00\n17:00–17:30"
assert.equal(collective(1020,1080,60,trio,2,false,1055),"none")
assert.equal(collective(1020,1080,30,trio,2,false,1055),"1050|1020-1020,1,2|1050-1050,1,3")
assert.equal(collective(1020,1080,30,".\n17:00-17:30",2,true,0),"week|1050-1050,1,2")
assert.equal(collective(1020,1080,30,".\nabc",2,false,1055),"error 2")
assert.equal(collective(1020,1080,30,".",2,false,1055),"size")
const cal=toCalendar("2028-02-29",1380,60,"读书","test@campus-slots.local","20280228T124500Z")
assert.ok(cal.includes("DTEND:20280301T000000\r\n"))
assert.equal(toCalendar("2027-02-29",1380,60,"读书","test@campus-slots.local","20270228T124500Z"),"")
console.log("Browser bridge checks passed.")
