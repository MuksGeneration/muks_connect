import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Camera,
  ChevronRight,
  HelpCircle,
  LayoutDashboard,
  LogOut,
  Mail,
  MapPin,
  Phone,
  ShieldCheck,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';

export const UserProfilePage: React.FC = () => {
  const { user, updateAvatar, switchWorkspaceRole, logout } = useApp();
  const navigate = useNavigate();

  const handlePhotoUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') {
        updateAvatar(reader.result);
      }
    };
    reader.readAsDataURL(file);
  };

  const handleLogout = async () => {
    await logout();
    navigate('/login');
  };

  const role = user?.role || 'customer';
  const isPro = role === 'electrician' || role === 'technician' || role === 'engineer';

  return (
    <AppShell title="Profile Settings">
      <div className="mx-auto max-w-2xl space-y-6">
        {/* Identity Card */}
        <section className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 text-center shadow-2xs">
          <div className="relative mx-auto inline-block">
            <SafeAvatar
              src={user?.avatarUrl}
              name={user?.displayName || 'MUKS User'}
              className="h-24 w-24 border-2 border-[#005AB3]"
            />
            <label
              className="absolute right-0 bottom-0 flex h-8 w-8 cursor-pointer items-center justify-center rounded-full border-2 border-white bg-[#005AB3] text-white shadow-xs hover:bg-[#00468D]"
              title="Change Profile Photo"
            >
              <Camera className="h-4 w-4" />
              <input
                type="file"
                accept="image/*"
                className="hidden"
                onChange={handlePhotoUpload}
              />
            </label>
          </div>
          <p className="mt-2 text-[11px] font-medium text-[#414754]">Tap camera icon to change photo</p>
          <h1 className="mt-3 text-xl font-extrabold text-[#1A1C1F]">
            {user?.displayName || 'Guest User'}
          </h1>
          <span className="mt-1.5 inline-flex items-center gap-1 rounded-full bg-[#D6E3FF] px-3 py-1 text-[11px] font-extrabold uppercase text-[#00468D]">
            <ShieldCheck className="h-3.5 w-3.5" />
            {isPro ? `Verified ${role}` : role}
          </span>
        </section>

        {/* Account Information */}
        <section className="space-y-2.5">
          <h2 className="text-sm font-extrabold uppercase tracking-wide text-[#414754]">
            Account Information
          </h2>
          <div className="flex items-center gap-3.5 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4">
            <Mail className="h-5 w-5 text-[#005AB3]" />
            <div>
              <p className="text-[11px] font-semibold text-[#414754]">Email Address</p>
              <p className="text-sm font-bold text-[#1A1C1F]">{user?.email || 'Not set'}</p>
            </div>
          </div>
          <div className="flex items-center gap-3.5 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4">
            <Phone className="h-5 w-5 text-[#005AB3]" />
            <div>
              <p className="text-[11px] font-semibold text-[#414754]">Phone Number</p>
              <p className="text-sm font-bold text-[#1A1C1F]">{user?.phoneNumber || '+256 772 123 456'}</p>
            </div>
          </div>
          <div className="flex items-center gap-3.5 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4">
            <MapPin className="h-5 w-5 text-[#005AB3]" />
            <div>
              <p className="text-[11px] font-semibold text-[#414754]">Location</p>
              <p className="text-sm font-bold text-[#1A1C1F]">{user?.location || 'Kampala, Uganda'}</p>
            </div>
          </div>
        </section>

        {/* Settings & Role Workspace Switch */}
        <section className="space-y-2.5">
          <h2 className="text-sm font-extrabold uppercase tracking-wide text-[#414754]">
            Workspace &amp; Tools
          </h2>
          <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
            <button
              type="button"
              onClick={() => {
                switchWorkspaceRole('customer');
                navigate('/home');
              }}
              className="flex items-center justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 text-left text-xs font-extrabold text-[#1A1C1F] hover:border-[#005AB3]"
            >
              <span>Client App</span>
              <LayoutDashboard className="h-4 w-4 text-[#005AB3]" />
            </button>
            <button
              type="button"
              onClick={() => {
                switchWorkspaceRole('electrician');
                navigate('/technician-dashboard');
              }}
              className="flex items-center justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 text-left text-xs font-extrabold text-[#1A1C1F] hover:border-[#00875A]"
            >
              <span>Technician App</span>
              <LayoutDashboard className="h-4 w-4 text-[#00875A]" />
            </button>
            <button
              type="button"
              onClick={() => {
                switchWorkspaceRole('admin');
                navigate('/admin');
              }}
              className="flex items-center justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 text-left text-xs font-extrabold text-[#1A1C1F] hover:border-[#785900]"
            >
              <span>Admin Hub</span>
              <LayoutDashboard className="h-4 w-4 text-[#785900]" />
            </button>
          </div>

          <Link
            to="/support"
            className="flex items-center justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 text-sm font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
          >
            <span className="flex items-center gap-3">
              <HelpCircle className="h-5 w-5 text-[#414754]" />
              Help &amp; Support
            </span>
            <ChevronRight className="h-4 w-4 text-[#727785]" />
          </Link>
        </section>

        <button
          type="button"
          onClick={handleLogout}
          className="flex w-full items-center justify-center gap-2 rounded-2xl border-2 border-[#BA1A1A] py-3.5 text-sm font-extrabold text-[#BA1A1A] hover:bg-[#FFDAD6]/40"
        >
          <LogOut className="h-4 w-4" /> Logout Account
        </button>
      </div>
    </AppShell>
  );
};
