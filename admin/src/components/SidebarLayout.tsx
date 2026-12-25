import { useState } from 'react';
import {
  LayoutDashboard,
  Users,
  BarChart3,
  MessageSquare,
  ShieldCheck,
  Settings,
  LogOut,
  Menu,
  X,
} from 'lucide-react';

export type AdminPage =
  | 'dashboard'
  | 'participants'
  | 'analytics'
  | 'feedback'
  | 'users'
  | 'settings';

interface Props {
  active: AdminPage;
  onSelect: (p: AdminPage) => void;
  onLogout: () => void;
  children: React.ReactNode;
}

const NAV_ITEMS: {
  id: AdminPage;
  label: string;
  icon: React.ComponentType<{ className?: string }>;
}[] = [
  { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { id: 'participants', label: 'Participants', icon: Users },
  { id: 'analytics', label: 'Analytics', icon: BarChart3 },
  { id: 'feedback', label: 'Feedback', icon: MessageSquare },
  { id: 'users', label: 'Users & Roles', icon: ShieldCheck },
  { id: 'settings', label: 'Settings', icon: Settings },
];

export function SidebarLayout({ active, onSelect, onLogout, children }: Props) {
  const [open, setOpen] = useState(false);

  const navContent = (
    <div className="flex flex-col h-full justify-between p-4 bg-[#183C38] text-white w-64">
      <div>
        <div className="flex items-center justify-between pb-4 mb-4 border-b border-white/15">
          <div className="flex items-center gap-2.5">
            <img src="/app_logo.png" alt="Logo" className="w-9 h-9 rounded-lg" />
            <div>
              <div className="font-bold text-base text-white">WHtR Admin</div>
              <div className="text-[11px] text-[#DCECE8]">ANJAC · Try-It-Studio</div>
            </div>
          </div>
          <button onClick={() => setOpen(false)} className="md:hidden p-1">
            <X className="w-5 h-5" />
          </button>
        </div>
        <nav className="space-y-1">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const isActive = active === item.id;
            return (
              <button
                key={item.id}
                onClick={() => {
                  onSelect(item.id);
                  setOpen(false);
                }}
                className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-left text-sm font-medium transition ${
                  isActive
                    ? 'bg-[#147D73] text-white font-semibold shadow-sm'
                    : 'text-[#DCECE8] hover:bg-white/10'
                }`}
              >
                <Icon className="w-4 h-4 shrink-0" />
                <span>{item.label}</span>
              </button>
            );
          })}
        </nav>
      </div>
      <button
        onClick={onLogout}
        className="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm text-rose-200 hover:bg-white/10 border-t border-white/15 pt-4"
      >
        <LogOut className="w-4 h-4" />
        <span>Logout</span>
      </button>
    </div>
  );

  return (
    <div className="min-h-screen flex bg-[#F1F7F5] text-[#183C38]">
      <aside className="hidden md:block shrink-0">{navContent}</aside>

      {open && (
        <div className="fixed inset-0 z-40 flex md:hidden">
          {navContent}
          <div className="flex-1 bg-black/40" onClick={() => setOpen(false)} />
        </div>
      )}

      <div className="flex-1 flex flex-col min-w-0">
        <header className="md:hidden flex items-center justify-between px-4 py-3 bg-white border-b border-[#D5E4DF]">
          <button
            onClick={() => setOpen(true)}
            className="p-2 rounded-lg border border-[#D5E4DF] text-[#147D73]"
          >
            <Menu className="w-5 h-5" />
          </button>
          <span className="font-bold text-[#147D73]">WHtR Admin</span>
          <div className="w-9" />
        </header>
        <main className="flex-1 p-4 md:p-8 max-w-7xl w-full mx-auto">
          {children}
        </main>
      </div>
    </div>
  );
}
