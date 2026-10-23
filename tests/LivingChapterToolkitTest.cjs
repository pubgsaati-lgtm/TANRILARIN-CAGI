const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const seasonal = require('../toolkit/seasonal.js');
const read = path => JSON.parse(fs.readFileSync(path, 'utf8').replace(/^\uFEFF/, ''));
const source = read('content/living/seasonal.json');
assert.deepEqual(seasonal.validate(source), []);
assert.deepEqual(source, seasonal.defaults);
for (const [key, [min, max]] of Object.entries(seasonal.limits)) {
  for (const bad of [min - 1, max + 1, null, '5', NaN, Infinity]) {
    assert.ok(seasonal.validate({...source, [key]: bad}).length, key);
  }
}
const nodes = new Map();
const document = {getElementById(id) {
  if (!nodes.has(id)) nodes.set(id, {addEventListener(){}, replaceChildren(){}, append(){}});
  return nodes.get(id);
}, createElement(){return {append(){}};}};
const context = vm.createContext({document});
vm.runInContext(fs.readFileSync('toolkit/mystery.js', 'utf8'), context);
context.candidate = read('content/living/mystery.json');
assert.equal(vm.runInContext('validate(candidate)', context), true);
for (const bad of [{}, {night_start: 24}, {ritual_wax: 0}, {knowledge_reward: 1.5}]) {
  context.candidate = Object.keys(bad).length ? {...read('content/living/mystery.json'), ...bad} : bad;
  assert.equal(vm.runInContext('validate(candidate)', context), false);
}
for (const page of ['seasonal', 'mystery', 'funerals']) {
  assert.ok(fs.readFileSync('toolkit/index.html', 'utf8').includes(`${page}.html`));
}
console.log('LivingChapterToolkitTest PASS: shipped settings, invalid imports, editor links');
