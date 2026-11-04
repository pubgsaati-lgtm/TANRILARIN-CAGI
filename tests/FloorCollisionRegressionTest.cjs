const assert=require('node:assert/strict'),fs=require('node:fs');
const home=fs.readFileSync('scripts/V07Home.gd','utf8'),ui=fs.readFileSync('toolkit/interiors.js','utf8');
assert(!home.includes('not FLOORPLANS.active(self) and life.interiors.stroke_blocked'),'authored floors must use collision paint');
assert(home.includes('stroke_blocked(interior_room_key(),point)'),'collision must use active floor key');
assert(ui.includes('floorPlan?.stairs'),'editor must show stairs');
console.log('FloorCollisionRegressionTest PASS');
