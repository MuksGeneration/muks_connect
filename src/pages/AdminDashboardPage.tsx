import React, { useMemo, useState } from 'react';
import {
  CheckCircle2,
  FileCheck2,
  Gavel,
  LayoutDashboard,
  Receipt,
  Search,
  ShieldCheck,
  Users,
  X,
  XCircle,
} from 'lucide-react';
import { AppShell } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { DisputeCase, UserRole, VerificationApplication } from '../types';
import { formatUgx } from '../utils/format';

type AdminTab = 'overview' | 'verifications' | 'disputes' | 'ledger' | 'users';

export const AdminDashboardPage: React.FC = () => {
  const {
    verifications,
    disputes,
    transactions,
    directoryUsers,
    escrowLocked,
    reviewVerification,
    arbitrateDispute,
    updateDirectoryUserRole,
  } = useApp();

  const [activeTab, setActiveTab] = useState<AdminTab>('overview');
  const [verFilter, setVerFilter] = useState<'all' | 'under_review' | 'approved' | 'rejected'>('all');
  const [reviewApp, setReviewApp] = useState<VerificationApplication | null>(null);
  const [reviewNotes, setReviewNotes] = useState('');

  const [arbitrateCase, setArbitrateCase] = useState<DisputeCase | null>(null);
  const [arbitrateNotes, setArbitrateNotes] = useState('');

  const [userSearch, setUserSearch] = useState('');
  const [userRoleFilter, setUserRoleFilter] = useState<'all' | UserRole>('all');

  const pendingVerCount = verifications.filter((v) => v.status === 'under_review').length;
  const openDisputesCount = disputes.filter((d) => d.status === 'open').length;
  const platformCommissionTotal = transactions
    .filter((t) => t.type === 'commission' || t.feeUgx > 0)
    .reduce((acc, t) => acc + (t.type === 'commission' ? t.amountUgx : t.feeUgx), 0);

  const filteredVerifications = useMemo(() => {
    if (verFilter === 'all') return verifications;
    return verifications.filter((v) => v.status === verFilter);
  }, [verifications, verFilter]);

  const filteredUsers = useMemo(() => {
    const q = userSearch.trim().toLowerCase();
    return directoryUsers.filter((u) => {
      if (userRoleFilter !== 'all' && u.role !== userRoleFilter) return false;
      if (!q) return true;
      return u.displayName.toLowerCase().includes(q) || u.email.toLowerCase().includes(q);
    });
  }, [directoryUsers, userSearch, userRoleFilter]);

  return (
    <AppShell title="Operations Admin Hub">
      <div className="space-y-6">
        {/* 5-Tab Bar */}
        <div className="flex flex-wrap gap-2 rounded-2xl border border-[#C0C6D6]/60 bg-white p-2">
          {[
            { id: 'overview', label: 'Overview', icon: LayoutDashboard },
            { id: 'verifications', label: `Verifications (${pendingVerCount})`, icon: FileCheck2 },
            { id: 'disputes', label: `Disputes (${openDisputesCount})`, icon: Gavel },
            { id: 'ledger', label: 'Ledger', icon: Receipt },
            { id: 'users', label: 'Users', icon: Users },
          ].map((tab) => {
            const Icon = tab.icon;
            const active = activeTab === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => setActiveTab(tab.id as AdminTab)}
                className={`flex items-center gap-2 whitespace-nowrap rounded-xl px-4 py-2.5 text-xs font-extrabold transition-colors ${
                  active
                    ? 'bg-[#005AB3] text-white'
                    : 'text-[#414754] hover:bg-[#F3F3F8] hover:text-[#1A1C1F]'
                }`}
              >
                <Icon className="h-4 w-4" />
                {tab.label}
              </button>
            );
          })}
        </div>

        {/* TAB 1: OVERVIEW */}
        {activeTab === 'overview' && (
          <div className="space-y-6">
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
              <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
                <p className="text-xs font-bold uppercase text-[#414754]">Gross Escrow Volume</p>
                <p className="mt-1 text-2xl font-extrabold text-[#005AB3] tabular-nums">
                  {formatUgx(escrowLocked)}
                </p>
              </div>
              <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
                <p className="text-xs font-bold uppercase text-[#414754]">Platform Commission (10%)</p>
                <p className="mt-1 text-2xl font-extrabold text-[#00875A] tabular-nums">
                  {formatUgx(platformCommissionTotal)}
                </p>
              </div>
              <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
                <p className="text-xs font-bold uppercase text-[#414754]">Pending ERA Reviews</p>
                <p className="mt-1 text-2xl font-extrabold text-[#785900] tabular-nums">
                  {pendingVerCount}
                </p>
              </div>
              <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
                <p className="text-xs font-bold uppercase text-[#414754]">Active Disputes</p>
                <p className="mt-1 text-2xl font-extrabold text-[#BA1A1A] tabular-nums">
                  {openDisputesCount}
                </p>
              </div>
            </div>

            <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">User Ecosystem Breakdown</h2>
              <div className="mt-4 grid grid-cols-2 gap-3 sm:grid-cols-5">
                {(['customer', 'electrician', 'technician', 'engineer', 'admin'] as const).map(
                  (role) => (
                    <div
                      key={role}
                      className="rounded-2xl border border-[#C0C6D6]/40 bg-[#F9F9FE] p-4 text-center"
                    >
                      <p className="text-2xl font-extrabold text-[#1A1C1F] tabular-nums">
                        {directoryUsers.filter((u) => u.role === role).length}
                      </p>
                      <p className="mt-0.5 text-xs font-bold uppercase text-[#414754]">{role}s</p>
                    </div>
                  ),
                )}
              </div>
            </div>
          </div>
        )}

        {/* TAB 2: VERIFICATIONS */}
        {activeTab === 'verifications' && (
          <div className="space-y-4">
            <div className="flex flex-wrap gap-2">
              {(
                [
                  { id: 'all', label: 'All' },
                  { id: 'under_review', label: 'Pending Review' },
                  { id: 'approved', label: 'Approved' },
                  { id: 'rejected', label: 'Rejected' },
                ] as const
              ).map((chip) => (
                <button
                  key={chip.id}
                  type="button"
                  onClick={() => setVerFilter(chip.id)}
                  className={`rounded-xl px-4 py-2 text-xs font-bold ${
                    verFilter === chip.id
                      ? 'bg-[#005AB3] text-white'
                      : 'border border-[#C0C6D6]/60 bg-white text-[#414754]'
                  }`}
                >
                  {chip.label}
                </button>
              ))}
            </div>

            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {filteredVerifications.map((app) => (
                <div
                  key={app.id}
                  className="flex flex-col justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-5"
                >
                  <div>
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <h3 className="text-base font-extrabold text-[#1A1C1F]">{app.fullName}</h3>
                        <p className="text-xs text-[#414754]">
                          {app.email} • {app.category.toUpperCase()} ({app.eraClass})
                        </p>
                      </div>
                      <span
                        className={`rounded-md px-2.5 py-0.5 text-[10px] font-extrabold uppercase ${
                          app.status === 'approved'
                            ? 'bg-[#E8F5E9] text-[#1B5E20]'
                            : app.status === 'rejected'
                              ? 'bg-[#FFDAD6] text-[#93000A]'
                              : 'bg-[#FFDF9E] text-[#5B4300]'
                        }`}
                      >
                        {app.status.replace('_', ' ')}
                      </span>
                    </div>

                    <div className="mt-3 space-y-1 rounded-xl bg-[#F9F9FE] p-3 text-xs">
                      <p>
                        NIRA NIN: <span className="font-mono font-bold">{app.nin}</span>
                      </p>
                      <p>ERA Permit: {app.permitFileName}</p>
                      <p>National ID: {app.idFileName}</p>
                      {app.reviewNotes && (
                        <p className="text-[#005AB3]">Notes: {app.reviewNotes}</p>
                      )}
                    </div>
                  </div>

                  <div className="mt-4 flex gap-2">
                    <button
                      type="button"
                      onClick={() => {
                        setReviewApp(app);
                        setReviewNotes(app.reviewNotes || '');
                      }}
                      className="flex-1 rounded-xl bg-[#005AB3] py-2.5 text-xs font-extrabold text-white hover:bg-[#00468D]"
                    >
                      Review Documents
                    </button>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* TAB 3: DISPUTES */}
        {activeTab === 'disputes' && (
          <div className="space-y-4">
            {disputes.map((disp) => (
              <div
                key={disp.id}
                className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5"
              >
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div>
                    <div className="flex items-center gap-2">
                      <span
                        className={`rounded-md px-2.5 py-0.5 text-[10px] font-extrabold uppercase ${
                          disp.status === 'open'
                            ? 'bg-[#FFDAD6] text-[#93000A]'
                            : 'bg-[#E8F5E9] text-[#1B5E20]'
                        }`}
                      >
                        {disp.status}
                      </span>
                      <span className="text-xs text-[#414754]">{disp.createdAt}</span>
                    </div>
                    <h3 className="mt-1.5 text-base font-extrabold text-[#1A1C1F]">
                      {disp.jobTitle}
                    </h3>
                    <p className="text-xs text-[#414754]">
                      Client: <strong>{disp.clientName}</strong> vs Pro:{' '}
                      <strong>{disp.professionalName}</strong>
                    </p>
                  </div>

                  <div className="text-right tabular-nums">
                    <p className="text-xs font-bold text-[#414754]">Frozen Escrow</p>
                    <p className="text-base font-extrabold text-[#BA1A1A]">
                      {formatUgx(disp.amountUgx)}
                    </p>
                  </div>
                </div>

                <p className="mt-3 rounded-xl bg-[#F9F9FE] p-3 text-xs leading-relaxed text-[#1A1C1F]">
                  {disp.reason}
                </p>

                {disp.resolutionNotes && (
                  <p className="mt-2 text-xs font-semibold text-[#00875A]">
                    Resolution: {disp.resolutionNotes}
                  </p>
                )}

                {disp.status === 'open' && (
                  <button
                    type="button"
                    onClick={() => {
                      setArbitrateCase(disp);
                      setArbitrateNotes('');
                    }}
                    className="mt-4 rounded-xl bg-[#005AB3] px-4 py-2.5 text-xs font-extrabold text-white"
                  >
                    Arbitrate Escrow Case
                  </button>
                )}
              </div>
            ))}
          </div>
        )}

        {/* TAB 4: FINANCIAL LEDGER */}
        {activeTab === 'ledger' && (
          <div className="space-y-3">
            {transactions.map((tx) => (
              <div
                key={tx.id}
                className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4"
              >
                <div>
                  <p className="text-xs font-extrabold uppercase text-[#005AB3]">
                    {tx.type.replace('_', ' ')}
                  </p>
                  <p className="text-sm font-bold text-[#1A1C1F]">{tx.title}</p>
                  <p className="text-xs text-[#414754] tabular-nums">
                    Fee: {formatUgx(tx.feeUgx)} • {tx.createdAt}
                  </p>
                </div>
                <div className="text-right tabular-nums">
                  <p className="text-sm font-extrabold text-[#1A1C1F]">
                    {formatUgx(tx.amountUgx)}
                  </p>
                  <span className="text-[10px] font-bold uppercase text-[#00875A]">
                    {tx.status}
                  </span>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* TAB 5: USERS DIRECTORY */}
        {activeTab === 'users' && (
          <div className="space-y-4">
            <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-4">
              <div className="relative">
                <Search className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#727785]" />
                <input
                  type="text"
                  value={userSearch}
                  onChange={(e) => setUserSearch(e.target.value)}
                  placeholder="Search by user name or email..."
                  className="w-full rounded-xl border border-[#C0C6D6] py-2.5 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                />
              </div>

              <div className="mt-3 flex flex-wrap gap-2">
                {(['all', 'customer', 'electrician', 'technician', 'engineer', 'admin'] as const).map(
                  (r) => (
                    <button
                      key={r}
                      type="button"
                      onClick={() => setUserRoleFilter(r)}
                      className={`rounded-xl px-3 py-1.5 text-xs font-bold capitalize ${
                        userRoleFilter === r
                          ? 'bg-[#005AB3] text-white'
                          : 'bg-[#F3F3F8] text-[#414754]'
                      }`}
                    >
                      {r === 'all' ? 'All Roles' : `${r}s`}
                    </button>
                  ),
                )}
              </div>
            </div>

            <div className="space-y-2.5">
              {filteredUsers.map((u) => (
                <div
                  key={u.uid}
                  className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4"
                >
                  <div>
                    <p className="text-sm font-extrabold text-[#1A1C1F]">{u.displayName}</p>
                    <p className="text-xs text-[#414754]">{u.email}</p>
                  </div>
                  <select
                    value={u.role}
                    onChange={(e) => updateDirectoryUserRole(u.uid, e.target.value as UserRole)}
                    className="rounded-xl border border-[#C0C6D6] bg-[#F9F9FE] px-3 py-1.5 text-xs font-bold uppercase text-[#005AB3]"
                  >
                    <option value="customer">Customer</option>
                    <option value="electrician">Electrician</option>
                    <option value="technician">Technician</option>
                    <option value="engineer">Engineer</option>
                    <option value="admin">Admin</option>
                  </select>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>

      {/* Review Verification Modal */}
      {reviewApp && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="flex items-center gap-2 text-base font-extrabold text-[#1A1C1F]">
                <ShieldCheck className="h-5 w-5 text-[#005AB3]" /> Review ERA Credentials
              </h2>
              <button
                type="button"
                onClick={() => setReviewApp(null)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <div className="space-y-1.5 rounded-2xl bg-[#F9F9FE] p-3.5 text-xs">
              <p className="font-extrabold text-[#1A1C1F]">{reviewApp.fullName}</p>
              <p>
                NIRA NIN: <span className="font-mono font-bold">{reviewApp.nin}</span>
              </p>
              <p>ERA Class: {reviewApp.eraClass}</p>
              <p>Documents: {reviewApp.permitFileName}, {reviewApp.idFileName}</p>
            </div>
            <textarea
              rows={3}
              value={reviewNotes}
              onChange={(e) => setReviewNotes(e.target.value)}
              placeholder="Admin verification notes or rejection reason..."
              className="mt-4 w-full rounded-xl border border-[#C0C6D6] p-3 text-sm focus:border-[#005AB3] focus:outline-none"
            />
            <div className="mt-4 flex gap-2.5">
              <button
                type="button"
                onClick={() => {
                  reviewVerification(reviewApp.id, false, reviewNotes || 'Documents need clarification');
                  setReviewApp(null);
                }}
                className="flex flex-1 items-center justify-center gap-1.5 rounded-xl border border-[#BA1A1A] py-2.5 text-xs font-extrabold text-[#BA1A1A]"
              >
                <XCircle className="h-4 w-4" /> Reject
              </button>
              <button
                type="button"
                onClick={() => {
                  reviewVerification(reviewApp.id, true, reviewNotes || 'Verified against ERA register');
                  setReviewApp(null);
                }}
                className="flex flex-1 items-center justify-center gap-1.5 rounded-xl bg-[#00875A] py-2.5 text-xs font-extrabold text-white"
              >
                <CheckCircle2 className="h-4 w-4" /> Approve &amp; Verify
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Arbitrate Dispute Modal */}
      {arbitrateCase && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">Arbitrate Escrow Dispute</h2>
              <button
                type="button"
                onClick={() => setArbitrateCase(null)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <p className="text-xs text-[#414754]">
              Escrow Amount: <strong>{formatUgx(arbitrateCase.amountUgx)}</strong>
            </p>
            <textarea
              rows={3}
              value={arbitrateNotes}
              onChange={(e) => setArbitrateNotes(e.target.value)}
              placeholder="Enter arbitration ruling rationale..."
              className="mt-3 w-full rounded-xl border border-[#C0C6D6] p-3 text-sm"
            />
            <div className="mt-4 flex gap-2.5">
              <button
                type="button"
                onClick={() => {
                  arbitrateDispute(
                    arbitrateCase.id,
                    'refunded',
                    arbitrateNotes || 'Refunded to client per evidence review.',
                  );
                  setArbitrateCase(null);
                }}
                className="flex-1 rounded-xl border border-[#BA1A1A] py-2.5 text-xs font-extrabold text-[#BA1A1A]"
              >
                Refund Client
              </button>
              <button
                type="button"
                onClick={() => {
                  arbitrateDispute(
                    arbitrateCase.id,
                    'released',
                    arbitrateNotes || 'Released payout to professional.',
                  );
                  setArbitrateCase(null);
                }}
                className="flex-1 rounded-xl bg-[#00875A] py-2.5 text-xs font-extrabold text-white"
              >
                Release Payout
              </button>
            </div>
          </div>
        </div>
      )}
    </AppShell>
  );
};
