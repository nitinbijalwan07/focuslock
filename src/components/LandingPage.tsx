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
