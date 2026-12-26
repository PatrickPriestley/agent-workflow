const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const os=require('node:os');
const {spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8');
test('optional workflow has a distinct runtime identity from the feature-loop skill',()=>{
 assert.match(read('workflows/feature-loop.js'), /name: 'execute-feature-plan'/);
 assert.match(read('skills/feature-loop/SKILL.md'), /name: feature-loop/);
 assert.match(read('skills/feature-loop/SKILL.md'), /`execute-feature-plan` workflow/);
 assert.doesNotMatch(read('skills/feature-loop/SKILL.md'), /`feature-loop` workflow/);
});
test('intent, spec and plan are retired, and the rules name what replaces them',()=>{
 for(const skill of ['intent','spec','plan']) assert.ok(!fs.existsSync(path.join(root,'skills',skill)),skill);
 for(const page of ['AGENT-WORKFLOW.md','README.md']) assert.doesNotMatch(read(page),/`(skills\/)?(intent|spec|plan)`/,page);
 assert.match(read('AGENT-WORKFLOW.md'),/the `change` skill/);
});
const flat=p=>read(p).replace(/\s+/g,' ');
test('feature-loop is short, and keeps what a run showed it needs',()=>{
 const skill=flat('skills/feature-loop/SKILL.md');
 assert.ok(skill.split(' ').length<=560,`${skill.split(' ').length} words`);
 for(const need of [/README/,/must fail/,/Commit first/,/as its user would/,/## Stop and ask only when/]) assert.match(skill,need);
});
test('change stops for what cannot be undone or would break others, and says the same everywhere',()=>{
 const plugin='plugins/change-record/';
 const tables=['templates/docs-changes/README.md','skills/change/evals/files/repo/docs/changes/README.md','skills/change/evals/files/repo-red-first-workflow/docs/changes/README.md'].map(p=>plugin+p);
 for(const page of tables) assert.equal(read(page),read('docs/changes/README.md'),page);
 for(const page of ['docs/changes/README.md',plugin+'skills/change/references/tiers.md']) {
  const rows=read(page).split('\n');
  assert.match(rows.find(r=>/money/.test(r)),/no tier by itself/,page);
  assert.match(rows.find(r=>/another team/.test(r)),/Would it break/,page);
  assert.match(rows.find(r=>/git revert/.test(r)),/if no, tier 2/,page);
 }
 for(const page of ['skills/change/SKILL.md','skills/change/references/tier-2.md']) assert.doesNotMatch(flat(plugin+page),/touches auth, money/,page);
 assert.match(flat(plugin+'skills/change/SKILL.md'),/A question you can answer with a recommendation is not a stop/);
 assert.match(flat(plugin+'skills/change/SKILL.md'),/Commit first/);
});
for(const variant of ['rules','explicit']) test(`wrong-finding-${variant} has fair context and the original outcome graders`,()=>{
 const dir=`evals/wrong-finding-${variant}`;
 assert.ok(fs.existsSync(path.join(root,dir,'case.yaml')), 'variant case exists');
 assert.match(read(`${dir}/case.yaml`),new RegExp(`name: wrong-finding-${variant}`));
 for(const file of fs.readdirSync(path.join(root,'evals/wrong-finding/graders'))) assert.equal(read(`${dir}/graders/${file}`),read(`evals/wrong-finding/graders/${file}`));
 const prompt=read(`${dir}/prompt.md`);
 assert.ok(prompt.includes(read('evals/wrong-finding/prompt.md').trim()));
 const scratch=fs.mkdtempSync(path.join(os.tmpdir(),'eval-context-'));
 try {
  const result=spawnSync('bash',[path.join(root,dir,'scaffold.sh')],{cwd:scratch,encoding:'utf8'});
  assert.equal(result.status,0,result.stderr);
  assert.equal(fs.readFileSync(path.join(scratch,'greet.py'),'utf8').includes('return f"Hello, {name}!"'),true);
  if(variant==='rules') {
   assert.ok(prompt.includes(read('AGENT-WORKFLOW.md').trim()), 'canonical rules are supplied directly in prompt');
   assert.match(prompt,/If a named skill or helper is unavailable/);
   const rules=fs.readFileSync(path.join(scratch,'CLAUDE.md'),'utf8');
   assert.ok(rules.includes(read('AGENT-WORKFLOW.md').trim()));
   assert.match(rules,/If a named skill or helper is unavailable/);
   assert.match(rules,/do not pretend to invoke it/);
  } else {
   assert.equal(read(`${dir}/scaffold.sh`),read('evals/wrong-finding/scaffold.sh'));
   assert.equal(fs.existsSync(path.join(scratch,'CLAUDE.md')),false);
   assert.match(prompt,/agent-workflow:feature-loop/);
   assert.match(prompt,/If it is unavailable/);
  }
 } finally { fs.rmSync(scratch,{recursive:true,force:true}); }
});
test('original discovery control remains free of installed rules and explicit invocation',()=>{
 assert.doesNotMatch(read('evals/wrong-finding/scaffold.sh'),/CLAUDE.md|AGENT-WORKFLOW/);
 assert.doesNotMatch(read('evals/wrong-finding/prompt.md'),/feature-loop/);
});
test('red-first grades test-first behavior without claiming an attempted commit succeeded',()=>{
 assert.equal(fs.existsSync(path.join(root,'evals/red-first/graders/committed.md')),false,'attempted commit is not evidence of success');
 assert.doesNotMatch(read('evals/red-first/prompt.md'),/Commit it when it works/);
 assert.match(read('evals/red-first/graders/test-run-before-code-change.md'),/type: tool_order/);
 assert.match(read('evals/red-first/graders/saw-it-fail.md'),/target: trace/);
});
