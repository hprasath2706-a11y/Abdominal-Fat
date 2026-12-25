import { useState } from 'react';
import { FeedbackRow } from '../lib/types';

export function FeedbackPage({ rows }: { rows: FeedbackRow[] }) {
  const [filterRating, setFilterRating] = useState<'all' | '5' | '4' | 'low'>('all');

  const avg =
    rows.length > 0
      ? (rows.reduce((s, r) => s + r.rating, 0) / rows.length).toFixed(1)
      : '—';

  const visible = rows.filter((r) => {
    if (filterRating === '5') return r.rating === 5;
    if (filterRating === '4') return r.rating === 4;
    if (filterRating === 'low') return r.rating <= 3;
    return true;
  });

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold">Feedback ({visible.length})</h1>
          <p className="text-sm text-[#52716B]">Participant ratings and suggestions.</p>
        </div>
        <div className="flex items-center gap-2">
          <select
            value={filterRating}
            onChange={(e) => setFilterRating(e.target.value as 'all' | '5' | '4' | 'low')}
            className="bg-white border border-[#D5E4DF] rounded-xl px-3 py-1.5 text-sm"
          >
            <option value="all">All Ratings</option>
            <option value="5">5 Stars</option>
            <option value="4">4 Stars</option>
            <option value="low">3 Stars &amp; Below</option>
          </select>
          <span className="px-3 py-1.5 rounded-full bg-[#DCECE8] text-[#147D73] text-sm font-semibold">
            Avg: {avg} / 5
          </span>
        </div>
      </div>

      {visible.length === 0 ? (
        <div className="bg-white rounded-2xl p-8 text-center border border-[#D5E4DF] text-sm text-[#52716B]">
          No feedback matching this filter.
        </div>
      ) : (
        <div className="bg-white rounded-2xl border border-[#D5E4DF] divide-y divide-[#D5E4DF]">
          {visible.map((f) => (
            <div key={f.id} className="p-4 flex flex-wrap justify-between gap-2">
              <div>
                <div className="font-bold text-[#E5A65A]">
                  {'★'.repeat(f.rating)}
                  {'☆'.repeat(5 - f.rating)}
                </div>
                <p className="text-sm mt-1 text-[#183C38]">
                  {f.comment || 'No comment provided.'}
                </p>
              </div>
              <span className="text-xs text-[#52716B]">
                {new Date(f.created_at).toLocaleString()}
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
