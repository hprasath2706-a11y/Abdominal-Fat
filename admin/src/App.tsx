import { useCallback, useEffect, useState } from 'react';
import { AdminPage, SidebarLayout } from './components/SidebarLayout';
import { supabase } from './lib/supabase';
import { FeedbackRow, ProfileRow, ScreeningRow } from './lib/types';
import { AnalyticsPage } from './pages/AnalyticsPage';
import { DashboardPage } from './pages/DashboardPage';
import { FeedbackPage } from './pages/FeedbackPage';
import { LoginPage } from './pages/LoginPage';
import { ParticipantsPage } from './pages/ParticipantsPage';
import { SettingsPage } from './pages/SettingsPage';
import { UsersRolesPage } from './pages/UsersRolesPage';

export function App() {
  const [authorized, setAuthorized] = useState<boolean | null>(null);
  const [sessionNotice, setSessionNotice] = useState<string | null>(null);
  const [page, setPage] = useState<AdminPage>('dashboard');
  const [screenings, setScreenings] = useState<ScreeningRow[]>([]);
  const [feedback, setFeedback] = useState<FeedbackRow[]>([]);
  const [profiles, setProfiles] = useState<ProfileRow[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [sRes, fRes, pRes] = await Promise.all([
        supabase.from('screenings').select('*').order('created_at', { ascending: false }),
        supabase.from('feedback').select('*').order('created_at', { ascending: false }),
        supabase.from('profiles').select('*').order('created_at', { ascending: false }),
      ]);
      if (sRes.error) throw sRes.error;
      if (fRes.error) throw fRes.error;
      if (pRes.error) throw pRes.error;
      setScreenings((sRes.data ?? []) as ScreeningRow[]);
      setFeedback((fRes.data ?? []) as FeedbackRow[]);
      setProfiles((pRes.data ?? []) as ProfileRow[]);
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setLoading(false);
    }
  }, []);

  const checkAdminSession = useCallback(async () => {
    const { data } = await supabase.auth.getSession();
    const user = data.session?.user;
    if (!user) {
      setAuthorized(false);
      return;
    }
    const { data: prof } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single();
    if (prof?.role === 'admin') {
      setAuthorized(true);
      await loadData();
    } else {
      await supabase.auth.signOut();
      setAuthorized(false);
    }
  }, [loadData]);

  useEffect(() => {
    checkAdminSession();
  }, [checkAdminSession]);

  // Auto-logout after 15 minutes of inactivity
  useEffect(() => {
    if (!authorized) return;
    const INACTIVITY_MS = 15 * 60 * 1000;
    let timer: ReturnType<typeof setTimeout>;
    const resetTimer = () => {
      clearTimeout(timer);
      timer = setTimeout(async () => {
        await supabase.auth.signOut();
        setSessionNotice('Logged out after 15 minutes of inactivity.');
        setAuthorized(false);
      }, INACTIVITY_MS);
    };
    const events = ['mousemove', 'mousedown', 'keydown', 'scroll', 'touchstart'] as const;
    events.forEach((ev) => window.addEventListener(ev, resetTimer, { passive: true }));
    resetTimer();
    return () => {
      clearTimeout(timer);
      events.forEach((ev) => window.removeEventListener(ev, resetTimer));
    };
  }, [authorized]);

  if (authorized === null) {
    return (
      <div className="min-h-screen flex items-center justify-center text-[#52716B]">
        Loading Admin Portal...
      </div>
    );
  }

  if (!authorized) {
    return (
      <LoginPage
        notice={sessionNotice}
        onSuccess={() => {
          setSessionNotice(null);
          checkAdminSession();
        }}
      />
    );
  }

  return (
    <SidebarLayout
      active={page}
      onSelect={setPage}
      onLogout={async () => {
        await supabase.auth.signOut();
        setAuthorized(false);
      }}
    >
      {error && (
        <div className="mb-4 p-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-sm">
          {error}
        </div>
      )}
      {loading ? (
        <div className="p-10 text-center text-[#52716B]">Loading data...</div>
      ) : (
        <>
          {page === 'dashboard' && (
            <DashboardPage rows={screenings} onRefresh={loadData} />
          )}
          {page === 'participants' && (
            <ParticipantsPage rows={screenings} onRefresh={loadData} />
          )}
          {page === 'analytics' && <AnalyticsPage rows={screenings} />}
          {page === 'feedback' && <FeedbackPage rows={feedback} />}
          {page === 'users' && (
            <UsersRolesPage profiles={profiles} onRefresh={loadData} />
          )}
          {page === 'settings' && <SettingsPage />}
        </>
      )}
    </SidebarLayout>
  );
}

export default App;
