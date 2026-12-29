const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const os=require('node:os');
const {spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8');
test('intent, spec and plan are retired, and the rules name what replaces them',()=>{
 for(const skill of ['intent','spec','plan']) assert.ok(!fs.existsSync(path.join(root,'skills',skill)),skill);
 for(const page of ['AGENT-WORKFLOW.md','README.md']) assert.doesNotMatch(read(page),/`(skills\/)?(intent|spec|plan)`/,page);
 assert.match(read('AGENT-WORKFLOW.md'),/the `change` skill/);
});
const flat=p=>read(p).replace(/\s+/g,' ');
test('everyday work loads no skill: feature-loop is retired, and the rules stand alone',()=>{
 for(const gone of ['skills/feature-loop','workflows/feature-loop.js']) assert.ok(!fs.existsSync(path.join(root,gone)),gone);
 for(const page of ['AGENT-WORKFLOW.md','README.md','bin/pr-size']) assert.doesNotMatch(read(page),/`(skills\/)?feature-loop`|see feature-loop/,page);
 const rules=flat('AGENT-WORKFLOW.md');
 assert.ok(rules.split(' ').length<=540,`${rules.split(' ').length} words`);
 for(const need of [/README/,/verified against the real system/,/fail on an assertion/,/money, security or data/,/Commit first/,/Ask first/,/Conventional Commits/]) assert.match(rules,need);
});
test('a behaviour change is reviewed by another model family before it is pushed, pull request or not',()=>{
 const rules=flat('AGENT-WORKFLOW.md');
 const rule=(rules.match(/\d+\. \*\*Review before the push\.\*\*.*?(?= \d+\. \*\*)/)||[''])[0];
 for(const need of [/^5\. /,/is not pushed or deployed/,/until a model family/,/run `agent-review code` first/,/stop and say so/,/model family other than the author's/,/`agent-review code`/,/pull request or not/,/end marker/,/local model/,/Findings are claims/,/[Nn]ame the reviewer/]) assert.match(rule,need);
 assert.ok(rule.split(' ').length<=70,`${rule.split(' ').length} words`);
 for(const need of [/4\. \*\*Break the guards/,/6\. \*\*Ask first\*\*/,/7\. \*\*Commits\*\*/]) assert.match(rules,need);
 assert.doesNotMatch(flat('README.md'),/an optional review/);
 const change=flat('plugins/change-record/skills/change/SKILL.md');
 assert.doesNotMatch(change,/If a review runs there/);
 assert.match(change,/Before the push.*`agent-review code/);
 assert.match(flat('plugins/change-record/skills/change/references/review-findings.md'),/before the push.*working rule 5/);
 assert.match(read('.pr_agent.toml'),/AGENT-WORKFLOW\.md rule 6/);
});
test('the chain is three linked files, written by the skills a developer already has',()=>{
 const rules=flat('AGENT-WORKFLOW.md');
 for(const need of [/## The chain: intent, spec, plan/,/docs\/intent\//,/docs\/specs\//,/docs\/plans\//,/`Intent: <path>`/,/`Spec: <path>`/,/`Plan: <path>`/,/skills you already use/,/before any code/]) assert.match(rules,need);
 assert.ok(!fs.existsSync(path.join(root,'skills/intent'))&&!fs.existsSync(path.join(root,'skills/spec')),'no skill of this repository writes them');
 const readme=flat('README.md');
 for(const need of [/## The chain: intent, spec, plan/,/the-ai-native-sdlc-playbook/,/`brainstorming`/,/`writing-plans`/,/pstack/,/[Pp]lan mode/,/`change` skill/]) assert.match(readme,need);
 assert.equal(JSON.parse(read('.claude/settings.json')).plansDirectory,'docs/plans');
});
test('change is for risky work, and says so where an agent chooses a skill',()=>{
 const head=read('plugins/change-record/skills/change/SKILL.md').split('---')[1];
 assert.doesNotMatch(head,/any change|"quick"/);
 for(const need of [/cannot be undone/,/another team/,/more than one pull request/,/Not for everyday changes/]) assert.match(head.replace(/\s+/g,' '),need);
 for(const page of ['docs/changes/README.md','plugins/change-record/skills/change/references/tiers.md']) assert.match(flat(page),/`Tier: 1`/,page);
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
for(const variant of ['rules']) test(`wrong-finding-${variant} has fair context and the original outcome graders`,()=>{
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
  assert.ok(prompt.includes(read('AGENT-WORKFLOW.md').trim()), 'canonical rules are supplied directly in prompt');
  assert.match(prompt,/If a named skill or helper is unavailable/);
  const rules=fs.readFileSync(path.join(scratch,'CLAUDE.md'),'utf8');
  assert.ok(rules.includes(read('AGENT-WORKFLOW.md').trim()));
  assert.match(rules,/If a named skill or helper is unavailable/);
  assert.match(rules,/do not pretend to invoke it/);
 } finally { fs.rmSync(scratch,{recursive:true,force:true}); }
});
test('original discovery control remains free of installed rules and explicit invocation',()=>{
 assert.doesNotMatch(read('evals/wrong-finding/scaffold.sh'),/CLAUDE.md|AGENT-WORKFLOW/);
});

test('a verifier subagent checks finished work in a fresh context, and cannot change it',()=>{
 const v=read('.claude/agents/verifier.md'); const m=v.match(/^---\n([\s\S]*?)\n---\n([\s\S]+)$/); assert.ok(m,'frontmatter, then a prompt');
 const meta=Object.fromEntries(m[1].split('\n').map(l=>[l.slice(0,l.indexOf(':')),l.slice(l.indexOf(':')+1).trim()]));
 assert.equal(meta.name,'verifier'); assert.match(meta.description,/before .* (is|are) (called|reported) done/);
 assert.equal(meta.tools,'Read, Grep, Glob, Bash','it reads and runs; it has no tool that edits');
 for(const need of [/the plan/,/two nearest/,/[Rr]eport/,/[Dd]o not fix/,/fresh/]) assert.match(m[2],need);
});
test('CLAUDE.md is a day-one page: under a page, the commands with what a healthy run prints, and no second copy of the rules',()=>{
 const c=read('CLAUDE.md'); const words=c.split(/\s+/).length;
 assert.ok(words>80&&words<=350,`${words} words`);
 for(const need of [/AGENT-WORKFLOW\.md/,/passed=\d* ?N? failed=0|passed=N failed=0/,/# fail 0/,/bin\/docs-index/,/record-check: ok/,/verifier/,/twice/]) assert.match(c,need);
 for(const cmd of ['bin/docs-index','bin/pr-size','plugins/change-record/bin/record-check','bin/agent-guard']) { assert.ok(c.includes(cmd),cmd); assert.ok(fs.existsSync(path.join(root,cmd)),cmd+' exists'); }
 assert.ok(!/Red before green\.|Probe before you assert\./.test(c),'the rules live in AGENT-WORKFLOW.md alone');
});
