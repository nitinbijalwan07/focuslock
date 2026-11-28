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
