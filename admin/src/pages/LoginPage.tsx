import { useState } from 'react';
import { supabase } from '../lib/supabase';

export function LoginPage({
  onSuccess,
  notice,
}: {
  onSuccess: () => void;
  notice?: string | null;
}) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(notice ?? null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const { data, error: signErr } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });
      if (signErr) throw signErr;
      if (!data.user) throw new Error('Authentication failed.');

      const { data: profile, error: profErr } = await supabase
        .from('profiles')
        .select('role')
        .eq('id', data.user.id)
        .single();

      if (profErr || profile?.role !== 'admin') {
        await supabase.auth.signOut();
        throw new Error('Access denied. Admin privileges are required.');
      }
      onSuccess();
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err));
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center p-6 bg-[#F1F7F5] text-[#183C38]">
      <form
        onSubmit={handleSubmit}
        className="w-full max-w-md bg-white rounded-2xl border border-[#D5E4DF] p-8 space-y-5 shadow-sm"
      >
        <div className="text-center space-y-1">
          <img src="/app_logo.png" alt="App Logo" className="w-16 h-16 mx-auto rounded-2xl shadow-sm" />
          <h1 className="text-2xl font-bold pt-2 text-[#183C38]">Admin Portal</h1>
          <p className="text-sm text-[#52716B]">ANJAC · Powered by Try-It-Studio</p>
        </div>

        <div className="space-y-3">
          <div>
            <label className="block text-sm font-semibold text-[#183C38] mb-1">Admin Email</label>
            <input
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full border border-[#D5E4DF] rounded-xl px-3.5 py-2.5 bg-[#F1F7F5] text-[#183C38] focus:outline-none focus:border-[#147D73]"
            />
          </div>
          <div>
            <label className="block text-sm font-semibold text-[#183C38] mb-1">Password</label>
            <input
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full border border-[#D5E4DF] rounded-xl px-3.5 py-2.5 bg-[#F1F7F5] text-[#183C38] focus:outline-none focus:border-[#147D73]"
            />
          </div>
        </div>

        {error && (
          <div className="p-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-sm">
            {error}
          </div>
        )}

        <button
          type="submit"
          disabled={busy}
          className="w-full min-h-[48px] rounded-xl bg-[#147D73] text-white font-semibold disabled:opacity-50"
        >
          {busy ? 'Signing in...' : 'Sign In'}
        </button>

        <p className="text-xs text-center text-[#52716B]">
          Admin accounts are provisioned by department administrators only.
        </p>
      </form>
    </div>
  );
}
