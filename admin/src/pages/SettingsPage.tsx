import { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

interface AuditLogRow {
  id: string;
  screening_id: string;
  action: 'update' | 'delete';
  actor_email: string | null;
  created_at: string;
}

export function SettingsPage() {
  const [logs, setLogs] = useState<AuditLogRow[]>([]);
  const [logError, setLogError] = useState<string | null>(null);

  useEffect(() => {
    supabase
      .from('screening_audit_logs')
      .select('id, screening_id, action, actor_email, created_at')
      .order('created_at', { ascending: false })
      .limit(25)
      .then(({ data, error }) => {
        if (error) {
          setLogError('Run migration 006_audit_logs.sql in Supabase to enable audit logs.');
        } else {
          setLogs((data ?? []) as AuditLogRow[]);
        }
      });
  }, []);

  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-2xl font-bold">Settings &amp; Compliance</h1>
        <p className="text-sm text-[#52716B]">Clinical references, organization details, and Play Store links.</p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
        <div className="bg-white rounded-2xl p-6 border border-[#D5E4DF] space-y-2">
          <h2 className="font-bold text-base text-[#147D73]">Organization</h2>
          <div><strong>College:</strong> Ayya Nadar Janaki Ammal College</div>
          <div><strong>Departments:</strong> Physical Education &amp; Computer Applications (UG &amp; PG)</div>
          <div><strong>Developer:</strong> Try-It-Studio</div>
        </div>

        <div className="bg-white rounded-2xl p-6 border border-[#D5E4DF] space-y-2">
          <h2 className="font-bold text-base text-[#147D73]">Clinical &amp; Privacy</h2>
          <div><strong>Guideline:</strong> NICE NG246 WHtR bands + BMI ≥ 35 doctor advisory</div>
          <div><strong>Photo Storage:</strong> Zero cloud photo uploads (on-device only)</div>
          <div>
            <strong>Privacy Policy:</strong>{' '}
            <a href="/privacy.html" target="_blank" rel="noreferrer" className="text-[#147D73] underline font-mono">
              /privacy.html
            </a>
          </div>
          <div>
            <strong>Web Account Deletion:</strong>{' '}
            <a href="/delete-account.html" target="_blank" rel="noreferrer" className="text-[#147D73] underline font-mono">
              /delete-account.html
            </a>
          </div>
        </div>
      </div>

      <div className="bg-white rounded-2xl p-6 border border-[#D5E4DF] space-y-3">
        <div>
          <h2 className="font-bold text-base text-[#147D73]">Audit Log (Edits &amp; Deletes)</h2>
          <p className="text-xs text-[#52716B]">Automatically records who edited or deleted any screening record, and when.</p>
        </div>
        {logError ? (
          <div className="text-xs text-amber-700 bg-amber-50 border border-amber-200 rounded-xl p-3">
            {logError}
          </div>
        ) : logs.length === 0 ? (
          <div className="text-xs text-[#52716B]">No edits or deletions recorded yet.</div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="border-b border-[#D5E4DF] text-[#52716B]">
                <tr>
                  <th className="py-2 pr-3">When</th>
                  <th className="py-2 pr-3">Action</th>
                  <th className="py-2 pr-3">By</th>
                  <th className="py-2">Record ID</th>
                </tr>
              </thead>
              <tbody>
                {logs.map((l) => (
                  <tr key={l.id} className="border-b border-[#F1F7F5]">
                    <td className="py-2 pr-3 whitespace-nowrap">
                      {new Date(l.created_at).toLocaleString()}
                    </td>
                    <td className="py-2 pr-3 font-semibold uppercase">
                      <span
                        className={
                          l.action === 'delete' ? 'text-rose-600' : 'text-amber-700'
                        }
                      >
                        {l.action}
                      </span>
                    </td>
                    <td className="py-2 pr-3">{l.actor_email ?? 'Unknown'}</td>
                    <td className="py-2 font-mono">{l.screening_id.slice(0, 8)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
