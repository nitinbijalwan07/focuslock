import { useState } from "react";
import { Bar, BarChart, Cell, Pie, PieChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import { Edit2, Pause, Play, Plus, RotateCcw, Trash2 } from "lucide-react";
import { AppState, Category, NavPage, ScreenRecord } from "../types";
import { CATEGORIES, DEFAULT_APPS, fmtMin, todayISO } from "../utils/storage";
import { computeInsights, focusStats, groupSum, lastDays, minsOn, recsOn } from "../utils/analytics";

const COLORS = ["#7c3aed", "#3b82f6", "#10b981", "#f59e0b", "#ec4899", "#64748b"];
const cardCls = "rounded-2xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-[#121b36] p-5 shadow-sm";
const inputCls = "w-full rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-[#0e152b] px-3 py-2 text-sm";

export function DashboardView({ state, onNav }: { state: AppState; onNav: (p: NavPage) => void }) {
  const t = todayISO();
  const tMin = minsOn(state.records, t);
  const lim = state.goals.dailyLimitMin;
  const rem = lim - tMin;
  const fs = focusStats(state);
  const wDates = lastDays(7);
  const wTot = wDates.reduce((s, d) => s + minsOn(state.records, d), 0);
  const tApps = groupSum(recsOn(state.records, t), (r) => r.app);
  const pct = lim ? Math.round((tMin / lim) * 100) : 0;
  const barData = wDates.map((d) => ({ label: d.slice(5), minutes: minsOn(state.records, d) }));

  if (!state.records.length && !state.sessions.length) {
    return (
      <div className="space-y-4">
        <h1 className="text-2xl font-bold">Welcome, {state.profile.name}</h1>
        <div className={`${cardCls} py-12 text-center`}>
          <h2 className="text-xl font-bold">No Screen-Time Data Yet</h2>
          <p className="mx-auto mt-2 max-w-md text-sm text-slate-400">FocusLock calculates everything from your real logs and never displays fake statistics.</p>
          <div className="mt-5 flex flex-wrap justify-center gap-3">
            <button onClick={() => onNav("tracker")} className="rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-5 py-2.5 text-sm font-semibold text-white">+ Add Screen-Time Record</button>
            <button onClick={() => onNav("timer")} className="rounded-xl border border-slate-700 px-5 py-2.5 text-sm font-semibold">Start Focus Timer</button>
          </div>
        </div>
      </div>
    );
  }

  const msg = !tMin ? "Log today's screen time to track your daily goal." : rem >= 0 ? `Great pace! ${fmtMin(rem)} remaining in today's allowance.` : `Over today's limit by ${fmtMin(-rem)}. Consider a short offline break.`;
  const r = 52; const c = 2 * Math.PI * r; const dashOff = c - (Math.min(100, Math.max(0, pct)) / 100) * c;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><h1 className="text-2xl font-bold">Hello, {state.profile.name}</h1><p className="text-sm text-slate-400">{msg}</p></div>
        <button onClick={() => onNav("tracker")} className="rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-4 py-2 text-sm font-semibold text-white">+ Log Screen Time</button>
      </div>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <div className={cardCls}><div className="text-xs text-slate-400">Today's Screen Time</div><div className="mt-1 text-2xl font-bold">{fmtMin(tMin)}</div><div className={`mt-1 text-xs font-semibold ${rem < 0 ? "text-red-400" : "text-emerald-400"}`}>{rem >= 0 ? `${fmtMin(rem)} left` : `${fmtMin(-rem)} over`}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Daily Goal</div><div className="mt-1 text-2xl font-bold">{fmtMin(lim)}</div><div className="mt-1 text-xs text-slate-400">{pct}% used today</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Focus Time Today</div><div className="mt-1 text-2xl font-bold">{fmtMin(fs.todayMin)}</div><div className="mt-1 text-xs text-slate-400">{fs.todayCount} session(s)</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Weekly Screen Total</div><div className="mt-1 text-2xl font-bold">{fmtMin(wTot)}</div><div className="mt-1 text-xs text-slate-400">Top: {tApps[0]?.name || "None"}</div></div>
      </div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}>
          <h3 className="mb-3 font-bold">Weekly Screen Time vs Daily Goal</h3>
          <div className="h-56 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={barData}>
                <XAxis dataKey="label" stroke="#94a3b8" fontSize={11} />
                <YAxis stroke="#94a3b8" fontSize={11} />
                <Tooltip formatter={(v) => fmtMin(Number(v ?? 0))} />
                <ReferenceLine y={lim} stroke="#10b981" strokeDasharray="4 4" />
                <Bar dataKey="minutes" fill="#7c3aed" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
        <div className={`${cardCls} flex flex-wrap items-center gap-6`}>
          <svg width="136" height="136" viewBox="0 0 136 136">
            <circle cx="68" cy="68" r={r} fill="none" stroke="rgba(148,163,184,0.2)" strokeWidth="12" />
            <circle cx="68" cy="68" r={r} fill="none" stroke={pct > 100 ? "#ef4444" : "#8b5cf6"} strokeWidth="12" strokeDasharray={c} strokeDashoffset={dashOff} strokeLinecap="round" transform="rotate(-90 68 68)" />
            <text x="68" y="65" textAnchor="middle" fill="currentColor" fontSize="20" fontWeight="700">{pct}%</text>
            <text x="68" y="84" textAnchor="middle" fill="#94a3b8" fontSize="11">Daily Goal</text>
          </svg>
          <div className="min-w-[160px] flex-1">
            <h3 className="mb-2 font-bold">Top Apps Today</h3>
            {tApps.length ? tApps.slice(0, 4).map((a) => <div key={a.name} className="flex justify-between py-1 text-sm"><span>{a.name}</span><strong>{fmtMin(a.minutes)}</strong></div>) : <p className="text-sm text-slate-400">No logs today.</p>}
          </div>
        </div>
      </div>
    </div>
  );
}

