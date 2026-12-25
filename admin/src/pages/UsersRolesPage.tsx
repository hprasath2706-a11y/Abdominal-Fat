import { useState } from 'react';
import { supabase } from '../lib/supabase';
import { ProfileRow } from '../lib/types';

interface Props {
  profiles: ProfileRow[];
  onRefresh: () => Promise<void>;
}

export function UsersRolesPage({ profiles, onRefresh }: Props) {
  const [search, setSearch] = useState('');
  const [busyId, setBusyId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const visible = profiles.filter((p) => {
    if (p.role === 'guest') return false;
    const q = search.trim().toLowerCase();
    return !q || (p.email ?? '').toLowerCase().includes(q);
  });

  const toggleTeam = async (p: ProfileRow) => {
    setBusyId(p.id);
    setError(null);
    try {
      const makeTeam = p.role !== 'team';
      const { error: rpcErr } = await supabase.rpc('assign_team_role', {
        target_user_id: p.id,
        make_team: makeTeam,
      });
      if (rpcErr) throw rpcErr;
      await onRefresh();
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusyId(null);
    }
  };

  const teamCount = profiles.filter((p) => p.role === 'team').length;
  const adminCount = profiles.filter((p) => p.role === 'admin').length;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold">Users and Roles</h1>
          <p className="text-sm text-[#52716B]">
            Only admins can assign or revoke the <strong>Team</strong> role.
          </p>
        </div>
        <div className="flex gap-2 text-xs font-semibold">
          <span className="px-3 py-1.5 rounded-full bg-[#DCECE8] text-[#147D73]">
            Team: {teamCount}
          </span>
          <span className="px-3 py-1.5 rounded-full bg-[#183C38] text-white">
            Admins: {adminCount}
          </span>
        </div>
      </div>

      <input
        type="text"
        placeholder="Search user email..."
        value={search}
        onChange={(e) => setSearch(e.target.value)}
        className="w-full max-w-md bg-white border border-[#D5E4DF] rounded-xl text-[#183C38] px-3 py-2 text-sm"
      />

      {error && (
        <div className="p-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-sm">
          {error}
        </div>
      )}

      <div className="bg-white rounded-2xl border border-[#D5E4DF] text-[#183C38] border border-[#147D73]/15 divide-y divide-[#147D73]/10">
        {visible.length === 0 ? (
          <div className="p-8 text-center text-sm text-[#52716B]">
            No registered users found.
          </div>
        ) : (
          visible.map((p) => (
            <div key={p.id} className="p-4 flex flex-wrap items-center justify-between gap-3">
              <div>
                <div className="font-semibold">{p.email ?? p.id}</div>
                <div className="text-xs text-[#52716B] uppercase font-semibold">
                  Role: {p.role}
                </div>
              </div>
              {p.role === 'admin' ? (
                <span className="px-3 py-1 rounded-full bg-[#12302E] text-white text-xs font-semibold">
                  Admin (Protected)
                </span>
              ) : (
                <button
                  onClick={() => toggleTeam(p)}
                  disabled={busyId === p.id}
                  className={`px-4 py-2 rounded-xl text-xs font-semibold ${
                    p.role === 'team'
                      ? 'border border-[#147D73] text-[#147D73]'
                      : 'bg-[#147D73] text-white'
                  }`}
                >
                  {busyId === p.id
                    ? 'Updating...'
                    : p.role === 'team'
                      ? 'Revoke Team Role'
                      : 'Assign Team Role'}
                </button>
              )}
            </div>
          ))
        )}
      </div>
    </div>
  );
}
