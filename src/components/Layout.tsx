import React, { useState } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import {
  Bell,
  Briefcase,
  CheckCircle2,
  ClipboardList,
  CreditCard,
  HelpCircle,
  Home,
  LayoutDashboard,
  LogOut,
  Menu,
  MessageSquare,
  ShieldCheck,
  User,
  Wallet,
  X,
  Zap,
} from 'lucide-react';
import { useApp } from '../context/AppContext';

export const SafeAvatar: React.FC<{
  src?: string;
  name: string;
  className?: string;
}> = ({ src, name, className = 'h-12 w-12' }) => {
  const [failed, setFailed] = useState(false);
  const initials = name
    .split(' ')
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase())
    .join('');

  if (!src || failed) {
    return (
      <div
        className={`flex shrink-0 items-center justify-center rounded-full bg-[#D6E3FF] font-bold text-[#005AB3] ${className}`}
      >
        {initials || 'MC'}
      </div>
    );
  }

  return (
    <img
      src={src}
      alt={name}
      onError={() => setFailed(true)}
      className={`shrink-0 rounded-full object-cover ${className}`}
    />
  );
};

export const ToastContainer: React.FC = () => {
  const { toasts, dismissToast } = useApp();

  if (toasts.length === 0) return null;

  return (
    <div className="pointer-events-none fixed right-4 bottom-20 z-50 flex max-w-sm flex-col gap-2 sm:bottom-6">
      {toasts.map((toast) => {
        const tone =
          toast.variant === 'success'
            ? 'border-[#00875A]/30 bg-[#E8F5E9] text-[#1B5E20]'
            : toast.variant === 'error'
              ? 'border-[#BA1A1A]/30 bg-[#FFDAD6] text-[#93000A]'
              : toast.variant === 'warning'
                ? 'border-[#FDC003]/50 bg-[#FFF8E1] text-[#785900]'
                : 'border-[#005AB3]/20 bg-white text-[#1A1C1F]';

        return (
          <div
            key={toast.id}
            className={`pointer-events-auto flex items-start gap-3 rounded-xl border px-4 py-3 text-sm font-medium shadow-lg ${tone}`}
          >
            <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0" />
            <span className="flex-1">{toast.message}</span>
            <button
              type="button"
              onClick={() => dismissToast(toast.id)}
              className="shrink-0 opacity-60 hover:opacity-100"
              aria-label="Dismiss notification"
            >
              <X className="h-4 w-4" />
            </button>
          </div>
        );
      })}
    </div>
  );
};

