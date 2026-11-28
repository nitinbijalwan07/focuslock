#!/usr/bin/env bash
set -e

mkdir -p src/utils src/components src/pages

cat << 'EOF' > package.json
{
  "name": "focuslock",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc -b && vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "lucide-react": "^0.460.0",
    "react": "^18.3.1",
    "react-dom": "^18.3.1",
    "recharts": "^2.13.3"
  },
  "devDependencies": {
    "@types/react": "^18.3.12",
    "@types/react-dom": "^18.3.1",
    "@vitejs/plugin-react": "^4.3.4",
    "autoprefixer": "^10.4.20",
    "postcss": "^8.4.49",
    "tailwindcss": "^3.4.15",
    "typescript": "^5.6.3",
    "vite": "^6.0.1"
  }
}
EOF

cat << 'EOF' > tsconfig.json
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "isolatedModules": true,
    "moduleDetection": "force",
    "noEmit": true,
    "jsx": "react-jsx",
    "strict": true
  },
  "include": ["src"]
}
EOF

cat << 'EOF' > vite.config.ts
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

export default defineConfig({
  plugins: [react()],
});
EOF

cat << 'EOF' > tailwind.config.js
/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  darkMode: "class",
  theme: { extend: {} },
  plugins: [],
};
EOF

cat << 'EOF' > postcss.config.js
export default {
  plugins: { tailwindcss: {}, autoprefixer: {} },
};
EOF

cat << 'EOF' > vercel.json
{
  "rewrites": [{ "source": "/(.*)", "destination": "/index.html" }]
}
EOF

cat << 'EOF' > index.html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>FocusLock – Smart Screen Time & Digital Wellbeing</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
EOF

cat << 'EOF' > src/index.css
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  font-family: Inter, system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
}
EOF

cat << 'EOF' > src/types.ts
export type NavPage =
  | "landing" | "dashboard" | "tracker" | "insights" | "timer"
  | "plan" | "goals" | "reports" | "distractions" | "settings";

export type Category =
  | "Social Media" | "Entertainment" | "Education" | "Gaming"
  | "Communication" | "Productivity" | "Other";

export interface ScreenRecord {
  id: string;
  app: string;
  category: Category;
  minutes: number;
  date: string;
}

export interface FocusSession {
  id: string;
  mode: string;
  durationMin: number;
  completedAt: string;
  date: string;
}

export interface ReductionWeek {
  week: number;
  targetMin: number;
  start: string;
  end: string;
}

export interface ReductionPlan {
  currentAvgMin: number;
  targetMin: number;
  startDate: string;
  weeks: ReductionWeek[];
}

export interface DistractionItem {
  id: string;
  site: string;
  limitMin: number;
  avoidedCount: number;
}

export interface DistractionLog {
  site: string;
  at: string;
}

export interface TimerState {
  mode: "focus25" | "deep45" | "custom" | "break5";
  durationSec: number;
  remainingSec: number;
  running: boolean;
  endAt: number | null;
  isBreak: boolean;
  completedToken: string | null;
}

export interface AppState {
  version: number;
  view: NavPage;
  profile: { name: string };
  goals: {
    dailyLimitMin: number;
    weeklyLimitMin: number;
    dailyFocusMin: number;
    appLimits: Record<string, number>;
  };
  records: ScreenRecord[];
  sessions: FocusSession[];
  plan: ReductionPlan | null;
  distractions: DistractionItem[];
  distractionLogs: DistractionLog[];
  settings: { theme: "dark" | "light"; notifications: boolean };
  timer: TimerState;
}
EOF

cat << 'EOF' > src/utils/storage.ts
import { AppState, Category, ScreenRecord } from "../types";

export const STORAGE_KEY = "focuslock_react_v1";
export const DEFAULT_APPS = ["Instagram", "YouTube", "WhatsApp", "Facebook", "Snapchat", "Chrome", "Gaming", "Study Apps"];
export const CATEGORIES: Category[] = ["Social Media", "Entertainment", "Education", "Gaming", "Communication", "Productivity", "Other"];

export const todayISO = (): string => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
};

export const addDays = (iso: string, n: number): string => {
  const [y, m, d] = iso.split("-").map(Number);
  const dt = new Date(y, m - 1, d + n);
  return `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, "0")}-${String(dt.getDate()).padStart(2, "0")}`;
};

