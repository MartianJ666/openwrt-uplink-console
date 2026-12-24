(() => {
  'use strict';
  const base = window.UPLINK_CONSOLE_API || '/api/v1/uplink';
  const $ = (id) => document.getElementById(id);
  let status = null;
  let selected = null;
  let busy = false;
  let toastTimer;

  async function request(path, options = {}) {
    const operation = path.slice(1);
    const luciAdapter = base !== '/api/v1/uplink';
    const query = `op=${encodeURIComponent(operation)}`;
    const url = luciAdapter ? `${base}?${query}` : base + path;
    const headers = { Accept: 'application/json', ...(options.body ? { 'Content-Type': 'application/json' } : {}) };
    if (window.UPLINK_CONSOLE_CSRF) headers['X-CSRF-Token'] = window.UPLINK_CONSOLE_CSRF;
    let body = options.body;
    if (luciAdapter) {
      const form = new URLSearchParams();
      form.set('token', window.UPLINK_CONSOLE_CSRF || '');
      form.set('payload', options.body || '{}');
      headers['Content-Type'] = 'application/x-www-form-urlencoded;charset=UTF-8';
      body = form.toString();
    }
    const response = await fetch(url, {
      cache: 'no-store', credentials: 'same-origin',
      headers,
      method: luciAdapter ? 'POST' : (options.method || 'GET'),
      ...options,
      body
    });
    let data;
    try { data = await response.json(); } catch (_) { throw new Error(`Unexpected response (${response.status})`); }
    if (!response.ok || !data || data.ok !== true) throw new Error(data?.message || `Request failed (${response.status})`);
    return data;
  }
  function announce(message) {
    const el = $('toast'); el.textContent = message; el.classList.add('show');
    clearTimeout(toastTimer); toastTimer = setTimeout(() => el.classList.remove('show'), 2800);
  }
  function error(message) { const el = $('error'); el.textContent = message; el.hidden = !message; }
  function safeHttpUrl(value) {
    try { const u = new URL(value, location.href); return ['http:', 'https:'].includes(u.protocol) ? u.href : ''; }
    catch (_) { return ''; }
  }
  function render(s) {
    status = s;
    const online = !!(s.connected && s.verified);
    const portalRequired = !!s.portal?.required;
    const state = $('state');
    state.textContent = portalRequired ? 'Portal required' : online ? 'Online' : s.connected ? 'Verifying' : s.enabled ? 'Disconnected' : 'Disabled';
    state.dataset.state = portalRequired ? 'portal' : online ? 'online' : s.connected ? 'connecting' : s.enabled ? 'offline' : 'unknown';
    $('summary').textContent = s.last_error || (online ? 'Uplink is connected and passed its connectivity check.' : s.connected ? 'Connected to Wi-Fi; internet access is not verified yet.' : s.enabled ? 'Automatic reconnect is enabled.' : 'Automatic reconnect is disabled.');
    $('ssid').textContent = s.ssid || '—'; $('address').textContent = s.ip || '—';
    $('signal').textContent = s.signal_dbm == null ? '—' : `${s.signal_dbm} dBm${s.frequency_mhz ? ` · ${s.frequency_mhz} MHz` : ''}`;
    $('auth').textContent = s.auth || '—';
    $('enable').textContent = s.enabled ? 'Disable auto-connect' : 'Enable auto-connect';
    $('disconnect').disabled = busy || !s.connected; $('forget').disabled = busy || !s.configured;
    $('enable').disabled = busy || !s.configured; $('scan').disabled = busy;
    const box = $('portal'); box.replaceChildren();
    const url = safeHttpUrl(s.portal?.url);
    if (url) { const text = document.createTextNode('Sign-in may be required. '); const a = document.createElement('a'); a.href = url; a.target = '_blank'; a.rel = 'noopener noreferrer'; a.textContent = 'Open portal'; box.append(text, a); box.hidden = false; }
    else { box.textContent = s.portal?.hint || ''; box.hidden = !s.portal?.hint; }
  }
  async function refresh() {
    try { error(''); render(await request('/status')); }
    catch (e) { error(`Cannot read uplink status: ${e.message}. Check that the authenticated API adapter is installed.`); $('state').textContent = 'Unavailable'; $('state').dataset.state = 'error'; }
  }
  async function mutate(path, body, success) {
    if (busy) return;
    busy = true; error(''); $('enable').disabled = $('disconnect').disabled = $('forget').disabled = $('scan').disabled = true;
    try { await request(path, { method: 'POST', body: JSON.stringify(body || {}) }); announce(success); await refresh(); }
    catch (e) { error(e.message); }
    finally { busy = false; if (status) render(status); }
  }
  async function scan() {
    if (busy) return; busy = true; $('scan').disabled = true; error('');
    const list = $('networks'); list.replaceChildren(Object.assign(document.createElement('p'), { className: 'muted', textContent: 'Scanning…' }));
    try {
      const result = await request('/scan'); list.replaceChildren();
      if (!Array.isArray(result.networks) || !result.networks.length) { list.append(Object.assign(document.createElement('p'), { className: 'muted', textContent: 'No networks found.' })); return; }
      result.networks.forEach((network) => {
        const row = document.createElement('div'); row.className = 'network';
        const info = document.createElement('div'); const name = document.createElement('p'); name.textContent = network.ssid || '(hidden network)';
        const meta = document.createElement('small'); meta.textContent = [network.auth || 'unknown security', network.signal_dbm == null ? '' : `${network.signal_dbm} dBm`, network.frequency_mhz ? `${network.frequency_mhz} MHz` : ''].filter(Boolean).join(' · ');
        info.append(name, meta); const pick = document.createElement('button'); pick.type = 'button'; pick.className = 'button quiet'; pick.textContent = 'Select';
        pick.addEventListener('click', () => { selected = network; $('input-ssid').value = network.ssid || ''; $('input-auth').value = network.auth || ''; $('password-row').hidden = $('input-auth').value === 'open'; if ($('input-auth').value) $('input-password').focus(); else $('input-auth').focus(); });
        row.append(info, pick); list.append(row);
      }); announce(`Found ${result.networks.length} network(s).`);
    } catch (e) { list.replaceChildren(); error(`Scan failed: ${e.message}`); }
    finally { busy = false; $('scan').disabled = false; if (status) render(status); }
  }
  $('refresh').addEventListener('click', refresh); $('scan').addEventListener('click', scan);
  $('enable').addEventListener('click', () => mutate('/enable', { enabled: !status?.enabled }, status?.enabled ? 'Automatic reconnect disabled.' : 'Automatic reconnect enabled.'));
  $('disconnect').addEventListener('click', () => mutate('/disconnect', {}, 'Disconnected.'));
  $('forget').addEventListener('click', () => mutate('/forget', {}, 'Saved network forgotten.'));
  $('input-auth').addEventListener('change', () => { $('password-row').hidden = $('input-auth').value === 'open'; });
  $('connect-form').addEventListener('submit', async (event) => {
    event.preventDefault(); const password = $('input-password').value;
    const body = { ssid: $('input-ssid').value.trim(), auth: $('input-auth').value, password, remember: $('remember').checked, hidden: selected?.hidden ?? false, ...(selected?.bssid ? { bssid: selected.bssid } : {}), ...(selected?.frequency_mhz ? { frequency_mhz: selected.frequency_mhz } : {}) };
    $('input-password').value = '';
    if (!body.ssid) { error('Enter a network name.'); return; }
    if (!body.auth) { error('Choose the network security type.'); return; }
    selected = null; await mutate('/connect', body, 'Connection request sent.');
  });
  $('password-row').hidden = $('input-auth').value === 'open';
  refresh();
})();
