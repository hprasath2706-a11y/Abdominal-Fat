import { useState } from 'react';
import { Activity, AlertTriangle, RefreshCw, Users } from 'lucide-react';
import {
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
  Tooltip,
} from 'recharts';
import {
  BAND_META,
  DateRangeFilter,
  filterByDate,
  isValidWhtr,
  ScreeningRow,
  WhtrBand,
} from '../lib/types';

export function DashboardPage({
  rows,
  onRefresh,
}: {
  rows: ScreeningRow[];
  onRefresh?: () => void;
}) {
  const [dateRange, setDateRange] = useState<DateRangeFilter>('all');
  const datedRows = filterByDate(rows, dateRange);
  const validRows = datedRows.filter((r) => isValidWhtr(Number(r.whtr)));
  const total = validRows.length;
  const avgWhtr =
    total > 0 ? validRows.reduce((s, r) => s + Number(r.whtr), 0) / total : 0;
  const atRiskCount = validRows.filter((r) => Number(r.whtr) >= 0.5).length;
  const pctAtRisk = total > 0 ? (atRiskCount / total) * 100 : 0;

  const bandData = (Object.keys(BAND_META) as WhtrBand[]).map((b) => {
    const count = validRows.filter((r) => r.band === b).length;
    const pct = total > 0 ? ((count / total) * 100).toFixed(1) : '0.0';
    return {
      band: b,
      name: BAND_META[b].label,
      value: count,
      pct,
      color: BAND_META[b].color,
    };
  });

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-[#183C38]">Exhibition Dashboard</h1>
          <p className="text-sm text-[#52716B]">
            Ayya Nadar Janaki Ammal College · NICE NG246 Screening
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <select
            value={dateRange}
            onChange={(e) => setDateRange(e.target.value as DateRangeFilter)}
            className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm font-semibold text-[#183C38]"
          >
            <option value="all">All Dates</option>
            <option value="today">Today</option>
            <option value="week">This Week</option>
          </select>
          {onRefresh && (
            <button
              onClick={onRefresh}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-white border border-[#D5E4DF] text-sm font-semibold text-[#147D73] hover:bg-[#DCECE8]"
            >
              <RefreshCw className="w-4 h-4" />
              Refresh
            </button>
          )}
        </div>
      </div>

      {/* Top KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white rounded-2xl p-5 border border-[#D5E4DF] flex items-center justify-between">
          <div>
            <div className="text-sm text-[#52716B]">Valid Screenings</div>
            <div className="text-3xl font-extrabold mt-1 text-[#183C38]">{total}</div>
          </div>
          <div className="w-11 h-11 rounded-xl bg-[#DCECE8] text-[#147D73] flex items-center justify-center">
            <Users className="w-5 h-5" />
          </div>
        </div>
        <div className="bg-white rounded-2xl p-5 border border-[#D5E4DF] flex items-center justify-between">
          <div>
            <div className="text-sm text-[#52716B]">Average WHtR</div>
            <div className="text-3xl font-extrabold mt-1 text-[#147D73]">
              {total > 0 ? avgWhtr.toFixed(2) : '—'}
            </div>
          </div>
          <div className="w-11 h-11 rounded-xl bg-[#DCECE8] text-[#147D73] flex items-center justify-center">
            <Activity className="w-5 h-5" />
          </div>
        </div>
        <div className="bg-white rounded-2xl p-5 border border-[#D5E4DF] flex items-center justify-between">
          <div>
            <div className="text-sm text-[#52716B]">% at 0.50 or Above</div>
            <div className="text-3xl font-extrabold mt-1 text-[#E5A65A]">
              {total > 0 ? `${pctAtRisk.toFixed(1)}%` : '—'}
            </div>
          </div>
          <div className="w-11 h-11 rounded-xl bg-[#E5A65A]/15 text-[#E5A65A] flex items-center justify-center">
            <AlertTriangle className="w-5 h-5" />
          </div>
        </div>
      </div>

      {total === 0 ? (
        <div className="bg-white rounded-2xl p-10 text-center border border-[#D5E4DF] text-[#52716B]">
          No valid screening records for this date range.
        </div>
      ) : (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          {/* Result Distribution Donut + Band Counts & % */}
          <div className="bg-white rounded-2xl p-5 border border-[#D5E4DF]">
            <h2 className="text-base font-bold mb-3">Result Distribution</h2>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 items-center">
              <div className="h-56">
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie
                      data={bandData}
                      dataKey="value"
                      nameKey="name"
                      innerRadius={50}
                      outerRadius={80}
                    >
                      {bandData.map((entry) => (
                        <Cell key={entry.name} fill={entry.color} />
                      ))}
                    </Pie>
                    <Tooltip />
                  </PieChart>
                </ResponsiveContainer>
              </div>
              <div className="space-y-2.5 text-sm">
                {bandData.map((b) => (
                  <div
                    key={b.band}
                    className="flex items-center justify-between p-2 rounded-xl bg-[#F1F7F5]"
                  >
                    <div className="flex items-center gap-2">
                      <span
                        className="w-3 h-3 rounded-full shrink-0"
                        style={{ backgroundColor: b.color }}
                      />
                      <span className="font-medium text-[#183C38]">{b.name}</span>
                    </div>
                    <span className="font-bold text-[#183C38]">
                      {b.value} ({b.pct}%)
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </div>

          {/* Recent Screenings (Participant IDs instead of names) */}
          <div className="bg-white rounded-2xl border border-[#D5E4DF] overflow-x-auto">
            <div className="px-5 py-3.5 border-b border-[#D5E4DF] font-bold text-sm text-[#183C38]">
              Recent Valid Screenings (IDs Only)
            </div>
            <table className="w-full text-left text-sm">
              <thead className="bg-[#DCECE8] text-xs uppercase text-[#183C38]">
                <tr>
                  <th className="p-3">Participant ID</th>
                  <th className="p-3">Category</th>
                  <th className="p-3">WHtR</th>
                  <th className="p-3">Band</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#D5E4DF]">
                {validRows.slice(0, 6).map((r) => (
                  <tr key={r.id}>
                    <td className="p-3 font-mono text-xs font-semibold">
                      #{r.id.slice(0, 8)}
                    </td>
                    <td className="p-3 capitalize">{r.category}</td>
                    <td className="p-3 font-bold">{Number(r.whtr).toFixed(2)}</td>
                    <td className="p-3">
                      <span
                        className={`px-2.5 py-0.5 rounded-full text-xs font-semibold ${
                          BAND_META[r.band].bg
                        }`}
                      >
                        {BAND_META[r.band].label}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
