// ConfigGuard audit engine — pure, runs in browser or Node. Never echoes secret values.
const RULES = [
  { id:'debug-on', sev:'high', test:l=>/^\s*(DEBUG|FLASK_DEBUG|APP_DEBUG)\s*[:=]\s*['"]?(true|1|yes)\b/i.test(l),
    title:'Debug mode enabled', fix:'Set DEBUG=false in production; debug pages can leak stack traces and settings.' },
  { id:'wildcard-cors', sev:'high', test:l=>/(CORS|ALLOW_ORIGINS?|ACCESS_CONTROL_ALLOW_ORIGIN)[^\n]*(\*)/i.test(l),
    title:'Wildcard CORS origin (*)', fix:'List exact trusted origins instead of *.' },
  { id:'bind-all', sev:'medium', test:l=>/0\.0\.0\.0/.test(l) && !/^\s*#/.test(l),
    title:'Binds to all interfaces (0.0.0.0)', fix:'Bind to 127.0.0.1 behind a reverse proxy, or firewall the port.' },
  { id:'privileged', sev:'critical', test:l=>/privileged\s*:\s*true/i.test(l),
    title:'Container runs privileged', fix:'Remove privileged:true; grant only the specific capabilities needed.' },
  { id:'latest-tag', sev:'low', test:l=>/image\s*:\s*\S+:latest\b/i.test(l) || /image\s*:\s*[a-z0-9._/-]+$/i.test(l.trim()),
    title:'Unpinned image tag (latest / none)', fix:'Pin an exact version tag or digest so deploys are reproducible.' },
  { id:'weak-password', sev:'critical', test:l=>/(PASSWORD|PASSWD|PWD)\s*[:=]\s*['"]?(password|admin|123456|changeme|letmein|secret|root)\b/i.test(l),
    title:'Weak / default password value', fix:'Use a long random password from a secrets manager; rotate if ever committed.' },
  { id:'plain-http', sev:'medium', test:l=>/(URL|HOST|ENDPOINT|ORIGIN)\s*[:=][^\n]*http:\/\/(?!localhost|127\.0\.0\.1)/i.test(l),
    title:'Plain HTTP endpoint (non-localhost)', fix:'Use https:// so credentials and data are encrypted in transit.' },
  { id:'allow-all-hosts', sev:'high', test:l=>/ALLOWED_HOSTS\s*[:=][^\n]*\*/.test(l),
    title:'ALLOWED_HOSTS allows any host (*)', fix:'List your real domain names only.' },
  { id:'tls-verify-off', sev:'high', test:l=>/(VERIFY_SSL|SSL_VERIFY|TLS_VERIFY|NODE_TLS_REJECT_UNAUTHORIZED)\s*[:=]\s*['"]?(false|0|no)\b/i.test(l),
    title:'TLS certificate verification disabled', fix:'Re-enable verification; fix the certificate chain instead of bypassing it.' },
  { id:'public-bucket', sev:'high', test:l=>/(acl|access)\s*[:=]\s*['"]?public-read/i.test(l),
    title:'Public-read storage ACL', fix:'Make the bucket private; serve via signed URLs.' },
];

const SECRET_KEY = /(SECRET|TOKEN|API[_-]?KEY|PRIVATE[_-]?KEY|PASSWORD|PASSWD|CREDENTIAL|AUTH)/i;
const PLACEHOLDER = /^(|changeme|example|placeholder|your[-_].*|xxx+|\$\{.*\}|<.*>)$/i;

export function redact(value){
  const v = String(value).trim().replace(/^['"]|['"]$/g,'');
  if (!v) return '(empty)';
  return v.slice(0,2) + '•••(' + v.length + ' chars)';
}

export function auditConfig(text){
  const lines = String(text||'').split(/\r?\n/);
  const findings = [];
  lines.forEach((line, i)=>{
    for (const rule of RULES){
      if (rule.test(line)) findings.push({ id:rule.id, severity:rule.sev, line:i+1, title:rule.title, fix:rule.fix });
    }
    const m = line.match(/^\s*(?:export\s+)?([A-Z0-9_.-]+)\s*[:=]\s*(.+?)\s*$/i);
    if (m && SECRET_KEY.test(m[1]) && !PLACEHOLDER.test(m[2].replace(/^['"]|['"]$/g,'')) && !/weak-password/.test(findings.at(-1)?.id||'')){
      // Only flag if it looks like a real assigned secret, value always redacted.
      if (m[2].replace(/^['"]|['"]$/g,'').length >= 8)
        findings.push({ id:'secret-in-config', severity:'medium', line:i+1,
          title:`Secret assigned in plain config: ${m[1]} = ${redact(m[2])}`,
          fix:'Move to a secrets manager / platform env vars; never commit real secrets to git.' });
    }
  });
  // Whole-file checks
  const joined = lines.join('\n');
  if (/NODE_ENV\s*[:=]\s*['"]?development/i.test(joined))
    findings.push({ id:'node-env-dev', severity:'medium', line:0, title:'NODE_ENV=development', fix:'Set NODE_ENV=production for deployed services.' });
  const weight = { critical:25, high:15, medium:8, low:3 };
  const score = Math.max(0, 100 - findings.reduce((s,f)=>s+(weight[f.severity]||0),0));
  const grade = score>=90?'A':score>=75?'B':score>=55?'C':score>=35?'D':'F';
  return { findings, score, grade, lines: lines.length };
}

export function toMarkdown(result, name='config'){
  const rows = result.findings.length
    ? result.findings.map(f=>`| ${f.severity.toUpperCase()} | ${f.line||'-'} | ${f.title} | ${f.fix} |`).join('\n')
    : '| - | - | No issues found by these checks | Keep secrets out of git and re-audit after changes |';
  return `# ConfigGuard report — ${name}\n\nScore: **${result.score}/100 (${result.grade})** · ${result.findings.length} finding(s) · ${result.lines} lines scanned\n\n| Severity | Line | Finding | Fix |\n|---|---|---|---|\n${rows}\n\n_Generated locally in your browser. Config text was never uploaded._\n`;
}