export const fmtMin = (m: number): string => {
  const v = Math.max(0, Math.round(m));
  const h = Math.floor(v / 60);
  const r = v % 60;
  return h > 0 ? `${h}h ${r}m` : `${r}m`;
};

export const defaultState = (): AppState => ({
  version: 1,
  view: "landing",
  profile: { name: "Alex" },
  goals: { dailyLimitMin: 180, weeklyLimitMin: 1260, dailyFocusMin: 60, appLimits: {} },
  records: [],
  sessions: [],
  plan: null,
  distractions: [],
  distractionLogs: [],
  settings: { theme: "dark", notifications: true },
  timer: { mode: "focus25", durationSec: 1500, remainingSec: 1500, running: false, endAt: null, isBreak: false, completedToken: null },
});

export function loadState(): AppState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return defaultState();
    const p = JSON.parse(raw);
    if (!p || typeof p !== "object") return defaultState();
    const d = defaultState();
    return {
      ...d, ...p,
      profile: { ...d.profile, ...(p.profile || {}) },
      goals: { ...d.goals, ...(p.goals || {}), appLimits: { ...((p.goals && p.goals.appLimits) || {}) } },
      settings: { ...d.settings, ...(p.settings || {}) },
      timer: { ...d.timer, ...(p.timer || {}) },
      records: Array.isArray(p.records) ? p.records : [],
      sessions: Array.isArray(p.sessions) ? p.sessions : [],
      distractions: Array.isArray(p.distractions) ? p.distractions : [],
      distractionLogs: Array.isArray(p.distractionLogs) ? p.distractionLogs : [],
    };
  } catch {
    return defaultState();
  }
}

export function saveState(state: AppState): void {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state)); } catch {}
}

export function exportJSON(state: AppState): void {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([JSON.stringify(state, null, 2)], { type: "application/json" }));
  a.download = `focuslock-backup-${todayISO()}.json`;
  a.click();
}

export function exportCSV(records: ScreenRecord[]): void {
  const rows = [["Date", "App", "Category", "Minutes"], ...records.map((r) => [r.date, `"${r.app.replace(/"/g, '""')}"`, `"${r.category}"`, String(r.minutes)])];
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([rows.map((r) => r.join(",")).join("\n")], { type: "text/csv" }));
  a.download = `focuslock-records-${todayISO()}.csv`;
  a.click();
}

export function parseImportJSON(raw: string, currentView: AppState["view"]): AppState | null {
  try {
    const p = JSON.parse(raw);
    if (!p || !Array.isArray(p.records) || !Array.isArray(p.sessions) || !p.goals) return null;
    return { ...defaultState(), ...p, view: currentView };
  } catch {
    return null;
  }
}
EOF

cat << 'EOF' > src/utils/analytics.ts
import { AppState, ScreenRecord } from "../types";
import { addDays, fmtMin, todayISO } from "./storage";

export const recsOn = (records: ScreenRecord[], date: string) => records.filter((r) => r.date === date);
export const minsOn = (records: ScreenRecord[], date: string) => recsOn(records, date).reduce((s, r) => s + r.minutes, 0);
export const lastDays = (n: number) => Array.from({ length: n }, (_, i) => addDays(todayISO(), -(n - 1 - i)));

export function groupSum<T extends { minutes: number }>(arr: T[], keyFn: (x: T) => string) {
  const map: Record<string, number> = {};
  arr.forEach((x) => { const k = keyFn(x); map[k] = (map[k] || 0) + x.minutes; });
  return Object.entries(map).map(([name, minutes]) => ({ name, minutes })).sort((a, b) => b.minutes - a.minutes);
}

export function focusStats(state: AppState) {
  const t = todayISO();
  const w = new Set(lastDays(7));
  const ts = state.sessions.filter((s) => s.date === t);
  const ws = state.sessions.filter((s) => w.has(s.date));
  return {
    todayMin: ts.reduce((s, x) => s + x.durationMin, 0),
    todayCount: ts.length,
    weekMin: ws.reduce((s, x) => s + x.durationMin, 0),
    weekCount: ws.length,
  };
}

