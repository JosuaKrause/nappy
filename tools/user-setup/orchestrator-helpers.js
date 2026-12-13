
globalThis.R = '@NAPPY_REPO@';
globalThis.agentId = (a) => { const s = typeof a === 'string' ? a : JSON.stringify(a); const m = s.match(/agent[_ ]?[Ii]d["':\s]+([a-f0-9]{17})/) || s.match(/\b(a[a-f0-9]{16})\b/); return m ? m[1] : null; };
globalThis.send = async (to, summary, message) => { let r = await tools.SendMessage({to, summary, message}); if (r && (r.error || /refused|denied/i.test(JSON.stringify(r)))) r = await tools.SendMessage({to, summary, message}); return r; };
globalThis.spawn = async (name, br, task, model, desc) => {
  await $`tools/agent-setup.sh ${name} ${br}`.cwd(R).nothrow();
  const bf = R+'/.claude/briefs/'+br+'.md';
  await write(bf, (await file(bf).text()) + '\n' + task + '\n');
  const a = await tools.Agent({description: desc, prompt: `You are an agent working in this repo. Read your brief ${bf} whole; the shared contract is .claude/skills/orchestrating/references/agent-contract.md. Your worktree: ${R}/.claude/worktrees/${name} (work only there).`, model, subagent_type: 'claude', run_in_background: true});
  const id = agentId(a); await $`tools/agent-setup.sh --agent ${br} ${id}`.cwd(R).nothrow(); return id;
};
globalThis.check = async () => {
  await $`git fetch --prune -q`.cwd(R).nothrow();
  const [ar, prs, inb, q] = await Promise.all([
    $`uv run python tools/agents-to-reassess.py`.cwd(R).nothrow().text(),
    $`gh pr list --json number,title -q '.[] | "\\(.number)\\t\\(.title[0:80])"'`.cwd(R).nothrow().text(),
    $`uv run python tools/inbox.py list`.cwd(R).nothrow().text(),
    $`tools/queue.sh`.cwd(R).nothrow().text()]);
  return {ar: ar.trim(), prs: prs.trim(), inb: inb.trim(), q};
};
globalThis.stamp = async () => { const p = R+'/.claude/restart-prompt.md'; const t = await file(p).text(); const n = new Date().toISOString().slice(0,16).replace('T',' '); if (/- Inbox listed: .*\n- Board \(both tabs, comments\): .*/.test(t)) await write(p, t.replace(/- Inbox listed: .*\n- Board \(both tabs, comments\): .*/, `- Inbox listed: ${n} UTC.\n- Board (both tabs, comments): ${n} UTC.`)); return n; };
globalThis.planNote = async (line) => { const p = R+'/.claude/restart-prompt.md'; const t = await file(p).text(); await write(p, t.replace('## Plan\n', '## Plan\n- '+line+'\n')); };