export const AppShell: React.FC<{
  title?: string;
  children: React.ReactNode;
}> = ({ title, children }) => {
  const { user, notifications, conversations, logout, switchWorkspaceRole } = useApp();
  const location = useLocation();
  const navigate = useNavigate();
  const [drawerOpen, setDrawerOpen] = useState(false);

  const unreadNotifs = notifications.filter((n) => !n.read).length;
  const unreadMsgs = conversations.reduce((acc, c) => acc + c.unreadCount, 0);
  const role = user?.role || 'customer';
  const isPro = role === 'electrician' || role === 'technician' || role === 'engineer';
  const isAdmin = role === 'admin';

  const navItems = isAdmin
    ? [
        { to: '/admin', label: 'Operations', icon: ShieldCheck },
        { to: '/payments', label: 'Escrow', icon: Wallet },
        { to: '/messages', label: 'Messages', icon: MessageSquare, badge: unreadMsgs },
        { to: '/profile', label: 'Profile', icon: User },
      ]
    : isPro
      ? [
          { to: '/technician-dashboard', label: 'Workspace', icon: Briefcase },
          { to: '/bookings', label: 'Jobs', icon: ClipboardList },
          { to: '/payments', label: 'Earnings', icon: Wallet },
          { to: '/messages', label: 'Messages', icon: MessageSquare, badge: unreadMsgs },
          { to: '/profile', label: 'Profile', icon: User },
        ]
      : [
          { to: '/home', label: 'Home', icon: Home },
          { to: '/bookings', label: 'Requests', icon: ClipboardList },
          { to: '/payments', label: 'Wallet', icon: CreditCard },
          { to: '/messages', label: 'Messages', icon: MessageSquare, badge: unreadMsgs },
          { to: '/profile', label: 'Profile', icon: User },
        ];

  const handleLogout = async () => {
    setDrawerOpen(false);
    await logout();
    navigate('/login');
  };

  return (
    <div className="min-h-screen bg-[#F9F9FE] pb-20 lg:pb-8">
      {/* Top Header */}
      <header className="sticky top-0 z-30 border-b border-[#C0C6D6]/50 bg-white/95 backdrop-blur">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between gap-4 px-4 sm:px-6">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setDrawerOpen(true)}
              className="flex h-10 w-10 items-center justify-center rounded-xl text-[#1A1C1F] hover:bg-[#F3F3F8] lg:hidden"
              aria-label="Open menu"
            >
              <Menu className="h-5 w-5" />
            </button>
            <Link
              to={isAdmin ? '/admin' : isPro ? '/technician-dashboard' : '/home'}
              className="flex items-center gap-2.5"
            >
              <img
                src="/assets/images/app_logo.png"
                alt="MUKS CONNECT"
                className="h-9 w-9 rounded-lg object-contain"
              />
              <div>
                <div className="flex items-center gap-1.5">
                  <span className="text-sm font-extrabold tracking-tight text-[#005AB3] sm:text-base">
                    MUKS CONNECT
                  </span>
                  <span className="hidden rounded bg-[#D6E3FF] px-1.5 py-0.5 text-[10px] font-bold uppercase tracking-wide text-[#00468D] sm:inline-block">
                    {role}
                  </span>
                </div>
                {title && <p className="text-xs font-medium text-[#414754]">{title}</p>}
              </div>
            </Link>
          </div>

          {/* Desktop Navigation */}
          <nav className="hidden items-center gap-1 lg:flex">
            {navItems.map((item) => {
              const Icon = item.icon;
              const active = location.pathname === item.to || location.pathname.startsWith(`${item.to}/`);
              return (
                <Link
                  key={item.to}
                  to={item.to}
                  className={`relative flex items-center gap-2 whitespace-nowrap rounded-xl px-3.5 py-2 text-sm font-semibold transition-colors ${
                    active
                      ? 'bg-[#D6E3FF] text-[#00468D]'
                      : 'text-[#414754] hover:bg-[#F3F3F8] hover:text-[#1A1C1F]'
                  }`}
                >
                  <Icon className="h-4 w-4 shrink-0" />
                  <span>{item.label}</span>
                  {item.badge ? (
                    <span className="ml-0.5 rounded-full bg-[#BA1A1A] px-1.5 py-0.5 text-[10px] font-bold text-white">
                      {item.badge}
                    </span>
                  ) : null}
                </Link>
              );
            })}
          </nav>

          {/* Right Quick Actions */}
          <div className="flex items-center gap-2">
            {/* Quick Workspace Switcher on Desktop */}
            <div className="hidden items-center gap-1 rounded-xl border border-[#C0C6D6]/60 bg-[#F3F3F8] p-1 md:flex">
              {(['customer', 'electrician', 'admin'] as const).map((target) => {
                const isActive =
                  target === 'electrician'
                    ? isPro
                    : role === target;
                return (
                  <button
                    key={target}
                    type="button"
                    onClick={() => {
                      switchWorkspaceRole(target);
                      navigate(
                        target === 'admin'
                          ? '/admin'
                          : target === 'electrician'
                            ? '/technician-dashboard'
                            : '/home',
                      );
                    }}
                    className={`whitespace-nowrap rounded-lg px-2.5 py-1 text-xs font-bold transition-colors ${
                      isActive
                        ? 'bg-[#005AB3] text-white shadow-xs'
                        : 'text-[#414754] hover:text-[#1A1C1F]'
                    }`}
                  >
                    {target === 'customer' ? 'Client' : target === 'electrician' ? 'Pro' : 'Admin'}
                  </button>
                );
              })}
            </div>

            <Link
              to="/notifications"
              className="relative flex h-10 w-10 items-center justify-center rounded-xl border border-[#C0C6D6]/50 bg-white text-[#414754] hover:bg-[#F3F3F8]"
              aria-label="Notifications"
            >
              <Bell className="h-5 w-5" />
              {unreadNotifs > 0 && (
                <span className="absolute -top-1 -right-1 flex h-4 min-w-4 items-center justify-center rounded-full bg-[#BA1A1A] px-1 text-[10px] font-bold text-white">
                  {unreadNotifs}
                </span>
              )}
            </Link>

            <Link
              to="/support"
              className="hidden h-10 w-10 items-center justify-center rounded-xl border border-[#C0C6D6]/50 bg-white text-[#414754] hover:bg-[#F3F3F8] sm:flex"
              aria-label="Help and Support"
            >
              <HelpCircle className="h-5 w-5" />
            </Link>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="mx-auto max-w-6xl px-4 py-6 sm:px-6">{children}</main>

      {/* Mobile Sticky Bottom Navigation */}
      <nav className="fixed inset-x-0 bottom-0 z-30 border-t border-[#C0C6D6]/60 bg-white/95 backdrop-blur lg:hidden">
        <div className="mx-auto flex max-w-lg items-center justify-around px-2 py-1.5">
          {navItems.map((item) => {
            const Icon = item.icon;
            const active = location.pathname === item.to || location.pathname.startsWith(`${item.to}/`);
            return (
              <Link
                key={item.to}
                to={item.to}
                className={`relative flex min-w-0 flex-1 flex-col items-center gap-0.5 rounded-xl py-1.5 text-[11px] font-semibold ${
                  active ? 'text-[#005AB3]' : 'text-[#414754]'
                }`}
              >
                <Icon className="h-5 w-5 shrink-0" />
                <span className="truncate">{item.label}</span>
                {item.badge ? (
                  <span className="absolute top-1 right-1/4 flex h-4 min-w-4 items-center justify-center rounded-full bg-[#BA1A1A] px-1 text-[9px] font-bold text-white">
                    {item.badge}
                  </span>
                ) : null}
              </Link>
            );
          })}
        </div>
      </nav>

      {/* Mobile Drawer */}
      {drawerOpen && (
        <div className="fixed inset-0 z-50 flex lg:hidden">
          <div
            className="fixed inset-0 bg-black/40"
            onClick={() => setDrawerOpen(false)}
          />
          <aside className="relative z-10 flex w-72 max-w-[85vw] flex-col bg-white shadow-2xl">
            <div className="flex items-center justify-between bg-[#005AB3] px-5 py-6 text-white">
              <div className="flex items-center gap-3">
                <SafeAvatar
                  src={user?.avatarUrl}
                  name={user?.displayName || 'MUKS User'}
                  className="h-12 w-12 border-2 border-white/40"
                />
                <div className="min-w-0">
                  <p className="truncate text-sm font-bold">{user?.displayName || 'Guest User'}</p>
                  <p className="truncate text-xs text-white/80">{user?.email || 'guest@muks.ug'}</p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setDrawerOpen(false)}
                className="rounded-lg p-1 text-white/80 hover:bg-white/10"
                aria-label="Close menu"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="flex-1 space-y-1 overflow-y-auto p-3">
              <p className="px-3 py-1.5 text-[11px] font-bold uppercase tracking-wider text-[#727785]">
                Navigation
              </p>
              <Link
                to="/home"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <Home className="h-4 w-4 text-[#005AB3]" /> Client Home
              </Link>
              <Link
                to="/technician-dashboard"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <Zap className="h-4 w-4 text-[#005AB3]" /> Technician Workspace
              </Link>
              <Link
                to="/admin"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <LayoutDashboard className="h-4 w-4 text-[#005AB3]" /> Admin Operations Hub
              </Link>
              <Link
                to="/provider-list"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <ShieldCheck className="h-4 w-4 text-[#005AB3]" /> Verified Directory
              </Link>
              <Link
                to="/payments"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <Wallet className="h-4 w-4 text-[#005AB3]" /> Escrow & MarzPay Wallet
              </Link>
              <Link
                to="/support"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <HelpCircle className="h-4 w-4 text-[#005AB3]" /> Help & Support
              </Link>
              <Link
                to="/terms"
                onClick={() => setDrawerOpen(false)}
                className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <ClipboardList className="h-4 w-4 text-[#005AB3]" /> Terms & Privacy
              </Link>
            </div>

            <div className="border-t border-[#C0C6D6]/50 p-3">
              <button
                type="button"
                onClick={handleLogout}
                className="flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-bold text-[#BA1A1A] hover:bg-[#FFDAD6]/40"
              >
                <LogOut className="h-4 w-4" /> Sign Out
              </button>
            </div>
          </aside>
        </div>
      )}
    </div>
  );
};
