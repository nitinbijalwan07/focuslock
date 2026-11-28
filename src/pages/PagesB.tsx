import { useState } from "react";
import { Cell, Pie, PieChart, ResponsiveContainer, Tooltip } from "recharts";
import { Check, Download, Trash2, Upload } from "lucide-react";
import { AppState } from "../types";
import { addDays, defaultState, exportCSV, exportJSON, fmtMin, parseImportJSON, todayISO } from "../utils/storage";
import { focusStats, groupSum, lastDays, minsOn, recsOn } from "../utils/analytics";

const COLORS = ["#7c3aed", "#3b82f6", "#10b981", "#f59e0b", "#ec4899", "#64748b"];
const cardCls = "rounded-2xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-[#121b36] p-5 shadow-sm";
const inputCls = "w-full rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-[#0e152b] px-3 py-2 text-sm";

export function PlanView({ state, onUpdate }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void }) {
  const [cur, setCur] = useState(String(state.plan?.currentAvgMin ?? 360));
  const [tar, setTar] = useState(String(state.plan?.targetMin ?? 240));
  const [sd, setSd] = useState(state.plan?.startDate ?? todayISO());

  const gen = (e: React.FormEvent) => {
    e.preventDefault();
    const c = Number(cur); const t = Number(tar); const step = (c - t) / 4;
    const weeks = [1, 2, 3, 4].map((w) => ({ week: w, targetMin: Math.max(15, Math.round(c - step * w)), start: addDays(sd, (w - 1) * 7), end: addDays(sd, w * 7 - 1) }));
    onUpdate((s) => ({ ...s, plan: { currentAvgMin: c, targetMin: t, startDate: sd, weeks } }));
  };

  const today = todayISO();
  const doneWeeks = state.plan ? state.plan.weeks.filter((w) => today > w.end).length : 0;

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">4-Week Screen Time Reduction Plan</h1>
      <form onSubmit={gen} className={`${cardCls} grid gap-3 sm:grid-cols-4 items-end`}>
        <div><label className="text-xs text-slate-400">Current Avg (min/day)</label><input type="number" min={30} max={1440} value={cur} onChange={(e) => setCur(e.target.value)} className={inputCls} required /></div>
        <div><label className="text-xs text-slate-400">Target (min/day)</label><input type="number" min={15} max={1440} value={tar} onChange={(e) => setTar(e.target.value)} className={inputCls} required /></div>
        <div><label className="text-xs text-slate-400">Start Date</label><input type="date" value={sd} onChange={(e) => setSd(e.target.value)} className={inputCls} required /></div>
        <button type="submit" className="rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-4 py-2 text-sm font-semibold text-white">Generate Plan</button>
      </form>
      <div className={cardCls}>
        {state.plan ? (
          <div className="space-y-3">
            <div className="flex justify-between"><h3 className="font-bold">Weekly Schedule</h3><span className="text-xs font-semibold text-emerald-400">{doneWeeks}/4 Weeks Completed</span></div>
            {state.plan.weeks.map((w) => {
              const logged = [0, 1, 2, 3, 4, 5, 6].map((i) => minsOn(state.records, addDays(w.start, i))).filter((v) => v > 0);
              const avg = logged.length ? Math.round(logged.reduce((a, b) => a + b, 0) / logged.length) : null;
              const pct = avg !== null ? Math.min(100, Math.round((w.targetMin / Math.max(avg, 1)) * 100)) : 0;
              return (
                <div key={w.week} className="rounded-xl border border-slate-800 p-4">
                  <div className="flex flex-wrap justify-between text-sm"><strong>Week {w.week} ({w.start} to {w.end})</strong><strong>Target: {fmtMin(w.targetMin)}/day</strong></div>
                  <div className="my-2 text-xs text-slate-400">Actual logged avg: {avg !== null ? `${fmtMin(avg)}/day` : "No logs yet"}</div>
                  <div className="h-2.5 w-full overflow-hidden rounded-full bg-slate-800"><div className="h-full bg-gradient-to-r from-violet-500 to-blue-500" style={{ width: `${pct}%` }} /></div>
                </div>
              );
            })}
          </div>
        ) : <p className="text-sm text-slate-400">Enter your current usage and target above to create your mathematical reduction plan.</p>}
      </div>
    </div>
  );
}

