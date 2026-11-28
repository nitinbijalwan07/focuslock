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
