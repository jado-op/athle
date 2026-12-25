import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, writeFileSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync, execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { advise } from './agent-start.mjs';

const lock=fileURLToPath(new URL('work-lock.mjs',import.meta.url));
const state={originOK:true,branch:'master',local:'a',remote:'a',lock:'- status: free',tasks:[
  {number:7,agent:'Codex',human:'Dominik',status:'In progress',blockers:'None'}]};
for(const [label,patch,expected] of [
  ['clean',{},/Candidate #7/],['stale',{remote:'b'},/compare/],
  ['task branch while master is locked',{branch:'claude/x',dirty:true,lock:'- status: in-use'},/continue your assignment/],
  ['task branch, wrong origin',{branch:'claude/x',originOK:false},/STOP/],['other branch',{branch:'x'},/STOP/],
  ['interrupted',{dirty:true},/preserve/],['another holder',{lock:'- status: in-use'},/occupied/],
  ['no assignment',{tasks:[]},/no unique/],['approval pending',{tasks:[{...state.tasks[0],blockers:'Approval required'}]},/blockers/],
  ['incompatible assignments',{tasks:state.tasks.concat(state.tasks)},/no unique/],
  ['read-only review',{lock:'- status: in-use',tasks:[{...state.tasks[0],status:'In review'}]},/Read-only/]
]) test('cold start: '+label,()=>assert.match(advise({...state,...patch},'codex','dominik'),expected));

test('real git, disposable bare origin, simulated issue authority',async t=>{
  const dir=mkdtempSync(join(tmpdir(),'athle-test-'));
  t.after(()=>rmSync(dir,{recursive:true,force:true}));
  const bare=join(dir,'origin.git'),a=join(dir,'a'),b=join(dir,'b'),w=join(dir,'w');
  const env={PATH:dir+':'+process.env.PATH,HOME:dir,TMPDIR:dir,GIT_CONFIG_NOSYSTEM:'1',
    GIT_AUTHOR_NAME:'Fixture',GIT_AUTHOR_EMAIL:'test@example.invalid',GIT_COMMITTER_NAME:'Fixture',GIT_COMMITTER_EMAIL:'test@example.invalid'};
  const run=(cwd,bin,args,extra={},fail=false)=>{
    const r=spawnSync(bin,args,{cwd,env:{...env,...extra},encoding:'utf8'});
    assert.equal(r.status===0,!fail,JSON.stringify([args,r.stdout,r.stderr]));
    return (r.stdout+r.stderr).trim();
  };
  const git=(cwd,...args)=>run(cwd,'git',args);
  const session=cwd=>({ATHLE_SESSION_FILE:run(cwd,process.execPath,[lock,'session','codex','dominik','7'])});
  const op=(cwd,s,...args)=>run(cwd,process.execPath,[lock,...args],s);
  const deny=(cwd,s,...args)=>run(cwd,process.execPath,[lock,...args],s,true);
  const head=()=>git(bare,'rev-parse','master');
  const sync=cwd=>git(cwd,'pull','--ff-only','origin','master');
  function commit(cwd,file,text){
    writeFileSync(join(cwd,file),text);git(cwd,'add',file);git(cwd,'commit','-qm','fixture');
  }
  writeFileSync(join(dir,'gh'),`#!/usr/bin/env node
const approval=process.argv[3].includes('/comments/');
console.log(JSON.stringify(approval?
 {issue_url:'https://api.github.com/repos/jado-op/athle/issues/7',user:{id:41},body:'Approve reassignment '+process.env.BASE+' to dominik/codex #7'}:
 {state:'open',body:'Human: Dominik\\nAgent: '+(process.env.SWITCH||'Codex')+'\\nStatus: In progress'}));
`,{mode:0o755});
  git(dir,'init','-q','--bare','-b','master',bare);
  git(dir,'clone','-q',bare,a);
  commit(a,'WORK-LOCK.md','- status: free\n');
  git(a,'push','-q','origin','master');
  git(dir,'clone','-q',bare,b);
  git(a,'worktree','add','-q','--detach',w,'HEAD');
  const x=session(a),y=session(a),z=session(b),other=session(w);
  await t.test('session IDs distinct within a clone and across worktrees',()=>{
    const sessions=[x,y,z,other].map(s=>JSON.parse(readFileSync(s.ATHLE_SESSION_FILE)));
    assert.equal(new Set(sessions.map(s=>s.id)).size,4);
    assert.notEqual(sessions[0].checkout,sessions[3].checkout);
    deny(w,x,'take');
  });
  const race=await Promise.allSettled([[a,x],[b,z]].map(([cwd,s])=>promisify(execFile)(process.execPath,[lock,'take'],{cwd,env:{...env,...s}})));
  await t.test('concurrent acquisition in independent clones: exactly one winner',()=>{
    assert.equal(race.filter(r=>r.status==='fulfilled').length,1,JSON.stringify(race));
  });
  const [one,two,first]=race[0].status==='fulfilled'?[a,b,x]:[b,a,z];
  const second=session(two),alien=session(one);
  await t.test('unauthorized release, renewal and same-clone takeover fail',()=>{
    deny(one,alien,'release');deny(one,alien,'renew');deny(one,alien,'take');deny(two,first,'release');
    op(one,first,'verify');
  });
  await t.test('renewal keeps acquisition and dirty work',()=>{
    const before=git(bare,'show','master:WORK-LOCK.md').match(/acquisition: (.+)/)[1];
    writeFileSync(join(one,'progress'),'local');
    op(one,first,'renew');
    assert.equal(readFileSync(join(one,'progress'),'utf8'),'local');
    assert.ok(git(bare,'show','master:WORK-LOCK.md').includes(before));
    sync(one);
  });
  const checkpoint=head();
  commit(one,'progress','recoverable');
  await t.test('issue ownership change blocks integration',()=>{
    deny(one,{...first,SWITCH:'Claude'},'integrate',checkpoint);
    assert.equal(head(),checkpoint);
  });
  await t.test('verified checkpoint is recoverable in a second clone',()=>{
    op(one,first,'integrate',checkpoint);sync(two);
    assert.equal(readFileSync(join(two,'progress'),'utf8'),'recoverable');
  });
  await t.test('race after advertisement: a competing push in pre-push rejects the original update',()=>{
    const old=head();
    commit(one,'racing','original');
    commit(two,'other','winner');
    const hook=join(one,'.git/hooks/pre-push');
    writeFileSync(hook,'#!/bin/sh\nunset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX\ngit -C "' + two + '" push origin master\n',{mode:0o755});
    deny(one,first,'integrate',old);
    rmSync(hook);
    assert.equal(head(),git(two,'rev-parse','HEAD'));
    assert.equal(readFileSync(join(one,'racing'),'utf8'),'original');
    git(one,'pull','--rebase','origin','master');
  });
  const expected=head();
  commit(one,'pending','preserve me');
  await t.test('unexpected remote movement stops the reviewed push',()=>{
    commit(two,'unrelated','movement');git(two,'push','origin','master');
    deny(one,first,'integrate',expected);
    assert.equal(readFileSync(join(one,'pending'),'utf8'),'preserve me');
  });
  await t.test('expired authority cannot renew, integrate or be taken by elapsed time',()=>{
    const current=readFileSync(join(two,'WORK-LOCK.md'),'utf8');
    commit(two,'WORK-LOCK.md',current.replace(/since: .+/,'since: 2000-01-01T00:00:00Z'));
    git(two,'push','origin','master');
    git(one,'pull','--rebase','origin','master');
    deny(one,first,'renew');deny(one,first,'integrate',head());deny(two,second,'take');
  });
  await t.test('only explicit owner reassignment works, former session stays fenced after rebase',()=>{
    const base=head();
    deny(two,{...second,BASE:base,ATHLE_VERIFIED_OWNER_ID:'42'},'reassign',base,'#7-comment-1');
    op(two,{...second,BASE:base,ATHLE_VERIFIED_OWNER_ID:'41'},'reassign',base,'#7-comment-1');
    git(one,'pull','--rebase','origin','master');
    deny(one,first,'integrate',head());deny(one,first,'release');
    assert.equal(readFileSync(join(one,'pending'),'utf8'),'preserve me');
    op(two,second,'verify');op(two,second,'release');
    assert.match(op(two,second,'status'),/status: free/);
  });
});
