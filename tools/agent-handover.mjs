// Draft only. Fill the omissions and redact before posting. No automatic publication.
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
const git=(...args)=>execFileSync('git',['--no-optional-locks',...args],{encoding:'utf8'}).trim();
const s=process.env.ATHLE_SESSION_FILE?JSON.parse(readFileSync(process.env.ATHLE_SESSION_FILE,'utf8')):{};
const fields={
  'Task ID':s.task, Objective:null, 'Responsible human':s.human, 'Assigned agent':s.agent,
  'Session ID':s.id, 'Last updated UTC':new Date().toISOString(),
  'Base commit':null,'Current commit':git('rev-parse','HEAD'),'Current branch':git('branch','--show-current'),
  'Checkout identity':s.checkout,'Recoverable checkpoint':'[verify remote SHA and link]',
  'Completed work':null,'Current implementation':null,'Remaining work':null,'Important files':null,
  'Relevant architecture':null,'Approved decisions':null,
  'Local changes not yet pushed':(git('status','--porcelain')?'Dirty':'Clean')+' [compare commits with remote]',
  'Tests executed':null,'Actual test results':null,'Known failures':null,Dependencies:null,
  'Open questions':null,Blockers:null,'CI status':null,'Content release':null,'TestFlight status':null,
  'Backend deployment status':null,'Exact next step':null
};
for(const [k,v] of Object.entries(fields)) console.log('- '+k+': '+(v||'[fill]'));
