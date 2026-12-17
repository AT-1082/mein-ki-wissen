import {SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY} from './config.js';
export const configured=Boolean(SUPABASE_URL&&SUPABASE_PUBLISHABLE_KEY);
let client=null;
export async function db(){if(!configured)throw Error('Supabase ist noch nicht eingerichtet. Siehe README.');if(!client){const {createClient}=await import('https://<scrubbed-url-domain>/npm/@supabase/supabase-js@2/+esm');client=createClient(SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY,{auth:{persistSession:true,autoRefreshToken:true}})}return client}
export async function query(table,method='select',payload=null,filters=[]){const c=await db();let q=c.from(table);if(method==='select')q=q.select(payload||'*');if(method==='insert')q=q.insert(payload).select();if(method==='update')q=q.update(payload).select();if(method==='delete')q=q.delete().select();for(const [op,k,v] of filters)q=q[op](k,v);const {data,error}=await q;if(error)throw error;return data}
