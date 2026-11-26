import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Briefcase,
  CheckCircle2,
  ExternalLink,
  HardHat,
  Hourglass,
  Lock,
  MapPin,
  Plus,
  RefreshCw,
  ShieldAlert,
  ShieldCheck,
  Upload,
  Wallet,
  Wifi,
  X,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { ServiceRequest } from '../types';
import { buildGoogleMapsPinUrl, formatUgx } from '../utils/format';

const PPE_ITEMS = [
  'Insulated Class 00/0 Voltage Gloves & Arc-Flash Face Shield',
  'Dielectric Safety Boots & Non-Conductive Hard Hat',
  'Lockout / Tagout (LOTO) Padlocks & Warning Tags',
  'Calibrated CAT IV Voltage Tester (Zero-Energy Verified)',
  'Fire Extinguisher (CO2 / Dry Powder) & Insulated Rescue Hook',
];

export const TechnicianDashboardPage: React.FC = () => {
  const {
    user,
    requests,
    subtasks,
    availableBalance,
    lowDataMode,
    setLowDataMode,
    techOnline,
    setTechOnline,
    updateRequestStatus,
    addSubtask,
    updateSubtaskStatus,
    refreshVerificationStatus,
    showToast,
  } = useApp();
  const navigate = useNavigate();

  const [ppeModalJob, setPpeModalJob] = useState<ServiceRequest | null>(null);
  const [ppeChecked, setPpeChecked] = useState<boolean[]>(PPE_ITEMS.map(() => false));
  const [subtaskModalOpen, setSubtaskModalOpen] = useState(false);
  const [subTitle, setSubTitle] = useState('');
  const [subLocation, setSubLocation] = useState('Kampala');
  const [subAmount, setSubAmount] = useState('120000');
  const [subAssignee, setSubAssignee] = useState('David Mukula');
  const [gateModalOpen, setGateModalOpen] = useState(false);

  const isVerified = user?.isVerified ?? true;
  const verificationStatus = user?.verificationStatus || 'approved';

  const pendingJobs = requests.filter((r) => r.status === 'Pending');
  const activeJobs = requests.filter((r) => r.status === 'Accepted');
  const completedJobs = requests.filter((r) => r.status === 'Completed');

  const handleToggleOnline = () => {
    if (!isVerified) {
      setGateModalOpen(true);
      return;
    }
    setTechOnline(!techOnline);
  };

  const handleAcceptRequest = (req: ServiceRequest) => {
    if (!isVerified) {
      setGateModalOpen(true);
      return;
    }
    if (req.jobCategory === 'commercial_hv') {
      setPpeChecked(PPE_ITEMS.map(() => false));
      setPpeModalJob(req);
      return;
    }
    updateRequestStatus(req.id, 'Accepted', 'accepted');
    showToast(`Accepted "${req.serviceType}"! Open tracking to share GPS.`, 'success');
  };

  const handleConfirmPpe = () => {
    if (!ppeModalJob) return;
    if (!ppeChecked.every(Boolean)) {
      showToast('All 5 High-Voltage PPE safety checks must be confirmed.', 'error');
      return;
    }
    updateRequestStatus(ppeModalJob.id, 'Accepted', 'accepted');
    showToast(`HV PPE verified. Accepted "${ppeModalJob.serviceType}"!`, 'success');
    setPpeModalJob(null);
  };

  const handleAddSubtask = (e: React.FormEvent) => {
    e.preventDefault();
    if (!subTitle.trim()) return;
    addSubtask({
      title: subTitle.trim(),
      location: subLocation.trim() || 'Kampala',
      amountUgx: Math.max(10000, Number(subAmount) || 100000),
      assignee: subAssignee,
    });
    setSubTitle('');
    setSubtaskModalOpen(false);
  };

  return (
    <AppShell title="Technician Workspace">
      <div className="space-y-6">
        {/* Verification Gate Banner if unverified */}
        {!isVerified && (
          <section
            className={`rounded-3xl border p-5 ${
              verificationStatus === 'rejected'
                ? 'border-[#BA1A1A]/30 bg-[#FFDAD6]/40 text-[#93000A]'
                : 'border-[#FDC003] bg-[#FFF8E1] text-[#785900]'
            }`}
          >
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-2.5">
                {verificationStatus === 'rejected' ? (
                  <ShieldAlert className="h-6 w-6 text-[#BA1A1A]" />
                ) : (
                  <Hourglass className="h-6 w-6 text-[#B45309]" />
                )}
                <div>
                  <h2 className="text-sm font-extrabold uppercase tracking-wide">
                    {verificationStatus === 'not_started'
                      ? 'ERA Permit & ID Required'
                      : verificationStatus === 'rejected'
                        ? 'Application Not Approved'
                        : 'Pending Admin Approval'}
                  </h2>
                  <p className="mt-0.5 text-xs leading-relaxed">
                    {verificationStatus === 'rejected'
                      ? 'Your verification application was not approved. Please re-submit valid credentials.'
                      : 'Your ERA permit and NIRA NIN are under administrator review. Online dispatch unlocks once approved.'}
                  </p>
                </div>
              </div>

              <div className="flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={refreshVerificationStatus}
                  className="inline-flex items-center gap-1.5 rounded-xl border border-current/30 bg-white px-3.5 py-2 text-xs font-bold"
                >
                  <RefreshCw className="h-3.5 w-3.5" /> Refresh Status
                </button>
                <Link
                  to="/era-verification"
                  className="inline-flex items-center gap-1.5 rounded-xl bg-[#D97706] px-4 py-2 text-xs font-bold text-white"
                >
                  <Upload className="h-3.5 w-3.5" />
                  {verificationStatus === 'under_review' ? 'View Documents' : 'Upload Documents'}
                </Link>
              </div>
            </div>
          </section>
        )}

        {/* Identity + Online Switch */}
        <section className="flex flex-col justify-between gap-4 rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 sm:flex-row sm:items-center">
          <div className="flex items-center gap-4">
            <SafeAvatar
              src={user?.avatarUrl || '/assets/images/avatar_john.png'}
              name={user?.displayName || 'Technician'}
              className="h-16 w-16 border-2 border-[#005AB3]"
            />
            <div>
              <div className="flex items-center gap-2">
                <h1 className="text-lg font-extrabold text-[#1A1C1F]">
                  {user?.displayName || 'Joseph Kato'}
                </h1>
                {isVerified ? (
                  <span className="inline-flex items-center gap-1 rounded-md bg-[#E8F5E9] px-2 py-0.5 text-[10px] font-bold text-[#1B5E20]">
                    <ShieldCheck className="h-3.5 w-3.5" /> ERA {user?.eraClass || 'Class D'}
                  </span>
                ) : (
                  <span className="inline-flex items-center gap-1 rounded-md bg-[#FFF8E1] px-2 py-0.5 text-[10px] font-bold text-[#785900]">
                    <Lock className="h-3 w-3" /> Unverified
                  </span>
                )}
              </div>
              <p className="text-xs text-[#414754]">
                {user?.email || 'joseph.kato@muks.ug'} • Kampala Operational Zone
              </p>
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-3">
            <button
              type="button"
              onClick={handleToggleOnline}
              className={`flex items-center gap-2 rounded-xl px-4 py-2.5 text-xs font-extrabold transition-colors ${
                techOnline && isVerified
                  ? 'bg-[#00875A] text-white'
                  : 'border border-[#C0C6D6] bg-[#F3F3F8] text-[#414754]'
              }`}
            >
              <Wifi className="h-4 w-4" />
              {techOnline && isVerified ? 'ONLINE • Receiving Jobs' : 'OFFLINE • Go Online'}
            </button>
            <Link
              to="/payments"
              className="flex items-center gap-1.5 rounded-xl bg-[#D6E3FF] px-4 py-2.5 text-xs font-extrabold text-[#00468D]"
            >
              <Wallet className="h-4 w-4" /> Wallet
            </Link>
          </div>
        </section>

        {/* KPI Cards + Low-Data Toggle */}
        <section className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
            <p className="text-xs font-bold uppercase text-[#414754]">Active / Completed Jobs</p>
            <p className="mt-1 text-2xl font-extrabold text-[#1A1C1F] tabular-nums">
              {activeJobs.length} Active • {completedJobs.length} Done
            </p>
          </div>

          <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
            <p className="text-xs font-bold uppercase text-[#414754]">Available Wallet</p>
            <p className="mt-1 text-2xl font-extrabold text-[#005AB3] tabular-nums">
              {formatUgx(availableBalance)}
            </p>
          </div>

          <div className="flex items-center justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
            <div>
              <p className="text-xs font-extrabold text-[#1A1C1F]">Low-Data Bundle Saver</p>
              <p className="mt-0.5 text-[11px] text-[#414754]">
                Compresses attachments &amp; telemetry
              </p>
            </div>
            <input
              type="checkbox"
              checked={lowDataMode}
              onChange={(e) => setLowDataMode(e.target.checked)}
              className="h-5 w-5 cursor-pointer accent-[#005AB3]"
              aria-label="Toggle Low-Data Bundle Saver"
            />
          </div>
        </section>

        {/* Incoming Service Requests */}
        <section className="space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-extrabold text-[#1A1C1F]">
              Incoming &amp; Active Service Requests ({pendingJobs.length + activeJobs.length})
            </h2>
            <Link to="/bookings" className="text-xs font-bold text-[#005AB3] hover:underline">
              Full Schedule
            </Link>
          </div>

          {pendingJobs.length === 0 && activeJobs.length === 0 ? (
            <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-8 text-center text-sm text-[#414754]">
              No pending requests right now.
            </div>
          ) : (
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {[...pendingJobs, ...activeJobs].map((req) => (
                <div
                  key={req.id}
                  className="flex flex-col justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-5"
                >
                  <div>
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <div className="flex flex-wrap items-center gap-1.5">
                          <span
                            className={`rounded-md px-2 py-0.5 text-[10px] font-extrabold uppercase ${
                              req.status === 'Pending'
                                ? 'bg-[#FFDF9E] text-[#5B4300]'
                                : 'bg-[#E8F5E9] text-[#1B5E20]'
                            }`}
                          >
                            {req.status}
                          </span>
                          {req.jobCategory === 'commercial_hv' && (
                            <span className="inline-flex items-center gap-1 rounded-md bg-[#FFDAD6] px-2 py-0.5 text-[10px] font-bold text-[#93000A]">
                              <HardHat className="h-3 w-3" /> HV PPE Required
                            </span>
                          )}
                        </div>
                        <h3 className="mt-2 text-sm font-extrabold text-[#1A1C1F]">
                          {req.serviceType}
                        </h3>
                      </div>
                      <span className="shrink-0 text-sm font-extrabold text-[#005AB3] tabular-nums">
                        {formatUgx(req.amountUgx)}
                      </span>
                    </div>

                    <p className="mt-1.5 text-xs text-[#414754]">{req.description}</p>
                    <p className="mt-2 flex items-center gap-1.5 text-xs font-semibold text-[#1A1C1F]">
                      <MapPin className="h-3.5 w-3.5 text-[#005AB3]" />
                      {req.location}
                    </p>
                  </div>

                  <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-[#C0C6D6]/40 pt-3">
                    {req.latitude && req.longitude && (
                      <a
                        href={buildGoogleMapsPinUrl(req.latitude, req.longitude, req.serviceType)}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-1 rounded-xl border border-[#C0C6D6] px-3 py-2 text-xs font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
                      >
                        Maps <ExternalLink className="h-3 w-3" />
                      </a>
                    )}

                    {req.status === 'Pending' ? (
                      <>
                        <button
                          type="button"
                          onClick={() => updateRequestStatus(req.id, 'Cancelled', 'cancelled')}
                          className="rounded-xl border border-[#BA1A1A]/40 px-3 py-2 text-xs font-bold text-[#BA1A1A]"
                        >
                          Decline
                        </button>
                        <button
                          type="button"
                          onClick={() => handleAcceptRequest(req)}
                          className="flex-1 rounded-xl bg-[#005AB3] py-2 text-xs font-extrabold text-white hover:bg-[#00468D]"
                        >
                          Accept Job
                        </button>
                      </>
                    ) : (
                      <button
                        type="button"
                        onClick={() => navigate(`/bookings/${req.id}`)}
                        className="flex-1 rounded-xl bg-[#00875A] py-2 text-xs font-extrabold text-white"
                      >
                        Manage Active Job →
                      </button>
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>

        {/* B2B Sub-contracting Assignment Board */}
        <section className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-2.5">
              <Briefcase className="h-5 w-5 text-[#005AB3]" />
              <div>
                <h2 className="text-base font-extrabold text-[#1A1C1F]">
                  B2B Sub-Contracting Assignment Board
                </h2>
                <p className="text-xs text-[#414754]">
                  Delegate trenching, conduit runs, or sub-meter testing to vetted junior techs.
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => setSubtaskModalOpen(true)}
              className="inline-flex items-center gap-1.5 rounded-xl bg-[#005AB3] px-4 py-2 text-xs font-extrabold text-white hover:bg-[#00468D]"
            >
              <Plus className="h-4 w-4" /> Assign Task
            </button>
          </div>

          <div className="space-y-2.5">
            {subtasks.map((task) => (
              <div
                key={task.id}
                className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#C0C6D6]/40 bg-[#F9F9FE] p-4"
              >
                <div>
                  <p className="text-sm font-extrabold text-[#1A1C1F]">{task.title}</p>
                  <p className="text-xs text-[#414754]">
                    Assignee: <strong>{task.assignee}</strong> • {task.location}
                  </p>
                </div>
                <div className="flex items-center gap-3 tabular-nums">
                  <span className="text-xs font-extrabold text-[#005AB3]">
                    {formatUgx(task.amountUgx)}
                  </span>
                  <select
                    value={task.status}
                    onChange={(e) =>
                      updateSubtaskStatus(
                        task.id,
                        e.target.value as 'Pending' | 'Active' | 'Completed',
                      )
                    }
                    className="rounded-lg border border-[#C0C6D6] bg-white px-2.5 py-1.5 text-xs font-bold"
                  >
                    <option value="Pending">Pending</option>
                    <option value="Active">Active</option>
                    <option value="Completed">Completed</option>
                  </select>
                </div>
              </div>
            ))}
          </div>
        </section>
      </div>

      {/* HV PPE Safety Checklist Modal */}
      {ppeModalJob && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center justify-between">
              <div className="flex items-center gap-2 text-[#BA1A1A]">
                <HardHat className="h-6 w-6" />
                <h2 className="text-base font-extrabold">Mandatory High-Voltage PPE Check</h2>
              </div>
              <button
                type="button"
                onClick={() => setPpeModalJob(null)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <p className="mb-4 text-xs text-[#414754]">
              Before accepting <strong>{ppeModalJob.serviceType}</strong>, confirm all 5 safety
              protocols are equipped on site:
            </p>
            <div className="space-y-2.5">
              {PPE_ITEMS.map((item, idx) => (
                <label
                  key={item}
                  className="flex cursor-pointer items-start gap-2.5 rounded-xl border border-[#C0C6D6]/50 bg-[#F9F9FE] p-2.5 text-xs font-medium text-[#1A1C1F]"
                >
                  <input
                    type="checkbox"
                    checked={ppeChecked[idx]}
                    onChange={(e) =>
                      setPpeChecked((prev) => prev.map((v, i) => (i === idx ? e.target.checked : v)))
                    }
                    className="mt-0.5 h-4 w-4 accent-[#00875A]"
                  />
                  <span>{item}</span>
                </label>
              ))}
            </div>
            <button
              type="button"
              onClick={handleConfirmPpe}
              className="mt-5 flex w-full items-center justify-center gap-2 rounded-xl bg-[#00875A] py-3 text-xs font-extrabold text-white hover:bg-[#006B47]"
            >
              <CheckCircle2 className="h-4 w-4" /> Confirm PPE &amp; Accept Job
            </button>
          </div>
        </div>
      )}

      {/* Assign Subtask Modal */}
      {subtaskModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">Assign Sub-Contract Task</h2>
              <button
                type="button"
                onClick={() => setSubtaskModalOpen(false)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleAddSubtask} className="space-y-3.5">
              <div>
                <label className="mb-1 block text-xs font-bold text-[#414754]">Task Title</label>
                <input
                  type="text"
                  value={subTitle}
                  onChange={(e) => setSubTitle(e.target.value)}
                  placeholder="e.g. Conduit Chase & Cable Pulling"
                  className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm"
                  required
                />
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">Location</label>
                  <input
                    type="text"
                    value={subLocation}
                    onChange={(e) => setSubLocation(e.target.value)}
                    className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">Payout (UGX)</label>
                  <input
                    type="number"
                    value={subAmount}
                    onChange={(e) => setSubAmount(e.target.value)}
                    className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm font-bold tabular-nums"
                  />
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-bold text-[#414754]">Assignee</label>
                <select
                  value={subAssignee}
                  onChange={(e) => setSubAssignee(e.target.value)}
                  className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-semibold"
                >
                  <option value="David Mukula">David Mukula</option>
                  <option value="Julian Electrician">Julian Electrician</option>
                  <option value="Michael Okello">Michael Okello</option>
                </select>
              </div>
              <button
                type="submit"
                className="w-full rounded-xl bg-[#005AB3] py-3 text-xs font-extrabold text-white"
              >
                Dispatch Task
              </button>
            </form>
          </div>
        </div>
      )}

      {/* Verification Gate Modal */}
      {gateModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-sm rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center gap-2 text-[#BA1A1A]">
              <Lock className="h-5 w-5" />
              <h2 className="text-base font-extrabold">Verification Required</h2>
            </div>
            <p className="text-xs leading-relaxed text-[#414754]">
              Your account status is currently{' '}
              <strong className="uppercase">{verificationStatus.replace('_', ' ')}</strong>. You can
              go online and accept jobs once an Operations Admin approves your ERA Permit &amp;
              National ID.
            </p>
            <div className="mt-5 flex gap-2.5">
              <button
                type="button"
                onClick={() => setGateModalOpen(false)}
                className="flex-1 rounded-xl border border-[#C0C6D6] py-2.5 text-xs font-bold"
              >
                Dismiss
              </button>
              <Link
                to="/era-verification"
                className="flex-1 rounded-xl bg-[#005AB3] py-2.5 text-center text-xs font-bold text-white"
              >
                View Application
              </Link>
            </div>
          </div>
        </div>
      )}
    </AppShell>
  );
};