export function TrackerView({ state, onUpdate }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void }) {
  const [date, setDate] = useState(todayISO());
  const [app, setApp] = useState("");
  const [min, setMin] = useState("");
  const [cat, setCat] = useState<Category>("Social Media");
  const [editId, setEditId] = useState<string | null>(null);
  const [err, setErr] = useState("");

  const recs = recsOn(state.records, date);
  const total = recs.reduce((s, r) => s + r.minutes, 0);
  const byApp = groupSum(recs, (r) => r.app);
  const byCat = groupSum(recs, (r) => r.category);

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    const m = Number(min);
    if (!app.trim() || !Number.isFinite(m) || m <= 0 || m > 1440) { setErr("Enter a valid app name and minutes (1–1440)."); return; }
    setErr("");
    if (editId) {
      onUpdate((s) => ({ ...s, records: s.records.map((r) => (r.id === editId ? { ...r, app: app.trim(), minutes: Math.round(m), category: cat } : r)) }));
      setEditId(null);
    } else {
      const rec: ScreenRecord = { id: "rec_" + Date.now(), app: app.trim(), minutes: Math.round(m), category: cat, date };
      onUpdate((s) => ({ ...s, records: [rec, ...s.records] }));
    }
    setApp(""); setMin("");
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-bold">Screen Time Tracker</h1>
        <input type="date" value={date} onChange={(e) => { setDate(e.target.value || todayISO()); setEditId(null); }} className={`${inputCls} w-auto`} />
      </div>
      <div className={cardCls}>
        <h3 className="mb-3 font-bold">{editId ? "Edit Record" : "Add Screen-Time Record"}</h3>
        <div className="mb-3 flex flex-wrap gap-2">
          {DEFAULT_APPS.map((a) => <button key={a} type="button" onClick={() => setApp(a)} className="rounded-lg border border-slate-700 px-2.5 py-1 text-xs font-semibold hover:border-blue-400">+ {a}</button>)}
        </div>
        <form onSubmit={submit} className="grid gap-3 sm:grid-cols-4 items-end">
          <div><label className="text-xs text-slate-400">App Name</label><input value={app} onChange={(e) => setApp(e.target.value)} className={inputCls} placeholder="Instagram" required /></div>
          <div><label className="text-xs text-slate-400">Minutes</label><input type="number" min={1} max={1440} value={min} onChange={(e) => setMin(e.target.value)} className={inputCls} placeholder="30" required /></div>
          <div><label className="text-xs text-slate-400">Category</label><select value={cat} onChange={(e) => setCat(e.target.value as Category)} className={inputCls}>{CATEGORIES.map((c) => <option key={c}>{c}</option>)}</select></div>
          <div className="flex gap-2">
            <button type="submit" className="flex items-center gap-1 rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-4 py-2 text-sm font-semibold text-white"><Plus className="h-4 w-4" />{editId ? "Save" : "Add"}</button>
            {editId && <button type="button" onClick={() => { setEditId(null); setApp(""); setMin(""); }} className="rounded-xl border border-slate-700 px-3 py-2 text-sm">Cancel</button>}
          </div>
        </form>
        {err && <p className="mt-2 text-xs text-red-400">{err}</p>}
      </div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}>
          <div className="mb-3 flex justify-between"><h3 className="font-bold">Usage on {date}</h3><strong>Total: {fmtMin(total)}</strong></div>
          {recs.length ? recs.map((r) => (
            <div key={r.id} className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-800/60 py-2 text-sm">
              <div><strong>{r.app}</strong> <span className="text-xs text-slate-400">• {r.category} • {fmtMin(r.minutes)}</span></div>
              <div className="flex gap-1">
                <button onClick={() => onUpdate((s) => ({ ...s, records: s.records.map((x) => x.id === r.id ? { ...x, minutes: Math.max(1, x.minutes - 5) } : x) }))} className="rounded border border-slate-700 px-2 py-1 text-xs">-5m</button>
                <button onClick={() => onUpdate((s) => ({ ...s, records: s.records.map((x) => x.id === r.id ? { ...x, minutes: x.minutes + 5 } : x) }))} className="rounded border border-slate-700 px-2 py-1 text-xs">+5m</button>
                <button onClick={() => { setEditId(r.id); setApp(r.app); setMin(String(r.minutes)); setCat(r.category); }} className="rounded border border-slate-700 p-1"><Edit2 className="h-3.5 w-3.5" /></button>
                <button onClick={() => onUpdate((s) => ({ ...s, records: s.records.filter((x) => x.id !== r.id) }))} className="rounded border border-red-500/40 p-1 text-red-400"><Trash2 className="h-3.5 w-3.5" /></button>
              </div>
            </div>
          )) : <p className="text-sm text-slate-400">No records logged for {date}.</p>}
        </div>
        <div className={cardCls}>
          <h3 className="mb-2 font-bold">App & Category Breakdown</h3>
          {byApp.length ? (
            <div className="space-y-3 text-sm">
              <div><div className="text-xs text-slate-400">By App</div>{byApp.map((a) => <div key={a.name} className="flex justify-between py-0.5"><span>{a.name}</span><strong>{fmtMin(a.minutes)}</strong></div>)}</div>
              <div><div className="text-xs text-slate-400">By Category</div>{byCat.map((c) => <div key={c.name} className="flex justify-between py-0.5"><span>{c.name}</span><strong>{fmtMin(c.minutes)}</strong></div>)}</div>
            </div>
          ) : <p className="text-sm text-slate-400">Add records to see summaries.</p>}
        </div>
      </div>
    </div>
  );
}