export function computeInsights(state: AppState) {
  const t = todayISO();
  const y = addDays(t, -1);
  const tRecs = recsOn(state.records, t);
  const todayMin = tRecs.reduce((s, r) => s + r.minutes, 0);
  const yestMin = minsOn(state.records, y);
  const wDates = lastDays(7);
  const wTotals = wDates.map((d) => ({ date: d, label: d.slice(5), minutes: minsOn(state.records, d) }));
  const active = wTotals.filter((d) => d.minutes > 0);
  const weekSum = wTotals.reduce((s, d) => s + d.minutes, 0);
  const avgDaily = active.length ? Math.round(weekSum / active.length) : 0;
  const prevWeekSum = lastDays(14).slice(0, 7).reduce((s, d) => s + minsOn(state.records, d), 0);
  const todayApps = groupSum(tRecs, (r) => r.app);
  const todayCats = groupSum(tRecs, (r) => r.category);
  const bestDay = active.length ? [...active].sort((a, b) => a.minutes - b.minutes)[0] : null;
  const heavyDay = active.length ? [...active].sort((a, b) => b.minutes - a.minutes)[0] : null;
  const fs = focusStats(state);
  const exceeded = todayApps.filter((a) => state.goals.appLimits[a.name] && a.minutes > state.goals.appLimits[a.name]);

  const recs: string[] = [];
  if (todayApps[0]) recs.push(`${todayApps[0].name} is your most-used app today (${fmtMin(todayApps[0].minutes)}).`);
  if (todayCats[0]) recs.push(`You spent ${fmtMin(todayCats[0].minutes)} on ${todayCats[0].name} today.`);
  if (todayCats[0] && todayCats[0].minutes >= 45) recs.push(`Try reducing your ${todayCats[0].name.toLowerCase()} usage by 15 minutes tomorrow.`);
  if (todayMin > 0 && todayMin <= state.goals.dailyLimitMin) recs.push(`You are close to achieving your daily goal (${fmtMin(state.goals.dailyLimitMin - todayMin)} left).`);
  else if (todayMin > state.goals.dailyLimitMin) recs.push(`You exceeded your daily goal by ${fmtMin(todayMin - state.goals.dailyLimitMin)}. Try a 25-minute focus session.`);
  if (exceeded.length) recs.push(`Over limit: ${exceeded.map((e) => `${e.name} (${fmtMin(e.minutes)}/${fmtMin(state.goals.appLimits[e.name])})`).join(", ")}.`);
  if (todayMin > 120 && fs.todayCount === 0) recs.push("Take a break after long usage and start a 25-minute focus session.");

  let nextStep: string | null = null;
  if (todayApps[0] && todayApps[0].minutes >= 30) nextStep = `Trim ${todayApps[0].name} by 15 minutes tomorrow to save ${fmtMin(15 * 7)} this week.`;
  else if (state.records.length && fs.todayMin < state.goals.dailyFocusMin) nextStep = `Complete one 25-minute focus session toward your ${fmtMin(state.goals.dailyFocusMin)} daily focus goal.`;
  else if (state.records.length) nextStep = "Log screen time daily to maintain consistent weekly progress.";

  return { todayMin, yestMin, weekSum, prevWeekSum, avgDaily, todayApps, todayCats, bestDay, heavyDay, recs, nextStep, wTotals, hasData: state.records.length > 0 };
}
EOF

cat << 'EOF' > src/components/LandingPage.tsx
import { Lock } from "lucide-react";
import { NavPage } from "../types";

