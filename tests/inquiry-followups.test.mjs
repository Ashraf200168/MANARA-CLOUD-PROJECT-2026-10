import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import test from 'node:test';
import vm from 'node:vm';

// Exercise the actual route code with an in-memory database; no network or
// production data is involved.
const source = readFileSync(new URL('../supabase/functions/manara-api/index.ts', import.meta.url), 'utf8');
const code = stripTypeScriptTypes(source.slice(source.indexOf('async function inquiryMessages('), source.indexOf('Deno.serve(')));

function harness() {
  const tables = {
    inquiry_topics: [{ id: 1, code: 'AQ', name: 'العقيدة', active: true }],
    inquiries: [], inquiry_followups: [],
  };
  const db = { from(name) {
    let rows = tables[name] || [], filters = [], mutation = null, limit = Infinity, offset = 0;
    const query = {
      select() { return this; },
      eq(key, value) { filters.push(row => row[key] === value); return this; },
      order(key, opts) { rows = [...rows].sort((a,b) => (a[key] - b[key]) * (opts?.ascending === false ? -1 : 1)); return this; },
      limit(value) { limit=value; return this; },
      range(start,end) { offset=start;limit=end-start+1;return this; },
      insert(value) { mutation=value; return this; },
      maybeSingle() { const data=rows.filter(row=>filters.every(fn=>fn(row)))[0]||null; return Promise.resolve({data,error:null}); },
      then(resolve,reject) {
        if(mutation){const row={id:rows.length+1,status:'new',answer:'',...mutation};rows.push(row);return Promise.resolve({data:null,error:null}).then(resolve,reject)}
        return Promise.resolve({data:rows.filter(row=>filters.every(fn=>fn(row))).slice(offset,offset+limit),error:null}).then(resolve,reject);
      },
    };
    return query;
  } };
  const context=vm.createContext({db,URL,Date,Number,String,Boolean,Set,Map,Array,Object,Math,Promise,
    body:async request=>request.body||{}, now:()=>new Date().toISOString(),
    sha256:async value=>`HASH:${value}`,randomToken:()=> 'owner-only-secret',code:()=> 'AQ-M-PUBLIC',
    one:async query=>{const result=await query;if(result.error)throw new Error(result.error.message);if(!result.data)throw new Error('missing');return result.data;},
    fail:(status,message)=>{const error=new Error(message);error.status=status;throw error;},
    jsonResponse:(_request,data,status=200)=>({data,status}),
    requireAdmin:async request=>{if(request.admin!==true){const error=new Error('admin required');error.status=401;throw error;}},
  });
  vm.runInContext(code,context);
  const run=(path,method='GET',body={},token='',admin=false)=>context.route({method,url:`https://example.org${path}`,body,admin,headers:{get(name){return name.toLowerCase()==='x-manara-inquiry-token'?token:'';}}},path.split('?')[0]);
  return {tables,run};
}

test('only the separately-issued private capability can submit or read follow-ups',async()=>{
  const h=harness();
  const created=await h.run('/api/public/inquiries','POST',{topicId:1,gender:'man',question:'سؤال تجريبي'});
  assert.equal(created.status,201);assert.equal(created.data.followupToken,'owner-only-secret');
  assert.equal(h.tables.inquiries[0].followup_token_hash,'HASH:owner-only-secret');
  h.tables.inquiries[0].status='answered';
  const path='/api/public/inquiries/AQ-M-PUBLIC/followups';
  await assert.rejects(()=>h.run(path,'POST',{message:'تعقيب'},'AQ-M-PUBLIC'),e=>e.status===403);
  await assert.rejects(()=>h.run(path,'GET',{},''),e=>e.status===403);
  assert.equal(h.tables.inquiry_followups.length,0);
  const response=await h.run(path,'POST',{message:'تعقيب'},'owner-only-secret');
  assert.equal(response.status,201);assert.equal(response.data.messages[0].message,'تعقيب');
  await assert.rejects(()=>h.run('/api/admin/inquiries/1/followups','POST',{message:'رد'},'',false),e=>e.status===401);
  await h.run('/api/admin/inquiries/1/followups','POST',{message:'رد الشيخ'},'',true);
  const thread=await h.run(path,'GET',{},'owner-only-secret');
  assert.deepEqual(Array.from(thread.data.messages,item=>item.author),['visitor','sheikh']);
});

test('legacy public codes cannot claim ownership and unanswered questions reject replies',async()=>{
  const h=harness();
  h.tables.inquiries.push({id:1,public_code:'OLD',status:'answered',followup_token_hash:null});
  await assert.rejects(()=>h.run('/api/public/inquiries/OLD/followups','GET',{},'OLD'),e=>e.status===403);
  h.tables.inquiries.push({id:2,public_code:'NEW',status:'new',followup_token_hash:'HASH:private'});
  await assert.rejects(()=>h.run('/api/public/inquiries/NEW/followups','POST',{message:'تعقيب'},'private'),e=>e.status===409);
  assert.equal(h.tables.inquiry_followups.length,0);
});

test('private threads are not silently truncated at the database page limit',async()=>{
  const h=harness();
  h.tables.inquiries.push({id:1,public_code:'TEST',status:'answered',followup_token_hash:'HASH:private'});
  for(let id=1;id<=1007;id++)h.tables.inquiry_followups.push({id,inquiry_id:1,author:'visitor',message:`reply ${id}`});
  const result=await h.run('/api/public/inquiries/TEST/followups','GET',{},'private');
  assert.equal(result.data.messages.length,1007);
  assert.equal(result.data.messages.at(-1).message,'reply 1007');
});
