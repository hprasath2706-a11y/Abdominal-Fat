export type WhtrBand = 'below_range' | 'healthy' | 'increased_risk' | 'high_risk';

export interface ScreeningRow {
  id: string;
  subject_name: string;
  age: number;
  gender: 'male' | 'female' | 'other' | 'prefer_not_to_say';
  category: 'student' | 'staff' | 'visitor';
  height_cm: number | null;
  weight_kg: number | null;
  bmi: number | null;
  whtr: number;
  waist_cm_est: number | null;
  tape_waist_cm?: number | null;
  band: WhtrBand;
  measurement_mode: 'camera_prototype' | 'manual_tape';
  created_at: string;
}

export interface ProfileRow {
  id: string;
  email: string | null;
  role: 'guest' | 'user' | 'team' | 'admin';
  created_at: string;
}

export interface FeedbackRow {
  id: string;
  rating: number;
  comment: string | null;
  created_at: string;
}

export interface ProjectorStats {
  total_screenings: number;
  average_whtr: number | null;
  pct_at_or_above_050: number | null;
  min_group_size: number;
  bands: Record<string, number | null>;
  categories: Record<string, number | null>;
}

export type DateRangeFilter = 'today' | 'week' | 'all';

export const filterByDate = <T extends { created_at: string }>(
  rows: T[],
  range: DateRangeFilter,
): T[] => {
  if (range === 'all') return rows;
  const now = new Date();
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  if (range === 'today') {
    return rows.filter((r) => new Date(r.created_at) >= startOfToday);
  }
  const startOfWeek = new Date(startOfToday);
  startOfWeek.setDate(startOfToday.getDate() - 6);
  return rows.filter((r) => new Date(r.created_at) >= startOfWeek);
};

export const isValidWhtr = (whtr: number): boolean => whtr >= 0.3 && whtr <= 0.8;

export const classifyWhtr = (whtr: number): WhtrBand => {
  if (whtr < 0.4) return 'below_range';
  if (whtr < 0.5) return 'healthy';
  if (whtr < 0.6) return 'increased_risk';
  return 'high_risk';
};

export const BAND_META: Record<WhtrBand, { label: string; color: string; bg: string }> = {
  below_range: { label: 'Below range', color: '#64748B', bg: 'bg-slate-100 text-slate-700' },
  healthy: { label: 'Healthy', color: '#15803D', bg: 'bg-emerald-100 text-emerald-800' },
  increased_risk: { label: 'Increased risk', color: '#D97706', bg: 'bg-amber-100 text-amber-800' },
  high_risk: { label: 'High risk', color: '#DC2626', bg: 'bg-rose-100 text-rose-800' },
};