export function InsightsView({ state, onNav }: { state: AppState; onNav: (p: NavPage) => void }) {
  const ins = computeInsights(state);
  if (!ins.hasData) {
    return (
      <div className={`${cardCls} py-12 text-center`}>
        <h2 className="text-xl font-bold">Insufficient Data for Smart Insights</h2>
        <p className="mt-2 text-sm text-slate-400">Log screen-time records to unlock real insights and habit recommendations.</p>
        <button onClick={() => onNav("tracker")} className="mt-4 rounded-xl bg-violet-600 px-5 py-2 text-sm font-semibold text-white">Add Record</button>
      </div>
    );
  }
  const diff = ins.todayMin - ins.yestMin;
  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Smart Insights & Digital Habit Assistant</h1>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <div className={cardCls}><div className="text-xs text-slate-400">Most-Used App</div><div className="mt-1 text-lg font-bold">{ins.todayApps[0]?.name || "None"}</div><div className="text-xs text-slate-400">{ins.todayApps[0] ? fmtMin(ins.todayApps[0].minutes) : "-"}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Top Category</div><div className="mt-1 text-lg font-bold">{ins.todayCats[0]?.name || "None"}</div><div className="text-xs text-slate-400">{ins.todayCats[0] ? fmtMin(ins.todayCats[0].minutes) : "-"}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">Today vs Yesterday</div><div className="mt-1 text-lg font-bold">{diff === 0 ? "Same" : diff > 0 ? `+${fmtMin(diff)}` : `-${fmtMin(-diff)}`}</div><div className="text-xs text-slate-400">Yesterday: {fmtMin(ins.yestMin)}</div></div>
        <div className={cardCls}><div className="text-xs text-slate-400">7-Day Average</div><div className="mt-1 text-lg font-bold">{fmtMin(ins.avgDaily)}</div><div className="text-xs text-slate-400">Best: {ins.bestDay ? `${ins.bestDay.label} (${fmtMin(ins.bestDay.minutes)})` : "-"}</div></div>
      </div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}><h3 className="mb-2 font-bold">App-Wise Today</h3>
          {ins.todayApps.length ? <div className="h-56"><ResponsiveContainer width="100%" height="100%"><PieChart><Pie data={ins.todayApps} dataKey="minutes" nameKey="name" innerRadius={45} outerRadius={75}>{ins.todayApps.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}</Pie><Tooltip formatter={(v) => fmtMin(Number(v ?? 0))} /></PieChart></ResponsiveContainer></div> : <p className="text-sm text-slate-400">No data today.</p>}
        </div>
        <div className={cardCls}><h3 className="mb-2 font-bold">Category-Wise Today</h3>
          {ins.todayCats.length ? <div className="h-56"><ResponsiveContainer width="100%" height="100%"><PieChart><Pie data={ins.todayCats} dataKey="minutes" nameKey="name" innerRadius={45} outerRadius={75}>{ins.todayCats.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}</Pie><Tooltip formatter={(v) => fmtMin(Number(v ?? 0))} /></PieChart></ResponsiveContainer></div> : <p className="text-sm text-slate-400">No data today.</p>}
        </div>
      </div>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={cardCls}><h3 className="mb-2 font-bold">Personalized Recommendations</h3>{ins.recs.length ? <ul className="list-disc space-y-1 pl-5 text-sm">{ins.recs.map((r, i) => <li key={i}>{r}</li>)}</ul> : <p className="text-sm text-slate-400">Log today's usage for daily tips.</p>}</div>
        <div className={`${cardCls} border-violet-500/50`}>
          <span className="rounded-full bg-violet-500/20 px-2.5 py-0.5 text-xs font-semibold text-violet-300">Your Next Small Improvement</span>
          <p className="mt-3 font-medium">{ins.nextStep}</p>
          <p className="mt-2 text-xs text-slate-400">This week: {fmtMin(ins.weekSum)} vs prev week: {fmtMin(ins.prevWeekSum)}. Heaviest day: {ins.heavyDay ? `${ins.heavyDay.date} (${fmtMin(ins.heavyDay.minutes)})` : "N/A"}.</p>
        </div>
      </div>
    </div>
  );
}