export function LandingPage({ onNavigate }: { onNavigate: (p: NavPage) => void }) {
  return (
    <div className="min-h-screen bg-[#070b18] text-slate-100">
      <header className="sticky top-0 z-20 flex flex-wrap items-center justify-between gap-3 border-b border-slate-800 bg-[#070b18]/85 px-6 py-4 backdrop-blur">
        <div className="flex items-center gap-2 text-lg font-bold">
          <Lock className="h-5 w-5 text-violet-400" />
          <span className="bg-gradient-to-r from-violet-400 to-blue-400 bg-clip-text text-transparent">FocusLock</span>
        </div>
        <nav className="flex flex-wrap items-center gap-4 text-sm text-slate-300">
          <a href="#features" className="hover:text-white">Features</a>
          <a href="#how" className="hover:text-white">How It Works</a>
          <a href="#benefits" className="hover:text-white">Benefits</a>
          <a href="#faq" className="hover:text-white">FAQ</a>
          <button onClick={() => onNavigate("dashboard")} className="rounded-lg bg-gradient-to-r from-violet-600 to-blue-600 px-4 py-2 font-semibold text-white">
            Get Started
          </button>
        </nav>
      </header>

      <main className="mx-auto max-w-6xl px-6 py-12">
        <section className="py-10 text-center">
          <span className="rounded-full bg-violet-500/20 px-3 py-1 text-xs font-semibold text-violet-300">
            Smart Screen Time & Digital Wellbeing Portal
          </span>
          <h1 className="mt-4 text-4xl font-extrabold leading-tight sm:text-5xl">
            Take Control of Your <span className="bg-gradient-to-r from-violet-400 to-blue-400 bg-clip-text text-transparent">Screen Time</span>
          </h1>
          <p className="mx-auto mt-4 max-w-xl text-lg text-slate-400">
            Build healthier digital habits, reduce distractions, and focus on what matters.
          </p>
          <div className="mt-7 flex flex-wrap justify-center gap-3">
            <button onClick={() => onNavigate("dashboard")} className="rounded-xl bg-gradient-to-r from-violet-600 to-blue-600 px-6 py-3 font-semibold text-white shadow-lg">
              Get Started →
            </button>
            <button onClick={() => onNavigate("tracker")} className="rounded-xl border border-slate-700 bg-slate-900 px-6 py-3 font-semibold text-slate-200">
              Log Screen Time
            </button>
          </div>
        </section>

        <section id="features" className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {[
            ["Screen Time Tracker", "Manual app & category tracking, quick-add buttons, ±5m adjustments, and history."],
            ["Smart Insights", "Real-data charts, weekly comparisons, and rule-based Digital Habit Assistant tips."],
            ["Focus Timer", "Timestamp-accurate 25m, 45m, custom, and break timers that persist across refreshes."],
            ["4-Week Reduction Plan", "Mathematically stepped weekly targets compared against your real usage logs."],
            ["Reports & Backups", "Date-filtered reports, CSV export, and JSON backup export/import."],
            ["Distraction Manager", "Plan personal limits for distracting sites and log avoided distractions."],
          ].map(([t, d]) => (
            <div key={t} className="rounded-2xl border border-slate-800 bg-[#121b36] p-5">
              <h3 className="text-lg font-bold">{t}</h3>
              <p className="mt-2 text-sm text-slate-400">{d}</p>
            </div>
          ))}
        </section>

        <section id="how" className="mt-8 rounded-2xl border border-slate-800 bg-[#121b36] p-6">
          <h2 className="text-xl font-bold">How It Works</h2>
          <div className="mt-4 grid gap-4 sm:grid-cols-3 text-sm text-slate-300">
            <div><strong className="text-white">1. Log Daily Usage</strong><p className="mt-1 text-slate-400">Record app minutes and set realistic daily goals.</p></div>
            <div><strong className="text-white">2. Focus Deeply</strong><p className="mt-1 text-slate-400">Run 25m/45m focus sessions and track avoided distractions.</p></div>
            <div><strong className="text-white">3. Improve Weekly</strong><p className="mt-1 text-slate-400">Follow your 4-week plan and Smart Insights.</p></div>
          </div>
        </section>

        <section id="benefits" className="mt-6 rounded-2xl border border-slate-800 bg-[#121b36] p-6">
          <h2 className="text-xl font-bold">Benefits</h2>
          <div className="mt-4 grid gap-4 sm:grid-cols-3 text-sm text-slate-300">
            <div><strong className="text-white">Clear Awareness</strong><p className="mt-1 text-slate-400">See which apps and categories take up your day.</p></div>
            <div><strong className="text-white">Higher Concentration</strong><p className="mt-1 text-slate-400">Build consistent deep-work and study sessions.</p></div>
            <div><strong className="text-white">100% Private & Local</strong><p className="mt-1 text-slate-400">No paid APIs or external accounts—stored locally in your browser.</p></div>
          </div>
        </section>

        <section id="faq" className="mt-6 rounded-2xl border border-slate-800 bg-[#121b36] p-6">
          <h2 className="text-xl font-bold">FAQ</h2>
          <p className="mt-3 text-sm"><strong className="text-white">Where is my data stored?</strong><br /><span className="text-slate-400">In this browser's localStorage only. It does not automatically sync across devices; export JSON backups anytime.</span></p>
          <p className="mt-3 text-sm"><strong className="text-white">Can FocusLock block native mobile apps?</strong><br /><span className="text-slate-400">No. Standard web apps cannot block native apps or monitor device-wide usage. Distraction Manager works as a personal planning and avoidance log.</span></p>
        </section>

        <footer className="mt-10 text-center text-xs text-slate-500">
          FocusLock – Smart Screen Time & Digital Wellbeing Management Portal
        </footer>
      </main>
    </div>
  );
}
EOF

