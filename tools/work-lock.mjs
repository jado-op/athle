// Cooperative fencing. GitHub still accepts a raw push from a writer on unprotected master.
import { execFileSync } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { mkdtempSync, readFileSync, writeFileSync, rmSync, realpathSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';

const [command = 'status', arg, human, task] = process.argv.slice(2);
const file = 'WORK-LOCK.md';
const ref = 'refs/heads/master';
const repo = 'jado-op/athle';
const ttl = 3 * 3600 * 1000;
const digest = text => createHash('sha256').update(text).digest('hex');
const requireThat = (condition, why) => { if (!condition) throw Error(why); };
function run(bin, args, options = {}) {
  return execFileSync(bin, args, { encoding: 'utf8', stdio: ['pipe','pipe','pipe'], ...options }).trim();
}
const git = (...args) => run('git', args);
const gh = (...args) => run('gh', args);
const checkout = () => digest(realpathSync(git('rev-parse','--show-toplevel'))).slice(0,16);
const clean = () => !git('--no-optional-locks','status','--porcelain');
const fields = text => Object.fromEntries([...text.matchAll(/^- ([\w-]+): (.+)$/gm)].map(m=>[m[1],m[2]]));
const expired = lock => !(Date.parse(lock.since) + ttl > Date.now());
const isAthle = url => /^(https:\/\/github\.com\/|git@github\.com:|ssh:\/\/git@github\.com\/)jado-op\/athle(\.git)?$/.test(url);

function session() {
  requireThat(/^(codex|claude)$/.test(arg) && /^[a-z][a-z0-9-]{0,30}$/.test(human) && /^[1-9]\d*$/.test(task),
    'Usage: work-lock.sh session codex|claude human issue-number');
  const path = join(mkdtempSync(join(tmpdir(),'athle-session-')), 'session.json');
  const record = { agent:arg, human, task, id:randomUUID(), checkout:checkout() };
  writeFileSync(path, JSON.stringify(record), {mode:0o600,flag:'wx'});
  console.log(path);
}
function assignment(s) {
  requireThat(/^[1-9]\d*$/.test(s.task),'Invalid task');
  const issue = JSON.parse(gh('api', 'repos/'+repo+'/issues/'+s.task));
  const field = key => issue.body.split('\n').filter(line=>line.startsWith(key+':')).map(line=>line.slice(key.length+1).trim().toLowerCase());
  for (const [k,v] of [['Agent',s.agent],['Human',s.human],['Status','in progress']]) {
    const values = field(k);
    requireThat(values.length===1 && values[0]===v, 'Check assignment: '+k+' mismatch on #'+s.task);
  }
  requireThat(issue.state==='open' && !issue.pull_request, 'Issue must be open');
  return digest(issue.body);
}
// Use a private index so lock commits never stage or include local changes.
function lockCommit(base, body, message) {
  const dir = mkdtempSync(join(tmpdir(),'athle-index-'));
  try {
    const call = (args,input) => run('git',args,{input,env:{...process.env,GIT_INDEX_FILE:join(dir,'index')}});
    call(['read-tree',base]);
    const blob = call(['hash-object','-w','--stdin'],body);
    call(['update-index','--add','--cacheinfo','100644,'+blob+','+file]);
    return git('commit-tree',call(['write-tree']),'-p',base,'-m','work-lock: '+message+' [skip ci]');
  } finally { rmSync(dir,{recursive:true,force:true}); }
}
function main() {
  if (command==='session') return session();
  const url = git('remote','get-url','origin');
  // Local bare remotes are supported for the offline test suite only.
  const local = url.startsWith('/') && git('--git-dir='+url,'rev-parse','--is-bare-repository')==='true';
  requireThat((isAthle(url)||local) && git('remote','get-url','--push','--all','origin')===url, 'Check origin and push URL');
  if (command==='status') {
    const text = local ? git('--git-dir='+url,'show',ref+':'+file) :
      Buffer.from(gh('api','repos/'+repo+'/contents/'+file+'?ref=master','--jq','.content'),'base64').toString();
    const lock=fields(text);
    requireThat(['free','in-use'].includes(lock.status),'Unknown lock state');
    console.log(text.trim());
    if(lock.status==='in-use') console.log(expired(lock)?'Stale: stop and confirm with Jacob.':'Reserved. Verify session before editing.');
    return;
  }
  requireThat(['take','renew','verify','release','integrate','reassign'].includes(command),'Unknown command. Read docs/ENGINEERING-WORKFLOW.md');
  requireThat(git('symbolic-ref','HEAD')===ref,'Expected master');
  const path = process.env.ATHLE_SESSION_FILE;
  requireThat(path,'Set ATHLE_SESSION_FILE for this session only');
  const s = JSON.parse(readFileSync(path,'utf8'));
  requireThat(s.checkout===checkout(),'Wrong checkout');
  const save = () => writeFileSync(path,JSON.stringify(s),{mode:0o600});
  git('fetch','--no-tags','origin',ref+':refs/remotes/origin/master');
  const base = git('rev-parse','refs/remotes/origin/master');
  const lock = fields(git('show',base+':'+file));
  const owner = s.agent+'-'+s.id;
  const acquiring = command==='take'||command==='reassign';
  const releasing = command==='release';
  if(acquiring) {
    requireThat(!s.nonce,'Existing session acquisition. Verify remote before recovering.');
    if(command==='take') requireThat(lock.status==='free','Busy or invalid. Never reclaim on time alone.');
    else {
      requireThat(lock.status==='in-use' && arg===base && /^#\d+-comment-\d+$/.test(human||''),
        'Reassignment requires expected full remote SHA and Jacob approval reference #N-comment-ID');
      const [number,id] = human.slice(1).split('-comment-');
      const approval=JSON.parse(gh('api','repos/'+repo+'/issues/comments/'+id));
      requireThat(approval.issue_url==='https://api.github.com/repos/'+repo+'/issues/'+number && String(approval.user.id)===process.env.ATHLE_VERIFIED_OWNER_ID &&
        approval.body.trim()==='Approve reassignment '+base+' to '+s.human+'/'+s.agent+' #'+s.task,
        'Missing matching Jacob approval. No takeover.');
    }
    requireThat(clean() && git('rev-parse','HEAD')===base,'Start from clean current remote master');
    s.assignment=assignment(s);
    s.nonce=randomUUID();
    save(); // Preserve acquisition even if the connection drops after the remote accepted it.
  } else {
    requireThat(s.nonce && lock.status==='in-use' && lock.by===owner && lock.acquisition===digest(s.nonce)
      && lock.task==='#'+s.task && lock.human===s.human && lock.checkout===s.checkout && lock.assignment===s.assignment,
      'Ownership lost. Preserve local work and stop.');
    if(!releasing) {
      requireThat(!expired(lock),'Expired. Reconfirm ownership and acquire fresh authority.');
      requireThat(assignment(s)===s.assignment,'Issue changed. Stop and reconcile the specification or assignment.');
    }
    if(command==='verify') return console.log('Owned #'+s.task+' at '+base);
  }
  const integrating=command==='integrate';
  let target;
  if(integrating) {
    requireThat(arg===base && clean(),'Remote moved or checkout dirty. Inspect and revalidate.');
    target=git('rev-parse','HEAD');
    requireThat(target!==base && git('merge-base',base,target)===base,'Expected a fast-forward from the reviewed base');
    requireThat(!git('rev-list','--merges',base+'..'+target) && !git('rev-list',base+'..'+target,'--',file),'Merge or lock edit in range');
    requireThat(!expired(lock),'Lease expired');
  } else {
    const now = new Date().toISOString();
    const value = releasing ? {status:'free',since:now} : {
      status:'in-use', by:owner, human:s.human, task:'#'+s.task, since:now,
      checkout:s.checkout, acquisition:digest(s.nonce), assignment:s.assignment,
      ...(command==='reassign'?{approval:human}:lock.approval&&!acquiring?{approval:lock.approval}:{})
    };
    const body='# Work lock\n\nSee docs/ENGINEERING-WORKFLOW.md. Remote master is authoritative.\n\n'+
      Object.entries(value).map(([k,v])=>'- '+k+': '+v).join('\n')+'\n';
    target=lockCommit(base,body,command+' #'+s.task);
  }
  // A single ordinary fast-forward, pinned to a specific local object. Any
  // intervening forward push diverges from this chain. No force or retry.
  requireThat(git('ls-remote','--exit-code','origin',ref).split(/\s/)[0]===base,'Remote moved. Revalidate.');
  if (integrating) {
    requireThat(assignment(s)===s.assignment && !expired(lock),'Assignment changed or expired before push');
    requireThat(git('rev-parse','HEAD')===target && clean(),'Local state changed during validation');
  }
  git('push','origin',target+':'+ref);
  if(releasing) { delete s.nonce; save(); }
  console.log(command+' #'+s.task+' '+target);
  if(!integrating && clean() && git('rev-parse','HEAD')===base) git('merge','--ff-only',target);
}
try { main(); } catch (e) {
  console.error(e.status!=null?'Git or GitHub operation failed. Inspect remote state before retrying.':e.message);
  process.exitCode=1;
}
