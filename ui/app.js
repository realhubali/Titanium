const $ = (id) => document.getElementById(id);
let logs = [];
let settings = { emergencyKey: 'F12' };
let running = false;
const totals = { shop: 0, stamina: 0, money: 0, trainer: 0 };
const money = (n) => '$' + Number(n || 0).toLocaleString('en-US');
const dateTime = (iso) => { const d = new Date(iso); return d.toLocaleDateString() + ' ' + d.toLocaleTimeString([], {hour:'2-digit',minute:'2-digit',second:'2-digit'}); };
const timeOnly = (iso) => new Date(iso).toLocaleTimeString([], {hour:'2-digit',minute:'2-digit',second:'2-digit'});
function calculateTotals() {
  totals.shop = logs.filter(x => x.type === 'shop' && x.status === 'Success').reduce((n,x)=>n+Number(x.quantity||0),0);
  totals.stamina = logs.filter(x => x.type === 'family' && x.status === 'Success').reduce((n,x)=>n+Number(x.amount||0),0);
  totals.money = logs.filter(x => x.type === 'bank' && x.status === 'Success').reduce((n,x)=>n+Number(x.amount||0),0);
  totals.trainer = logs.filter(x => x.type === 'trainer' && x.status === 'Success').length;
  $('shop-total').textContent=$('log-shop-total').textContent=totals.shop.toLocaleString();
  $('stamina-total').textContent=$('log-stamina-total').textContent=totals.stamina.toLocaleString();
  $('money-total').textContent=$('log-money-total').textContent=money(totals.money);
  $('trainer-total').textContent=$('log-trainer-total').textContent=totals.trainer.toLocaleString();
}
function renderLogs() {
  calculateTotals();
  $('event-count').textContent = `${logs.length} event${logs.length===1?'':'s'}`;
  const rows = logs.map(x => `<tr><td>${dateTime(x.timestamp)}</td><td>${escapeHtml(x.module)}</td><td>${escapeHtml(x.event)}</td><td>${escapeHtml(x.details)}</td><td><span class="event-status ${x.status==='Success'?'success':'warning'}">${escapeHtml(x.status)}</span></td></tr>`).join('');
  $('logs-body').innerHTML = rows || '<tr class="empty-row"><td colspan="5">No events recorded yet.</td></tr>';
  const recent = logs.slice(0,5).map(x => `<tr><td>${timeOnly(x.timestamp)}</td><td>${escapeHtml(x.module)}</td><td>${escapeHtml(x.event)}</td><td>${escapeHtml(x.details)}</td></tr>`).join('');
  $('recent-body').innerHTML = recent || '<tr class="empty-row"><td colspan="4">No activity yet. Your events will appear here.</td></tr>';
}
function escapeHtml(value='') { return String(value).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])); }
async function addLog(module,event,details,status='Success',extra={}) {
  const saved = await window.titanium.addLog({module,event,details,status,...extra});
  logs.unshift(saved); renderLogs();
}
function showPage(name) {
  document.querySelectorAll('.page').forEach(p=>p.classList.toggle('active',p.id===`page-${name}`));
  document.querySelectorAll('.nav-item').forEach(b=>b.classList.toggle('active',b.dataset.page===name));
}
document.querySelectorAll('.nav-item').forEach(b=>b.addEventListener('click',()=>showPage(b.dataset.page)));
document.querySelectorAll('[data-goto]').forEach(b=>b.addEventListener('click',()=>showPage(b.dataset.goto)));
$('start-button').addEventListener('click', async()=>{
  if(running) return; running=true; $('status-text').textContent='PREVIEW'; $('status-dot').parentElement.classList.add('running'); $('session-title').textContent='Preview running'; $('session-next').textContent='Automation connection not configured';
  await addLog('System','Preview started','Dashboard preview started; game automation is not connected.','Info');
});
$('stop-button').addEventListener('click', async()=>{
  if(!running) return; running=false; $('status-text').textContent='STOPPED'; $('status-dot').parentElement.classList.remove('running'); $('session-title').textContent='Not running'; $('session-next').textContent='UI preview — automation not connected';
  await addLog('System','Preview stopped','Preview session stopped.','Info');
});
const switchNames={autoShop:'Auto Shop',bankDeposit:'Bank Deposit',familyStamina:'Family Stamina',animalTrainer:'Animal Trainer'};
Object.entries(switchNames).forEach(([id,name])=>$(id).addEventListener('change',e=>addLog(name,e.target.checked?'Enabled':'Disabled',`${name} ${e.target.checked?'enabled':'disabled'} in the interface.`,'Info')));
$('capture-key').addEventListener('click',()=>{const input=$('emergency-key');input.value='Press a key…';input.focus();const handler=e=>{e.preventDefault();const key=e.key===' ' ? 'Space' : e.key.length===1 ? e.key.toUpperCase() : e.key;if(['Control','Shift','Alt','Meta'].includes(key))return;input.value=(e.ctrlKey?'Ctrl+':'')+(e.altKey?'Alt+':'')+(e.shiftKey?'Shift+':'')+key;window.removeEventListener('keydown',handler,true);};window.addEventListener('keydown',handler,true);});
$('save-settings').addEventListener('click',async()=>{settings.emergencyKey=$('emergency-key').value;await window.titanium.saveSettings(settings);$('settings-feedback').textContent='Settings saved';await addLog('Settings','Saved','Emergency stop preference saved: '+settings.emergencyKey,'Info');});
$('clear-logs').addEventListener('click',async()=>{if(!confirm('Clear all saved activity history?'))return;await window.titanium.clearLogs();logs=[];renderLogs();});
$('minimize').addEventListener('click',()=>window.titanium.minimizeWindow());
$('maximize').addEventListener('click',()=>window.titanium.toggleMaximizeWindow());
$('close').addEventListener('click',()=>window.titanium.closeWindow());
(async()=>{logs=await window.titanium.readLogs();settings=await window.titanium.readSettings();$('emergency-key').value=settings.emergencyKey||'F12';renderLogs();})();
