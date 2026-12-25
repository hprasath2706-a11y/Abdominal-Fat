import { useState } from 'react';
import {
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
  BarChart,
  Bar,
  LineChart,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
} from 'recharts';
import {
  BAND_META,
  classifyWhtr,
  DateRangeFilter,
  filterByDate,
  isValidWhtr,
  ScreeningRow,
  WhtrBand,
} from '../lib/types';

export function AnalyticsPage({ rows }: { rows: ScreeningRow[] }) {
  const [dateRange, setDateRange] = useState<DateRangeFilter>('all');
  const datedRows = filterByDate(rows, dateRange);
  const validRows = datedRows.filter((r) => isValidWhtr(Number(r.whtr)));
  const total = validRows.length;

  const bandData = (Object.keys(BAND_META) as WhtrBand[]).map((b) => {
    const count = validRows.filter((r) => r.band === b).length;
    const pct = total > 0 ? ((count / total) * 100).toFixed(1) : '0.0';
    return {
      name: BAND_META[b].label,
      value: count,
      pct,
      color: BAND_META[b].color,
    };
  });

  const categoryData = ['student', 'staff', 'visitor'].map((c) => ({
    category: c[0].toUpperCase() + c.slice(1),
    count: validRows.filter((r) => r.category === c).length,
  }));

  const ageBuckets = [
    { label: '5–17', min: 5, max: 17 },
    { label: '18–25', min: 18, max: 25 },
    { label: '26–40', min: 26, max: 40 },
    { label: '41+', min: 41, max: 150 },
  ];

  const ageGenderData = ageBuckets.map((b) => {
    const inBucket = validRows.filter((r) => r.age >= b.min && r.age <= b.max);
    return {
      ageGroup: b.label,
      Male: inBucket.filter((r) => r.gender === 'male').length,
      Female: inBucket.filter((r) => r.gender === 'female').length,
      Other: inBucket.filter((r) => r.gender !== 'male' && r.gender !== 'female').length,
    };
  });

  const hourMap = new Map<string, number>();
  for (const r of validRows) {
    const d = new Date(r.created_at);
    const label = `${String(d.getHours()).padStart(2, '0')}:00`;
    hourMap.set(label, (hourMap.get(label) ?? 0) + 1);
  }
  const hourlyData = Array.from(hourMap.entries())
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([hour, count]) => ({ hour, count }));

  // Scan vs Tape Error Report (excludes manual-only records; includes & separately counts Invalid camera scans)
  const cameraScans = datedRows.filter(
    (r) => r.measurement_mode === 'camera_prototype',
  );
  const invalidCameraCount = cameraScans.filter(
    (r) => !isValidWhtr(Number(r.whtr)),
  ).length;
  const verifiedScans = cameraScans.filter(
    (r) => r.waist_cm_est != null && r.tape_waist_cm != null,
  );
  const avgAbsErrorCm =
    verifiedScans.length > 0
      ? verifiedScans.reduce(
          (sum, r) =>
            sum + Math.abs(Number(r.waist_cm_est) - Number(r.tape_waist_cm)),
          0,
        ) / verifiedScans.length
      : null;

  const bandComparableScans = verifiedScans.filter(
    (r) => r.height_cm != null && Number(r.height_cm) > 0,
  );
  const matchingBandCount = bandComparableScans.filter((r) => {
    const tapeWhtr = Number(r.tape_waist_cm) / Number(r.height_cm);
    return r.band === classifyWhtr(tapeWhtr);
  }).length;
  const matchingBandPct =
    bandComparableScans.length > 0
      ? (matchingBandCount / bandComparableScans.length) * 100
      : null;

  const enoughToCompare = validRows.length >= 5;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-bold">Analytics</h1>
        <select
          value={dateRange}
          onChange={(e) => setDateRange(e.target.value as DateRangeFilter)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm font-semibold text-[#183C38]"
        >
          <option value="all">All Dates</option>
          <option value="today">Today</option>
          <option value="week">This Week</option>
        </select>
      </div>

      {/* Scan vs Tape Error Report Card */}
      <div className="bg-white rounded-2xl border border-[#D5E4DF] p-5 flex flex-wrap items-center justify-between gap-4">
        <div>
          <h2 className="text-base font-bold text-[#183C38]">
            Camera Scan vs Manual Tape Report
          </h2>
          <p className="text-xs text-[#52716B]">
            Excludes manual-only records. Includes camera scans marked Invalid and counts them separately.
          </p>
        </div>
        <div className="flex flex-wrap gap-6">
          <div>
            <div className="text-xs text-[#52716B]">Verified Camera Scans</div>
            <div className="text-2xl font-extrabold text-[#183C38]">
              {verifiedScans.length}
            </div>
          </div>
          <div>
            <div className="text-xs text-[#52716B]">Avg Absolute Error</div>
            <div className="text-2xl font-extrabold text-[#147D73]">
              {avgAbsErrorCm != null ? `${avgAbsErrorCm.toFixed(1)} cm` : '—'}
            </div>
          </div>
          <div>
            <div className="text-xs text-[#52716B]">Matching Risk Bands</div>
            <div className="text-2xl font-extrabold text-[#183C38]">
              {matchingBandPct != null
                ? `${matchingBandPct.toFixed(0)}% (${matchingBandCount}/${bandComparableScans.length})`
                : '—'}
            </div>
          </div>
          <div>
            <div className="text-xs text-[#52716B]">Invalid Camera Scans</div>
            <div className="text-2xl font-extrabold text-amber-600">
              {invalidCameraCount}
            </div>
          </div>
        </div>
      </div>

      {validRows.length === 0 ? (
        <div className="bg-white rounded-2xl border border-[#D5E4DF] text-[#52716B] p-10 text-center">
          No valid data for this date range.
        </div>
      ) : (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <div className="bg-white rounded-2xl border border-[#D5E4DF] p-5">
            <h2 className="text-base font-bold mb-3">1. Result Donut (Counts &amp; %)</h2>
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
                      {bandData.map((e) => (
                        <Cell key={e.name} fill={e.color} />
                      ))}
                    </Pie>
                    <Tooltip />
                  </PieChart>
                </ResponsiveContainer>
              </div>
              <div className="space-y-2 text-xs">
                {bandData.map((b) => (
                  <div
                    key={b.name}
                    className="flex items-center justify-between p-2 rounded-lg bg-[#F1F7F5]"
                  >
                    <div className="flex items-center gap-2">
                      <span
                        className="w-2.5 h-2.5 rounded-full"
                        style={{ backgroundColor: b.color }}
                      />
                      <span className="font-medium">{b.name}</span>
                    </div>
                    <span className="font-bold">
                      {b.value} ({b.pct}%)
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </div>

          <div className="bg-white rounded-2xl border border-[#D5E4DF] p-5">
            <h2 className="text-base font-bold mb-3">2. Hourly Screenings</h2>
            <div className="h-56">
              <ResponsiveContainer width="100%" height="100%">
                <LineChart data={hourlyData}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#D5E4DF" />
                  <XAxis dataKey="hour" />
                  <YAxis allowDecimals={false} />
                  <Tooltip />
                  <Line type="monotone" dataKey="count" stroke="#147D73" strokeWidth={3} />
                </LineChart>
              </ResponsiveContainer>
            </div>
          </div>

          {!enoughToCompare ? (
            <div className="lg:col-span-2 bg-white rounded-2xl border border-[#D5E4DF] p-6 text-center text-sm text-[#52716B]">
              Category and Age &amp; Gender comparison charts will appear once there are at least 5 valid records in this date range.
            </div>
          ) : (
            <>
              <div className="bg-white rounded-2xl border border-[#D5E4DF] p-5">
                <h2 className="text-base font-bold mb-3">3. Category Breakdown</h2>
                <div className="h-60">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={categoryData}>
                      <CartesianGrid strokeDasharray="3 3" stroke="#D5E4DF" />
                      <XAxis dataKey="category" />
                      <YAxis allowDecimals={false} />
                      <Tooltip />
                      <Bar dataKey="count" fill="#147D73" radius={[8, 8, 0, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              </div>

              <div className="bg-white rounded-2xl border border-[#D5E4DF] p-5">
                <h2 className="text-base font-bold mb-3">4. Age &amp; Gender Stacked Bar</h2>
                <div className="h-60">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={ageGenderData}>
                      <CartesianGrid strokeDasharray="3 3" stroke="#D5E4DF" />
                      <XAxis dataKey="ageGroup" />
                      <YAxis allowDecimals={false} />
                      <Tooltip />
                      <Legend />
                      <Bar dataKey="Male" stackId="a" fill="#147D73" />
                      <Bar dataKey="Female" stackId="a" fill="#E5A65A" />
                      <Bar dataKey="Other" stackId="a" fill="#94A3B8" />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              </div>
            </>
          )}
        </div>
      )}
    </div>
  );
}