cat << 'EOF' > src/pages/PagesA.tsx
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
EOF

cat << 'EOF' > src/pages/PagesB.tsx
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
EOF

cat << 'EOF' > src/App.tsx
import { useEffect, useState } from "react";
import { FileBarChart2, Home, LayoutDashboard, Lightbulb, Lock, Settings, ShieldAlert, Smartphone, Target, Timer, TrendingDown, X } from "lucide-react";
import { AppState, NavPage } from "./types";
import { loadState, saveState, todayISO } from "./utils/storage";
import { LandingPage } from "./components/LandingPage";
import { DashboardView, InsightsView, TimerView, TrackerView } from "./pages/PagesA";
import { DistractionsView, GoalsView, PlanView, ReportsView, SettingsView } from "./pages/PagesB";

const NAV_ITEMS: { id: NavPage; label: string; Icon: typeof LayoutDashboard }[] = [
  { id: "dashboard", label: "Dashboard", Icon: LayoutDashboard },
  { id: "tracker", label: "Screen Time", Icon: Smartphone },
  { id: "insights", label: "Smart Insights", Icon: Lightbulb },
  { id: "timer", label: "Focus Timer", Icon: Timer },
  { id: "plan", label: "Reduction Plan", Icon: TrendingDown },
  { id: "goals", label: "Goals", Icon: Target },
  { id: "reports", label: "Reports", Icon: FileBarChart2 },
  { id: "distractions", label: "Distractions", Icon: ShieldAlert },
  { id: "settings", label: "Settings", Icon: Settings },
];

