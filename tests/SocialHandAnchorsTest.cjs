const assert=require('node:assert/strict'),m=require('../toolkit/action-studio-model.js');
assert.equal(typeof m.handAnchors,'function');
const clip={anchors:Array.from({length:8},()=>[{right_hand:[60,70],left_hand:[75,70]},{right_hand:[64,65],left_hand:[72,70]}])};
const result=m.handAnchors(clip,'right');assert.equal(Object.keys(result).length,8);assert.deepEqual(result[7][1],[64,65]);
result[0][0][0]=0;assert.equal(clip.anchors[0][0].right_hand[0],60);
assert.deepEqual(m.handAnchors({},'left'),{});
assert.deepEqual(m.handAnchors({anchors:[[{right_hand:[Infinity,3]}]]},'right'),{});
console.log('SocialHandAnchorsTest PASS');