export function GoalsView({ state, onUpdate, onNotice }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void; onNotice: (m: string) => void }) {
  const [h, setH] = useState(String(Math.floor(state.goals.dailyLimitMin / 60)));
  const [m, setM] = useState(String(state.goals.dailyLimitMin % 60));
  const [w, setW] = useState(String(state.goals.weeklyLimitMin));
  const [f, setF] = useState(String(state.goals.dailyFocusMin));
  const [appName, setAppName] = useState("");
  const [appMin, setAppMin] = useState("");

  const tMin = minsOn(state.records, todayISO());
  const rem = state.goals.dailyLimitMin - tMin;
  const fs = focusStats(state);

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Goals & Habit Management</h1>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}>
          <div className="mb-3 flex gap-2">{[120, 180, 240].map((p) => <button key={p} onClick={() => { onUpdate((s) => ({ ...s, goals: { ...s.goals, dailyLimitMin: p } })); setH(String(p / 60)); setM("0"); }} className="rounded-lg border border-slate-700 px-3 py-1 text-xs font-semibold">{p / 60}h Preset</button>)}</div>
          <form onSubmit={(e) => { e.preventDefault(); onUpdate((s) => ({ ...s, goals: { ...s.goals, dailyLimitMin: Math.max(15, Number(h) * 60 + Number(m)), weeklyLimitMin: Math.max(30, Number(w)), dailyFocusMin: Math.max(5, Number(f)) } })); onNotice("Goals saved."); }} className="grid grid-cols-2 gap-3">
            <div><label className="text-xs text-slate-400">Daily Hours</label><input type="number" min={0} max={23} value={h} onChange={(e) => setH(e.target.value)} className={inputCls} /></div>
            <div><label className="text-xs text-slate-400">Daily Minutes</label><input type="number" min={0} max={59} value={m} onChange={(e) => setM(e.target.value)} className={inputCls} /></div>
            <div><label className="text-xs text-slate-400">Weekly Screen Goal (min)</label><input type="number" min={30} value={w} onChange={(e) => setW(e.target.value)} className={inputCls} /></div>
            <div><label className="text-xs text-slate-400">Daily Focus Goal (min)</label><input type="number" min={5} value={f} onChange={(e) => setF(e.target.value)} className={inputCls} /></div>
            <button type="submit" className="col-span-2 rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 py-2 text-sm font-semibold text-white">Save Goals</button>
          </form>
          <div className="mt-4 space-y-1 text-sm">
            <div className="flex justify-between"><span>Screen Allowance Today</span><strong className={rem >= 0 ? "text-emerald-400" : "text-red-400"}>{rem >= 0 ? `${fmtMin(rem)} left` : `Over by ${fmtMin(-rem)}`}</strong></div>
            <div className="flex justify-between"><span>Daily Focus Progress</span><strong>{fmtMin(fs.todayMin)} / {fmtMin(state.goals.dailyFocusMin)}</strong></div>
          </div>
        </div>
        <div className={cardCls}>
          <h3 className="mb-3 font-bold">App-Specific Limits</h3>
          <form onSubmit={(e) => { e.preventDefault(); if (appName.trim() && Number(appMin) >= 5) { onUpdate((s) => ({ ...s, goals: { ...s.goals, appLimits: { ...s.goals.appLimits, [appName.trim()]: Math.round(Number(appMin)) } } })); setAppName(""); setAppMin(""); } }} className="mb-3 flex gap-2">
            <input value={appName} onChange={(e) => setAppName(e.target.value)} placeholder="App (e.g. Instagram)" className={inputCls} required />
            <input type="number" min={5} value={appMin} onChange={(e) => setAppMin(e.target.value)} placeholder="Min" className={`${inputCls} w-24`} required />
            <button type="submit" className="rounded-xl bg-violet-600 px-3 text-xs font-semibold text-white">Set</button>
          </form>
          {Object.entries(state.goals.appLimits).map(([app, lim]) => {
            const used = recsOn(state.records, todayISO()).filter((r) => r.app.toLowerCase() === app.toLowerCase()).reduce((s, r) => s + r.minutes, 0);
            return (
              <div key={app} className="flex justify-between border-b border-slate-800/60 py-2 text-sm">
                <span><strong>{app}</strong> ({fmtMin(used)} / {fmtMin(lim)})</span>
                <button onClick={() => onUpdate((s) => { const next = { ...s.goals.appLimits }; delete next[app]; return { ...s, goals: { ...s.goals, appLimits: next } }; })} className="text-xs text-red-400">Remove</button>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}

export function ReportsView({ state, onReplace, onNotice }: { state: AppState; onReplace: (s: AppState) => void; onNotice: (m: string) => void }) {
  const [from, setFrom] = useState(addDays(todayISO(), -6));
  const [to, setTo] = useState(todayISO());
  const flt = state.records.filter((r) => r.date >= from && r.date <= to);
  const tot = flt.reduce((s, r) => s + r.minutes, 0);
  const byApp = groupSum(flt, (r) => r.app);
  const byCat = groupSum(flt, (r) => r.category);
  const fMin = state.sessions.filter((s) => s.date >= from && s.date <= to).reduce((s, x) => s + x.durationMin, 0);
  const wThis = lastDays(7).reduce((s, d) => s + minsOn(state.records, d), 0);
  const wPrev = lastDays(14).slice(0, 7).reduce((s, d) => s + minsOn(state.records, d), 0);

  const onImport = (file?: File) => {
    if (!file) return;
    const rd = new FileReader();
    rd.onload = () => {
      const parsed = parseImportJSON(String(rd.result), state.view);
      if (!parsed) { alert("Invalid FocusLock JSON backup."); return; }
      onReplace(parsed); onNotice("Backup imported successfully.");
    };
    rd.readAsText(file);
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-bold">Reports & Analytics</h1>
        <div className="flex flex-wrap gap-2">
          <button onClick={() => exportCSV(state.records)} className="flex items-center gap-1 rounded-xl border border-slate-700 px-3 py-1.5 text-xs font-semibold"><Download className="h-3.5 w-3.5" />CSV</button>
          <button onClick={() => exportJSON(state)} className="flex items-center gap-1 rounded-xl border border-slate-700 px-3 py-1.5 text-xs font-semibold"><Download className="h-3.5 w-3.5" />JSON</button>
          <label className="flex cursor-pointer items-center gap-1 rounded-xl border border-slate-700 px-3 py-1.5 text-xs font-semibold"><Upload className="h-3.5 w-3.5" />Import<input type="file" accept=".json" onChange={(e) => onImport(e.target.files?.[0])} className="hidden" /></label>
        </div>
      </div>
      <div className={`${cardCls} flex flex-wrap gap-4`}>
        <div><label className="text-xs text-slate-400">From</label><input type="date" value={from} onChange={(e) => setFrom(e.target.value)} className={inputCls} /></div>
        <div><label className="text-xs text-slate-400">To</label><input type="date" value={to} onChange={(e) => setTo(e.target.value)} className={inputCls} /></div>
      </div>
      <div className="grid gap-4 sm:grid-cols-3">
        <div className={cardCls}><div className="text-xs text-slate-400">Filtered Screen Time</div><div className="text-xl font-bold">{fmtMin(tot)}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Filtered Focus Time</div><div className="text-xl font-bold">{fmtMin(fMin)}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">This Week vs Prev</div><div className="text-xl font-bold">{fmtMin(wThis)} <span className="text-xs font-normal text-slate-400">(prev {fmtMin(wPrev)})</span></div></div>
      </div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}><h3 className="mb-2 font-bold">App-Wise Report</h3>{byApp.length ? <div className="h-52"><ResponsiveContainer width="100%" height="100%"><PieChart><Pie data={byApp} dataKey="minutes" nameKey="name" innerRadius={40} outerRadius={70}>{byApp.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}</Pie><Tooltip formatter={(v) => fmtMin(Number(v ?? 0))} /></PieChart></ResponsiveContainer></div> : <p className="text-sm text-slate-400">No data in range.</p>}</div>
        <div className={cardCls}><h3 className="mb-2 font-bold">Category-Wise Report</h3>{byCat.length ? <div className="h-52"><ResponsiveContainer width="100%" height="100%"><PieChart><Pie data={byCat} dataKey="minutes" nameKey="name" innerRadius={40} outerRadius={70}>{byCat.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}</Pie><Tooltip formatter={(v) => fmtMin(Number(v ?? 0))} /></PieChart></ResponsiveContainer></div> : <p className="text-sm text-slate-400">No data in range.</p>}</div>
      </div>
    </div>
  );
}

export function DistractionsView({ state, onUpdate }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void }) {
  const [site, setSite] = useState("");
  const [lim, setLim] = useState("");

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Distraction Manager</h1>
      <div className={`${cardCls} border-blue-500/40 text-sm`}><strong>Scope Note:</strong> FocusLock runs in your web browser and cannot block native phone apps or monitor device-wide usage. Track personal site limits and avoided distractions here.</div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}>
          <form onSubmit={(e) => { e.preventDefault(); if (site.trim() && Number(lim) > 0) { onUpdate((s) => ({ ...s, distractions: [{ id: "d_" + Date.now(), site: site.trim(), limitMin: Math.round(Number(lim)), avoidedCount: 0 }, ...s.distractions] })); setSite(""); setLim(""); } }} className="mb-4 flex gap-2">
            <input value={site} onChange={(e) => setSite(e.target.value)} placeholder="Website (e.g. youtube.com)" className={inputCls} required />
            <input type="number" min={1} value={lim} onChange={(e) => setLim(e.target.value)} placeholder="Min" className={`${inputCls} w-24`} required />
            <button type="submit" className="rounded-xl bg-violet-600 px-3 text-xs font-semibold text-white">Add</button>
          </form>
          {state.distractions.map((d) => (
            <div key={d.id} className="flex items-center justify-between border-b border-slate-800/60 py-2 text-sm">
              <span><strong>{d.site}</strong> <span className="text-xs text-slate-400">• {d.limitMin}m • Avoided {d.avoidedCount}x</span></span>
              <div className="flex gap-1">
                <button onClick={() => onUpdate((s) => ({ ...s, distractions: s.distractions.map((x) => x.id === d.id ? { ...x, avoidedCount: x.avoidedCount + 1 } : x), distractionLogs: [{ site: d.site, at: new Date().toLocaleString() }, ...s.distractionLogs] }))} className="flex items-center gap-1 rounded border border-emerald-500/40 px-2 py-1 text-xs text-emerald-400"><Check className="h-3 w-3" />Avoided</button>
                <button onClick={() => onUpdate((s) => ({ ...s, distractions: s.distractions.filter((x) => x.id !== d.id) }))} className="rounded border border-red-500/40 p-1 text-red-400"><Trash2 className="h-3.5 w-3.5" /></button>
              </div>
            </div>
          ))}
        </div>
        <div className={cardCls}><h3 className="mb-2 font-bold">Avoidance History</h3>
          {state.distractionLogs.length ? state.distractionLogs.slice(0, 12).map((l, i) => <div key={i} className="flex justify-between border-b border-slate-800/60 py-1.5 text-sm"><span>Avoided <strong>{l.site}</strong></span><span className="text-xs text-slate-400">{l.at}</span></div>) : <p className="text-sm text-slate-400">No avoided logs yet.</p>}
        </div>
      </div>
    </div>
  );
}