export function TimerView({ state, onUpdate }: { state: AppState; onUpdate: (fn: (s: AppState) => AppState) => void }) {
  const [customMin, setCustomMin] = useState("");
  const t = state.timer;
  const fs = focusStats(state);
  const mm = String(Math.floor(t.remainingSec / 60)).padStart(2, "0");
  const ss = String(t.remainingSec % 60).padStart(2, "0");
  const r = 74; const c = 2 * Math.PI * r;
  const pct = t.durationSec ? (t.durationSec - t.remainingSec) / t.durationSec : 0;

  const setPreset = (mode: AppState["timer"]["mode"], minutes: number, isBreak = false) =>
    onUpdate((s) => ({ ...s, timer: { mode, durationSec: minutes * 60, remainingSec: minutes * 60, running: false, endAt: null, isBreak, completedToken: null } }));

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Focus Timer</h1>
      <div className="grid gap-4 lg:grid-cols-2">
        <div className={`${cardCls} flex flex-col items-center text-center`}>
          <div className="flex flex-wrap justify-center gap-2">
            <button onClick={() => setPreset("focus25", 25)} className={`rounded-lg px-3 py-1.5 text-xs font-semibold ${t.mode === "focus25" && !t.isBreak ? "bg-violet-600 text-white" : "border border-slate-700"}`}>25m Focus</button>
            <button onClick={() => setPreset("deep45", 45)} className={`rounded-lg px-3 py-1.5 text-xs font-semibold ${t.mode === "deep45" && !t.isBreak ? "bg-violet-600 text-white" : "border border-slate-700"}`}>45m Deep Work</button>
            <button onClick={() => setPreset("break5", 5, true)} className={`rounded-lg px-3 py-1.5 text-xs font-semibold ${t.isBreak ? "bg-emerald-600 text-white" : "border border-slate-700"}`}>5m Break</button>
          </div>
          <div className="mt-3 flex gap-2">
            <input type="number" min={1} max={180} value={customMin} onChange={(e) => setCustomMin(e.target.value)} placeholder="Custom min" className={`${inputCls} w-28`} />
            <button onClick={() => { const m = Number(customMin); if (m >= 1 && m <= 180) setPreset("custom", Math.round(m)); }} className="rounded-xl border border-slate-700 px-3 text-xs font-semibold">Set</button>
          </div>
          <div className="relative my-5 flex h-44 w-44 items-center justify-center">
            <svg width="176" height="176" viewBox="0 0 176 176" className="absolute inset-0">
              <circle cx="88" cy="88" r={r} fill="none" stroke="rgba(148,163,184,0.2)" strokeWidth="10" />
              <circle cx="88" cy="88" r={r} fill="none" stroke={t.isBreak ? "#10b981" : "#8b5cf6"} strokeWidth="10" strokeDasharray={c} strokeDashoffset={c - pct * c} strokeLinecap="round" transform="rotate(-90 88 88)" />
            </svg>
            <span className="text-4xl font-extrabold tabular-nums">{mm}:{ss}</span>
          </div>
          <div className="flex gap-3">
            {!t.running ? (
              <button onClick={() => onUpdate((s) => ({ ...s, timer: { ...s.timer, running: true, endAt: Date.now() + s.timer.remainingSec * 1000 } }))} className="flex items-center gap-1 rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-5 py-2 font-semibold text-white">
                <Play className="h-4 w-4" />{t.remainingSec < t.durationSec && t.remainingSec > 0 ? "Resume" : "Start"}
              </button>
            ) : (
              <button onClick={() => onUpdate((s) => ({ ...s, timer: { ...s.timer, running: false, endAt: null } }))} className="flex items-center gap-1 rounded-xl border border-slate-700 px-5 py-2 font-semibold"><Pause className="h-4 w-4" />Pause</button>
            )}
            <button onClick={() => onUpdate((s) => ({ ...s, timer: { ...s.timer, running: false, endAt: null, remainingSec: s.timer.durationSec } }))} className="flex items-center gap-1 rounded-xl border border-slate-700 px-4 py-2 text-sm"><RotateCcw className="h-4 w-4" />Reset</button>
          </div>
        </div>
        <div className={cardCls}>
          <h3 className="mb-3 font-bold">Focus Statistics</h3>
          <div className="mb-4 grid grid-cols-2 gap-3 text-sm">
            <div className="rounded-xl border border-slate-800 p-3"><div className="text-xs text-slate-400">Today</div><strong>{fmtMin(fs.todayMin)}</strong> ({fs.todayCount})</div>
            <div className="rounded-xl border border-slate-800 p-3"><div className="text-xs text-slate-400">7 Days</div><strong>{fmtMin(fs.weekMin)}</strong> ({fs.weekCount})</div>
          </div>
          <h4 className="mb-2 text-sm font-semibold">Session History</h4>
          {state.sessions.length ? state.sessions.slice(0, 8).map((x) => (
            <div key={x.id} className="flex justify-between border-b border-slate-800/60 py-2 text-sm">
              <span>{x.mode} <span className="text-xs text-slate-400">{x.date} {x.completedAt}</span></span><strong>+{x.durationMin}m</strong>
            </div>
          )) : <p className="text-sm text-slate-400">Complete a session to log your first milestone.</p>}
        </div>
      </div>
    </div>
  );
}