export default function App() {
  const [state, setState] = useState<AppState>(() => loadState());
  const [notice, setNotice] = useState("");

  useEffect(() => {
    saveState(state);
    document.documentElement.classList.toggle("dark", state.settings.theme === "dark");
  }, [state]);

  useEffect(() => {
    if (!state.timer.running || !state.timer.endAt) return;
    const tick = () => {
      setState((prev) => {
        if (!prev.timer.running || !prev.timer.endAt) return prev;
        const left = Math.max(0, Math.ceil((prev.timer.endAt - Date.now()) / 1000));
        if (left > 0) return { ...prev, timer: { ...prev.timer, remainingSec: left } };
        const t = prev.timer;
        const tok = `${t.mode}_${Math.round(t.durationSec / 60)}_${todayISO()}_${Math.floor(Date.now() / 2000)}`;
        let sessions = prev.sessions;
        if (!t.isBreak && t.completedToken !== tok) {
          sessions = [{
            id: "ses_" + Date.now(),
            mode: t.mode === "deep45" ? "Deep Work (45m)" : t.mode === "custom" ? `Custom (${Math.round(t.durationSec / 60)}m)` : "Focus (25m)",
            durationMin: Math.round(t.durationSec / 60),
            completedAt: new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" }),
            date: todayISO(),
          }, ...prev.sessions];
          if (prev.settings.notifications) setNotice("Focus session completed and saved!");
        } else if (t.isBreak && prev.settings.notifications) {
          setNotice("Break complete!");
        }
        return { ...prev, sessions, timer: { ...t, running: false, endAt: null, remainingSec: 0, completedToken: tok } };
      });
    };
    tick();
    const id = setInterval(tick, 500);
    return () => clearInterval(id);
  }, [state.timer.running, state.timer.endAt]);

  const setView = (view: NavPage) => setState((s) => ({ ...s, view }));

  if (state.view === "landing") return <LandingPage onNavigate={setView} />;

  return (
    <div className="flex min-h-screen bg-slate-100 text-slate-900 dark:bg-[#070b18] dark:text-slate-100">
      <aside className="sticky top-0 hidden h-screen w-60 flex-shrink-0 flex-col gap-1 border-r border-slate-200 bg-white p-3 dark:border-slate-800 dark:bg-[#0e152b] md:flex">
        <div className="mb-3 flex items-center justify-between px-2 py-1">
          <div className="flex items-center gap-2 font-bold"><Lock className="h-4 w-4 text-violet-400" /><span>FocusLock</span></div>
          <button onClick={() => setView("landing")} className="rounded-lg border border-slate-700 p-1.5" title="Landing Page"><Home className="h-3.5 w-3.5" /></button>
        </div>
        {NAV_ITEMS.map(({ id, label, Icon }) => (
          <button key={id} onClick={() => setView(id)} className={`flex items-center gap-2.5 rounded-xl px-3 py-2.5 text-left text-sm font-medium ${state.view === id ? "border border-violet-500/40 bg-violet-600/20 font-semibold text-violet-300" : "text-slate-500 hover:bg-slate-800/40 dark:text-slate-400"}`}>
            <Icon className="h-4 w-4" />{label}
          </button>
        ))}
      </aside>

      <main className="mx-auto w-full max-w-6xl flex-1 p-4 pb-24 md:p-6">
        {notice && (
          <div className="mb-4 flex items-center justify-between rounded-xl border border-emerald-500/40 bg-emerald-500/10 px-4 py-2.5 text-sm text-emerald-300">
            <span>{notice}</span><button onClick={() => setNotice("")}><X className="h-4 w-4" /></button>
          </div>
        )}
        {state.view === "dashboard" && <DashboardView state={state} onNav={setView} />}
        {state.view === "tracker" && <TrackerView state={state} onUpdate={setState} />}
        {state.view === "insights" && <InsightsView state={state} onNav={setView} />}
        {state.view === "timer" && <TimerView state={state} onUpdate={setState} />}
        {state.view === "plan" && <PlanView state={state} onUpdate={setState} />}
        {state.view === "goals" && <GoalsView state={state} onUpdate={setState} onNotice={setNotice} />}
        {state.view === "reports" && <ReportsView state={state} onReplace={setState} onNotice={setNotice} />}
        {state.view === "distractions" && <DistractionsView state={state} onUpdate={setState} />}
        {state.view === "settings" && <SettingsView state={state} onUpdate={setState} onReplace={setState} onNotice={setNotice} />}
      </main>

      <nav className="fixed bottom-0 left-0 right-0 z-30 flex gap-1 overflow-x-auto border-t border-slate-200 bg-white p-1.5 dark:border-slate-800 dark:bg-[#0e152b] md:hidden">
        {NAV_ITEMS.map(({ id, label, Icon }) => (
          <button key={id} onClick={() => setView(id)} className={`flex min-w-[70px] flex-col items-center gap-0.5 rounded-lg px-2 py-1.5 text-[11px] ${state.view === id ? "bg-violet-600/25 font-semibold text-violet-300" : "text-slate-400"}`}>
            <Icon className="h-4 w-4" />{label.split(" ")[0]}
          </button>
        ))}
      </nav>
    </div>
  );
}
EOF

cat << 'EOF' > src/main.tsx
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App";
import "./index.css";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App />
  </StrictMode>
);
EOF

cat << 'EOF' > README.md
# FocusLock – Smart Screen Time & Digital Wellbeing Management Portal

## Overview
FocusLock is a client-side digital wellbeing application built with React, TypeScript, Vite, Tailwind CSS, Recharts, and Lucide React. All statistics, charts, and recommendations are computed directly from real user logs stored in `localStorage`.

## Features
- Landing page + 9 navigation views (Dashboard, Screen Time Tracker, Smart Insights, Focus Timer, 4-Week Reduction Plan, Goals, Reports, Distraction Manager, Settings)
- Timestamp-accurate Focus Timer surviving page reloads
- Rule-based Smart Insights & Digital Habit Assistant (no external paid AI API required)
- CSV & JSON backup export/import + theme toggle + reset confirmation

## Run Locally
```bash
npm install
npm run dev