export function SettingsView({ state, onUpdate, onReplace, onNotice }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void; onReplace: (s: AppState) => void; onNotice: (m: string) => void }) {
  const [name, setName] = useState(state.profile.name);
  const [goal, setGoal] = useState(String(state.goals.dailyLimitMin));
  const [theme, setTheme] = useState(state.settings.theme);
  const [notif, setNotif] = useState(state.settings.notifications);

  const onImport = (file?: File) => {
    if (!file) return;
    const rd = new FileReader();
    rd.onload = () => {
      const parsed = parseImportJSON(String(rd.result), state.view);
      if (!parsed) { alert("Invalid JSON backup."); return; }
      onReplace(parsed); onNotice("Backup imported.");
    };
    rd.readAsText(file);
  };

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Settings & Profile</h1>
      <div className="grid gap-4 lg:grid-cols-2">
        <form onSubmit={(e) => { e.preventDefault(); onUpdate((s) => ({ ...s, profile: { name: name.trim() || "Alex" }, goals: { ...s.goals, dailyLimitMin: Math.max(15, Number(goal)) }, settings: { theme, notifications: notif } })); onNotice("Settings saved."); }} className={`${cardCls} space-y-3`}>
          <div><label className="text-xs text-slate-400">Display Name</label><input value={name} onChange={(e) => setName(e.target.value)} className={inputCls} required /></div>
          <div><label className="text-xs text-slate-400">Daily Goal (min)</label><input type="number" min={15} max={1440} value={goal} onChange={(e) => setGoal(e.target.value)} className={inputCls} required /></div>
          <div><label className="text-xs text-slate-400">Theme</label><select value={theme} onChange={(e) => setTheme(e.target.value as "dark" | "light")} className={inputCls}><option value="dark">Dark Navy</option><option value="light">Light</option></select></div>
          <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={notif} onChange={(e) => setNotif(e.target.checked)} /> Enable completion notices</label>
          <button type="submit" className="rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-5 py-2 text-sm font-semibold text-white">Save Settings</button>
        </form>
        <div className={`${cardCls} space-y-4`}>
          <p className="text-sm text-slate-400">Data is stored in browser <code>localStorage</code> and does not automatically sync across devices.</p>
          <div className="flex flex-wrap gap-2">
            <button onClick={() => exportJSON(state)} className="rounded-xl border border-slate-700 px-4 py-2 text-xs font-semibold">Export JSON Backup</button>
            <label className="cursor-pointer rounded-xl border border-slate-700 px-4 py-2 text-xs font-semibold">Import JSON<input type="file" accept=".json" onChange={(e) => onImport(e.target.files?.[0])} className="hidden" /></label>
          </div>
          <button onClick={() => { if (confirm("Delete all FocusLock data? This cannot be undone.")) { onReplace({ ...defaultState(), view: "dashboard" }); onNotice("All application data reset."); } }} className="rounded-xl border border-red-500/40 bg-red-500/10 px-4 py-2 text-xs font-semibold text-red-400">Reset All Application Data</button>
        </div>
      </div>
    </div>
  );
}
