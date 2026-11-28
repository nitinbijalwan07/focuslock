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
