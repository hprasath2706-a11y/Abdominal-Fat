import { useMemo, useState } from 'react';
import { Download, Ruler, Trash2 } from 'lucide-react';
import { supabase } from '../lib/supabase';
import { BAND_META, isValidWhtr, ScreeningRow } from '../lib/types';

export function ParticipantsPage({
  rows,
  onRefresh,
}: {
  rows: ScreeningRow[];
  onRefresh?: () => Promise<void>;
}) {
  const [search, setSearch] = useState('');
  const [category, setCategory] = useState('all');
  const [band, setBand] = useState('all');
  const [gender, setGender] = useState('all');
  const [mode, setMode] = useState('all');
  const [validity, setValidity] = useState<'all' | 'valid' | 'invalid'>('all');
  const [includeNamesInCsv, setIncludeNamesInCsv] = useState(false);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return rows.filter((r) => {
      const valid = isValidWhtr(Number(r.whtr));
      if (
        q &&
        !r.subject_name.toLowerCase().includes(q) &&
        !r.id.toLowerCase().includes(q)
      ) {
        return false;
      }
      if (category !== 'all' && r.category !== category) return false;
      if (band !== 'all' && r.band !== band) return false;
      if (gender !== 'all' && r.gender !== gender) return false;
      if (mode !== 'all' && r.measurement_mode !== mode) return false;
      if (validity === 'valid' && !valid) return false;
      if (validity === 'invalid' && valid) return false;
      return true;
    });
  }, [rows, search, category, band, gender, mode, validity]);

  const exportCsv = () => {
    const headers = [
      'Participant ID',
      ...(includeNamesInCsv ? ['Name'] : []),
      'Age',
      'Gender',
      'Category',
      'Height (cm)',
      'Weight (kg)',
      'Est Waist (cm)',
      'Tape Waist (cm)',
      'WHtR',
      'BMI',
      'Status',
      'Mode',
      'Recorded At',
    ];
    const escape = (v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`;
    const lines = [
      headers.join(','),
      ...filtered.map((r) =>
        [
          r.id.slice(0, 8),
          ...(includeNamesInCsv ? [r.subject_name] : []),
          r.age,
          r.gender,
          r.category,
          r.height_cm ?? '',
          r.weight_kg ?? '',
          r.waist_cm_est ?? '',
          r.tape_waist_cm ?? '',
          r.whtr,
          r.bmi ?? '',
          isValidWhtr(Number(r.whtr)) ? BAND_META[r.band].label : 'Invalid',
          r.measurement_mode,
          r.created_at,
        ]
          .map(escape)
          .join(','),
      ),
    ];
    const blob = new Blob([lines.join('\n')], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `whtr-participants-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleDelete = async (r: ScreeningRow) => {
    const ok = window.confirm(
      `Permanently delete screening #${r.id.slice(0, 8)} (${r.subject_name})? This cannot be undone.`,
    );
    if (!ok) return;
    setBusyId(r.id);
    setError(null);
    try {
      const { error: delErr } = await supabase
        .from('screenings')
        .delete()
        .eq('id', r.id);
      if (delErr) throw delErr;
      await onRefresh?.();
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusyId(null);
    }
  };

  const handleEnterTape = async (r: ScreeningRow) => {
    const val = window.prompt(
      `Enter manual tape waist (cm) for #${r.id.slice(0, 8)}:`,
      r.tape_waist_cm != null ? String(r.tape_waist_cm) : '',
    );
    if (val === null) return;
    const num = Number(val.trim());
    if (!Number.isFinite(num) || num < 30 || num > 250) {
      setError('Enter a valid tape waist between 30 and 250 cm.');
      return;
    }
    setBusyId(r.id);
    setError(null);
    try {
      const { error: upErr } = await supabase
        .from('screenings')
        .update({ tape_waist_cm: num })
        .eq('id', r.id);
      if (upErr) throw upErr;
      await onRefresh?.();
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusyId(null);
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold">Participants ({filtered.length})</h1>
          <p className="text-sm text-[#52716B]">
            Search, filter, record tape verification, or export CSV (names omitted by default).
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-3">
          <label className="flex items-center gap-1.5 text-xs font-medium text-[#52716B]">
            <input
              type="checkbox"
              checked={includeNamesInCsv}
              onChange={(e) => setIncludeNamesInCsv(e.target.checked)}
              className="accent-[#147D73]"
            />
            Include Names in CSV
          </label>
          <button
            onClick={exportCsv}
            disabled={filtered.length === 0}
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-[#147D73] text-white text-sm font-semibold disabled:opacity-40"
          >
            <Download className="w-4 h-4" />
            Export CSV
          </button>
        </div>
      </div>

      {error && (
        <div className="p-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-sm">
          {error}
        </div>
      )}

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-6 gap-3">
        <input
          type="text"
          placeholder="Search name or ID..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        />
        <select
          value={category}
          onChange={(e) => setCategory(e.target.value)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        >
          <option value="all">All Categories</option>
          <option value="student">Student</option>
          <option value="staff">Staff</option>
          <option value="visitor">Visitor</option>
        </select>
        <select
          value={gender}
          onChange={(e) => setGender(e.target.value)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        >
          <option value="all">All Genders</option>
          <option value="male">Male</option>
          <option value="female">Female</option>
          <option value="other">Other</option>
        </select>
        <select
          value={band}
          onChange={(e) => setBand(e.target.value)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        >
          <option value="all">All WHtR Bands</option>
          <option value="below_range">Below range</option>
          <option value="healthy">Healthy</option>
          <option value="increased_risk">Increased risk</option>
          <option value="high_risk">High risk</option>
        </select>
        <select
          value={mode}
          onChange={(e) => setMode(e.target.value)}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        >
          <option value="all">All Modes</option>
          <option value="camera_prototype">Camera (Prototype)</option>
          <option value="manual_tape">Manual Tape</option>
        </select>
        <select
          value={validity}
          onChange={(e) => setValidity(e.target.value as 'all' | 'valid' | 'invalid')}
          className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-2 text-sm"
        >
          <option value="all">All Records</option>
          <option value="valid">Valid (0.30–0.80)</option>
          <option value="invalid">Invalid (&lt;0.30 or &gt;0.80)</option>
        </select>
      </div>

      <div className="bg-white rounded-2xl border border-[#D5E4DF] overflow-x-auto">
        {filtered.length === 0 ? (
          <div className="p-8 text-center text-sm text-[#52716B]">
            No matching participants found.
          </div>
        ) : (
          <table className="w-full text-left text-sm whitespace-nowrap">
            <thead className="bg-[#DCECE8] text-xs uppercase text-[#183C38]">
              <tr>
                <th className="p-3">ID / Name</th>
                <th className="p-3">Age / Gender</th>
                <th className="p-3">Height</th>
                <th className="p-3">Weight</th>
                <th className="p-3">Scan Waist</th>
                <th className="p-3">Tape Waist</th>
                <th className="p-3">WHtR</th>
                <th className="p-3">BMI</th>
                <th className="p-3">Status</th>
                <th className="p-3">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#D5E4DF]">
              {filtered.map((r) => {
                const valid = isValidWhtr(Number(r.whtr));
                return (
                  <tr key={r.id} className="hover:bg-[#F1F7F5]">
                    <td className="p-3">
                      <div className="font-semibold">{r.subject_name}</div>
                      <div className="text-[11px] font-mono text-[#52716B]">
                        #{r.id.slice(0, 8)} · {r.category}
                      </div>
                    </td>
                    <td className="p-3">
                      {r.age} · {r.gender}
                    </td>
                    <td className="p-3">
                      {r.height_cm != null ? `${Number(r.height_cm).toFixed(1)} cm` : '—'}
                    </td>
                    <td className="p-3">
                      {r.weight_kg != null ? `${Number(r.weight_kg).toFixed(1)} kg` : '—'}
                    </td>
                    <td className="p-3 font-semibold">
                      {r.waist_cm_est != null ? `${Number(r.waist_cm_est).toFixed(1)} cm` : '—'}
                    </td>
                    <td className="p-3">
                      {r.tape_waist_cm != null ? (
                        <span className="font-semibold text-[#147D73]">
                          {Number(r.tape_waist_cm).toFixed(1)} cm
                        </span>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td className="p-3 font-bold text-[#147D73]">
                      {Number(r.whtr).toFixed(2)}
                    </td>
                    <td className="p-3">
                      {r.bmi != null ? (
                        <span className={Number(r.bmi) >= 35 ? 'text-rose-700 font-bold' : ''}>
                          {Number(r.bmi).toFixed(1)}
                        </span>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td className="p-3">
                      {!valid ? (
                        <span className="px-2.5 py-0.5 rounded-full text-xs font-semibold bg-rose-100 text-rose-800">
                          Invalid
                        </span>
                      ) : (
                        <span
                          className={`px-2.5 py-0.5 rounded-full text-xs font-semibold ${
                            BAND_META[r.band].bg
                          }`}
                        >
                          {BAND_META[r.band].label}
                        </span>
                      )}
                    </td>
                    <td className="p-3">
                      <div className="flex items-center gap-1.5">
                        {r.measurement_mode === 'camera_prototype' && (
                          <button
                            onClick={() => handleEnterTape(r)}
                            disabled={busyId === r.id}
                            title="Enter Tape Waist (cm)"
                            className="p-1.5 rounded-lg border border-[#D5E4DF] text-[#147D73] hover:bg-[#DCECE8]"
                          >
                            <Ruler className="w-4 h-4" />
                          </button>
                        )}
                        <button
                          onClick={() => handleDelete(r)}
                          disabled={busyId === r.id}
                          title="Delete Record"
                          className="p-1.5 rounded-lg border border-rose-200 text-rose-600 hover:bg-rose-50"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
}
