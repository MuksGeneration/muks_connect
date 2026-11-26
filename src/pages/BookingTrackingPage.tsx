import React, { useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import {
  ArrowLeft,
  CheckCircle2,
  ExternalLink,
  Gavel,
  LocateFixed,
  MapPin,
  MessageSquare,
  Navigation,
  Phone,
  ShieldCheck,
  Star,
  Upload,
  Wrench,
  X,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { PLATFORM_COMMISSION_RATE } from '../data/seedData';
import { buildGoogleMapsDirectionUrl, formatUgx, haversineKm } from '../utils/format';

const TIMELINE_STEPS = [
  { key: 'pending', title: 'Booking Confirmed', desc: 'Request registered & escrow funds locked.' },
  { key: 'accepted', title: 'Electrician En Route', desc: 'Verified responder assigned with live GPS.' },
  { key: 'in_progress', title: 'Work in Progress', desc: 'On-site inspection & electrical repair underway.' },
  { key: 'completed', title: 'Completed & Inspected', desc: 'Client sign-off & MarzPay escrow release.' },
];

export const BookingTrackingPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const {
    requests,
    providers,
    user,
    updateRequestLocation,
    updateTechLocation,
    updateRequestStatus,
    payForJob,
    submitJobReview,
    raiseDispute,
    startConversationWithProvider,
    showToast,
  } = useApp();

  const job = requests.find((r) => r.id === id) || requests[0];
  const provider =
    providers.find((p) => p.id === job?.providerId || p.name === job?.providerName) || providers[0];

  const [rating, setRating] = useState(5);
  const [reviewComment, setReviewComment] = useState('');
  const [disputeModalOpen, setDisputeModalOpen] = useState(false);
  const [disputeReason, setDisputeReason] = useState('');
  const [disputeEvidence, setDisputeEvidence] = useState<string[]>([]);

  if (!job) {
    return (
      <AppShell title="Booking Tracking">
        <div className="rounded-3xl bg-white p-8 text-center">
          <p className="text-base font-bold">No booking found.</p>
        </div>
      </AppShell>
    );
  }

  const stepIndex =
    job.jobStatus === 'completed' || job.status === 'Completed'
      ? 3
      : job.jobStatus === 'in_progress'
        ? 2
        : job.jobStatus === 'accepted' || job.status === 'Accepted'
          ? 1
          : 0;

  const isCompleted = stepIndex === 3;
  const isTech =
    user?.role === 'electrician' || user?.role === 'technician' || user?.role === 'engineer';

  const clientLat = job.latitude ?? 0.3136;
  const clientLng = job.longitude ?? 32.5811;
  const techLat = job.techLat ?? 0.3264;
  const techLng = job.techLng ?? 32.5892;
  const distanceKm = haversineKm(techLat, techLng, clientLat, clientLng);
  const etaMins = Math.max(3, Math.round((distanceKm / 28) * 60));

  const commission = Math.round(job.amountUgx * PLATFORM_COMMISSION_RATE);
  const netPayout = job.amountUgx - commission;

  const handlePinClientSite = () => {
    if ('geolocation' in navigator) {
      navigator.geolocation.getCurrentPosition(
        (pos) => updateRequestLocation(job.id, pos.coords.latitude, pos.coords.longitude),
        () => updateRequestLocation(job.id, 0.3142, 32.5825),
        { timeout: 5000 },
      );
    } else {
      updateRequestLocation(job.id, 0.3142, 32.5825);
    }
  };

  const handleBroadcastTechGps = () => {
    if ('geolocation' in navigator) {
      navigator.geolocation.getCurrentPosition(
        (pos) => updateTechLocation(job.id, pos.coords.latitude, pos.coords.longitude),
        () => updateTechLocation(job.id, clientLat + 0.004, clientLng + 0.003),
        { timeout: 5000 },
      );
    } else {
      updateTechLocation(job.id, clientLat + 0.004, clientLng + 0.003);
    }
  };

  const handleFileDispute = (e: React.FormEvent) => {
    e.preventDefault();
    if (!disputeReason.trim()) {
      showToast('Please explain the issue before filing a dispute.', 'error');
      return;
    }
    raiseDispute(job.id, disputeReason.trim(), disputeEvidence);
    setDisputeModalOpen(false);
    setDisputeReason('');
    setDisputeEvidence([]);
  };

  return (
    <AppShell title="Live Booking Tracking">
      <div className="space-y-6">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <button
            type="button"
            onClick={() => navigate('/bookings')}
            className="inline-flex items-center gap-2 rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#1A1C1F] shadow-2xs hover:bg-[#F3F3F8]"
          >
            <ArrowLeft className="h-4 w-4" /> All Requests
          </button>

          <div className="flex items-center gap-2">
            <span className="rounded-lg bg-[#D6E3FF] px-3 py-1 text-xs font-extrabold text-[#00468D]">
              #{job.id}
            </span>
            <span
              className={`rounded-lg px-3 py-1 text-xs font-extrabold uppercase ${
                isCompleted
                  ? 'bg-[#E8F5E9] text-[#1B5E20]'
                  : 'bg-[#FFDF9E] text-[#5B4300]'
              }`}
            >
              {job.status}
            </span>
          </div>
        </div>

        {/* Job Header Summary */}
        <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-5">
          <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
            <div>
              <h1 className="text-xl font-extrabold text-[#1A1C1F]">{job.serviceType}</h1>
              <p className="mt-1 text-xs text-[#414754]">{job.description}</p>
              <p className="mt-2 flex items-center gap-1.5 text-xs font-semibold text-[#1A1C1F]">
                <MapPin className="h-4 w-4 text-[#005AB3]" />
                {job.location}
              </p>
            </div>
            <div className="shrink-0 rounded-2xl bg-[#F3F3F8] p-3.5 text-left sm:text-right tabular-nums">
              <p className="text-[11px] font-bold uppercase text-[#414754]">Contract Escrow</p>
              <p className="text-lg font-extrabold text-[#005AB3]">{formatUgx(job.amountUgx)}</p>
              <p className="text-[11px] font-bold text-[#00875A] uppercase">
                Status: {job.paymentStatus}
              </p>
            </div>
          </div>
        </div>

        {/* Interactive GPS Map Canvas */}
        <div className="overflow-hidden rounded-3xl border border-[#C0C6D6]/60 bg-white shadow-xs">
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[#C0C6D6]/40 px-5 py-3">
            <div className="flex items-center gap-2">
              <Navigation className="h-4 w-4 text-[#005AB3]" />
              <span className="text-sm font-extrabold text-[#1A1C1F]">
                Live GPS &amp; Route Telemetry
              </span>
            </div>
            <span className="font-mono text-xs text-[#414754] tabular-nums">
              Tech: {techLat.toFixed(4)}, {techLng.toFixed(4)} • Site: {clientLat.toFixed(4)},{' '}
              {clientLng.toFixed(4)}
            </span>
          </div>

          <div className="relative bg-[#F1F5F9]">
            <svg viewBox="0 0 640 210" className="h-52 w-full">
              <rect width="640" height="210" fill="#EEF2F7" />
              <path d="M0 72 L640 72" stroke="#FFFFFF" strokeWidth="8" />
              <path d="M0 155 L640 155" stroke="#FFFFFF" strokeWidth="8" />
              <path d="M180 0 L180 210" stroke="#FFFFFF" strokeWidth="8" />
              <path d="M460 0 L460 210" stroke="#FFFFFF" strokeWidth="8" />
              <path d="M0 32 L640 180" stroke="#FFFFFF" strokeWidth="4" opacity="0.8" />
              {/* Route */}
              <path
                d="M110 64 L180 64 L180 155 L520 155 L520 135"
                fill="none"
                stroke="#005AB3"
                strokeWidth="5"
                strokeLinecap="round"
                strokeLinejoin="round"
              />
              {/* Technician Marker */}
              <circle cx="110" cy="64" r="16" fill="#005AB3" />
              <text x="110" y="68" textAnchor="middle" fill="#FFFFFF" fontSize="11" fontWeight="bold">
                TECH
              </text>
              <rect x="64" y="84" width="92" height="18" rx="4" fill="#FFFFFF" />
              <text x="110" y="96" textAnchor="middle" fill="#1A1C1F" fontSize="10" fontWeight="bold">
                {provider.name.slice(0, 14)}
              </text>
              {/* Client Site Marker */}
              <circle cx="520" cy="135" r="14" fill="#BA1A1A" />
              <text x="520" y="139" textAnchor="middle" fill="#FFFFFF" fontSize="10" fontWeight="bold">
                SITE
              </text>
              <rect x="470" y="154" width="100" height="18" rx="4" fill="#FFFFFF" />
              <text x="520" y="166" textAnchor="middle" fill="#1A1C1F" fontSize="10" fontWeight="bold">
                Pinned Job Site
              </text>
            </svg>
          </div>

          <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[#C0C6D6]/40 bg-white px-5 py-3">
            <p className="text-xs font-bold text-[#1A1C1F] tabular-nums">
              {distanceKm.toFixed(1)} km away • ETA ~{etaMins} mins
            </p>
            <div className="flex flex-wrap items-center gap-2">
              <button
                type="button"
                onClick={handlePinClientSite}
                className="inline-flex items-center gap-1.5 rounded-xl border border-[#C0C6D6] px-3 py-2 text-xs font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                <LocateFixed className="h-3.5 w-3.5 text-[#005AB3]" />
                Pin Site GPS
              </button>
              {isTech && (
                <button
                  type="button"
                  onClick={handleBroadcastTechGps}
                  className="inline-flex items-center gap-1.5 rounded-xl border border-[#00875A] bg-[#E8F5E9] px-3 py-2 text-xs font-bold text-[#1B5E20]"
                >
                  <Navigation className="h-3.5 w-3.5" />
                  Share Live GPS
                </button>
              )}
              <a
                href={buildGoogleMapsDirectionUrl(techLat, techLng, clientLat, clientLng)}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 rounded-xl bg-[#005AB3] px-3.5 py-2 text-xs font-bold text-white hover:bg-[#00468D]"
              >
                Track in Google Maps <ExternalLink className="h-3.5 w-3.5" />
              </a>
            </div>
          </div>
        </div>

        {/* 4-Step Timeline */}
        <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <h2 className="text-base font-extrabold text-[#1A1C1F]">Tracking Timeline</h2>
            {!isCompleted && (
              <div className="flex flex-wrap gap-2">
                {stepIndex === 0 && (
                  <button
                    type="button"
                    onClick={() => updateRequestStatus(job.id, 'Accepted', 'accepted')}
                    className="rounded-lg bg-[#D6E3FF] px-3 py-1.5 text-xs font-bold text-[#00468D]"
                  >
                    Mark En Route
                  </button>
                )}
                {stepIndex <= 1 && (
                  <button
                    type="button"
                    onClick={() => updateRequestStatus(job.id, 'Accepted', 'in_progress')}
                    className="rounded-lg bg-[#FFDF9E] px-3 py-1.5 text-xs font-bold text-[#5B4300]"
                  >
                    Start Work
                  </button>
                )}
                <button
                  type="button"
                  onClick={() => updateRequestStatus(job.id, 'Completed', 'completed')}
                  className="rounded-lg bg-[#00875A] px-3 py-1.5 text-xs font-bold text-white"
                >
                  Mark Completed
                </button>
              </div>
            )}
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-4">
            {TIMELINE_STEPS.map((st, idx) => {
              const done = idx < stepIndex || isCompleted;
              const current = idx === stepIndex && !isCompleted;
              return (
                <div
                  key={st.key}
                  className={`rounded-2xl border p-3.5 ${
                    done
                      ? 'border-[#00875A]/40 bg-[#E8F5E9]/50'
                      : current
                        ? 'border-[#005AB3] bg-[#D6E3FF]/35'
                        : 'border-[#C0C6D6]/50 bg-[#F9F9FE]'
                  }`}
                >
                  <div className="mb-1.5 flex items-center gap-2">
                    {done ? (
                      <CheckCircle2 className="h-4 w-4 text-[#00875A]" />
                    ) : (
                      <Wrench
                        className={`h-4 w-4 ${current ? 'text-[#005AB3]' : 'text-[#727785]'}`}
                      />
                    )}
                    <span className="text-xs font-extrabold text-[#1A1C1F]">{st.title}</span>
                  </div>
                  <p className="text-[11px] leading-relaxed text-[#414754]">{st.desc}</p>
                </div>
              );
            })}
          </div>
        </div>

        {/* Completed Job: Commission Ledger, Pay, Review, Dispute */}
        {isCompleted ? (
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            {/* Escrow Ledger + Pay */}
            <div className="space-y-4 rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                Commission &amp; Escrow Ledger Receipt
              </h2>
              <div className="space-y-2.5 text-sm tabular-nums">
                <div className="flex justify-between text-[#414754]">
                  <span>Gross Contract Payout</span>
                  <span className="font-bold text-[#1A1C1F]">{formatUgx(job.amountUgx)}</span>
                </div>
                <div className="flex justify-between text-[#BA1A1A]">
                  <span>Platform Matching Commission (10%)</span>
                  <span className="font-bold">- {formatUgx(commission)}</span>
                </div>
                <div className="flex justify-between border-t border-[#C0C6D6]/40 pt-2.5 text-base font-extrabold text-[#005AB3]">
                  <span>Net Professional Disbursement</span>
                  <span>{formatUgx(netPayout)}</span>
                </div>
              </div>

              {job.paymentStatus !== 'paid' ? (
                <button
                  type="button"
                  onClick={() => payForJob(job.id)}
                  className="w-full rounded-xl bg-[#005AB3] py-3.5 text-xs font-extrabold text-white hover:bg-[#00468D]"
                >
                  RELEASE ESCROW VIA MARZPAY
                </button>
              ) : (
                <div className="flex items-center justify-center gap-2 rounded-xl bg-[#E8F5E9] py-3 text-xs font-extrabold text-[#1B5E20]">
                  <CheckCircle2 className="h-4 w-4" /> MarzPay Payout Released
                </div>
              )}

              <button
                type="button"
                disabled={Boolean(job.disputed)}
                onClick={() => setDisputeModalOpen(true)}
                className="flex w-full items-center justify-center gap-2 rounded-xl border border-[#BA1A1A]/40 py-3 text-xs font-extrabold text-[#BA1A1A] hover:bg-[#FFDAD6]/40 disabled:opacity-50"
              >
                <Gavel className="h-4 w-4" />
                {job.disputed ? 'Arbitration Pending Admin Review' : 'Raise Dispute Arbitration Case'}
              </button>
            </div>

            {/* Rating Card */}
            <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">Rate Your Professional</h2>
              {job.reviewSubmitted ? (
                <div className="mt-4 flex items-center gap-2 rounded-2xl bg-[#E8F5E9] p-4 text-sm font-bold text-[#1B5E20]">
                  <CheckCircle2 className="h-5 w-5" />
                  <span>
                    Review submitted ({job.ratingGiven || 5} ★). Thank you for helping keep MUKS
                    CONNECT trusted!
                  </span>
                </div>
              ) : (
                <div className="mt-3 space-y-4">
                  <div className="flex items-center gap-1.5">
                    {[1, 2, 3, 4, 5].map((star) => (
                      <button
                        key={star}
                        type="button"
                        onClick={() => setRating(star)}
                        className="p-1"
                        aria-label={`Rate ${star} stars`}
                      >
                        <Star
                          className={`h-7 w-7 ${
                            rating >= star ? 'fill-[#FABD00] text-[#FABD00]' : 'text-[#C0C6D6]'
                          }`}
                        />
                      </button>
                    ))}
                  </div>
                  <textarea
                    rows={3}
                    value={reviewComment}
                    onChange={(e) => setReviewComment(e.target.value)}
                    placeholder="Share feedback on punctuality, safety compliance, and workmanship..."
                    className="w-full rounded-xl border border-[#C0C6D6] p-3 text-sm focus:border-[#005AB3] focus:outline-none"
                  />
                  <button
                    type="button"
                    onClick={() => submitJobReview(job.id, rating, reviewComment)}
                    className="w-full rounded-xl bg-[#005AB3] py-3 text-xs font-extrabold text-white hover:bg-[#00468D]"
                  >
                    SUBMIT RATING
                  </button>
                </div>
              )}
            </div>
          </div>
        ) : (
          /* Assigned Technician Card */
          <div className="flex flex-wrap items-center justify-between gap-4 rounded-3xl border border-[#C0C6D6]/60 bg-white p-5">
            <div className="flex items-center gap-3.5">
              <SafeAvatar src={provider.avatarAsset} name={provider.name} className="h-14 w-14" />
              <div>
                <div className="flex items-center gap-1.5">
                  <span className="text-sm font-extrabold text-[#1A1C1F]">{provider.name}</span>
                  <ShieldCheck className="h-4 w-4 text-[#00875A]" />
                </div>
                <p className="text-xs text-[#414754]">
                  {provider.specialty} • {provider.eraClass} • {provider.phone}
                </p>
              </div>
            </div>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={() => showToast(`Connecting privacy-masked voice relay to ${provider.name}...`, 'info')}
                className="flex items-center gap-1.5 rounded-xl border border-[#005AB3] px-3.5 py-2 text-xs font-bold text-[#005AB3]"
              >
                <Phone className="h-4 w-4" /> Call
              </button>
              <button
                type="button"
                onClick={() => {
                  const convId = startConversationWithProvider(provider);
                  navigate(`/messages?conv=${convId}`);
                }}
                className="flex items-center gap-1.5 rounded-xl bg-[#005AB3] px-3.5 py-2 text-xs font-bold text-white"
              >
                <MessageSquare className="h-4 w-4" /> Chat
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Dispute Arbitration Modal */}
      {disputeModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="flex items-center gap-2 text-base font-extrabold text-[#BA1A1A]">
                <Gavel className="h-5 w-5" /> Dispute Arbitration Portal
              </h2>
              <button
                type="button"
                onClick={() => setDisputeModalOpen(false)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <p className="mb-4 text-xs text-[#414754]">
              Filing a dispute freezes {formatUgx(job.amountUgx)} in Escrow until an Operations Admin
              reviews submitted evidence.
            </p>
            <form onSubmit={handleFileDispute} className="space-y-4">
              <textarea
                rows={3}
                value={disputeReason}
                onChange={(e) => setDisputeReason(e.target.value)}
                placeholder="Describe incomplete work, safety violation, or billing discrepancy..."
                className="w-full rounded-xl border border-[#C0C6D6] p-3 text-sm focus:border-[#BA1A1A] focus:outline-none"
                required
              />
              <label className="flex cursor-pointer items-center gap-2 rounded-xl border border-dashed border-[#C0C6D6] px-3.5 py-2.5 text-xs font-bold text-[#005AB3]">
                <Upload className="h-4 w-4" />
                <span>Attach Photo / BOQ Evidence ({disputeEvidence.length} attached)</span>
                <input
                  type="file"
                  className="hidden"
                  onChange={(e) => {
                    const f = e.target.files?.[0];
                    if (f) setDisputeEvidence((prev) => [...prev, f.name]);
                  }}
                />
              </label>
              <button
                type="submit"
                className="w-full rounded-xl bg-[#BA1A1A] py-3 text-xs font-extrabold text-white hover:bg-[#93000A]"
              >
                Freeze Escrow &amp; Submit Dispute
              </button>
            </form>
          </div>
        </div>
      )}
    </AppShell>
  );
};
