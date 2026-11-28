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
