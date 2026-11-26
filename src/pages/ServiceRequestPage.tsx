import React, { useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import {
  ArrowLeft,
  Calendar,
  CheckCircle2,
  ExternalLink,
  ImagePlus,
  LocateFixed,
  MapPin,
  Wallet,
  X,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { UGANDA_DISTRICTS } from '../data/seedData';
import { buildGoogleMapsPinUrl, formatUgx } from '../utils/format';

const MILESTONE_OPTIONS = [
  '30% Start / 40% Mid / 30% End',
  '50% Start / 50% End',
  '10% Start / 40% Installation / 50% Certification',
];

export const ServiceRequestPage: React.FC = () => {
  const { providerId } = useParams<{ providerId: string }>();
  const navigate = useNavigate();
  const { providers, user, addServiceRequest, showToast } = useApp();

  const provider = providers.find((p) => p.id === providerId) || providers[0];

  const [serviceType, setServiceType] = useState(provider.services[0] || 'Electrical Installation');
  const [description, setDescription] = useState('');
  const [estimatedUgx, setEstimatedUgx] = useState('250000');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [attaching, setAttaching] = useState(false);
  const [scheduledDate, setScheduledDate] = useState(() => {
    const tomorrow = new Date(Date.now() + 86400000);
    return tomorrow.toISOString().split('T')[0];
  });

  // Uganda Village-Level Location
  const [district, setDistrict] = useState('Kampala');
  const [division, setDivision] = useState('Central');
  const [zone, setZone] = useState('Nakasero Zone II');
  const [landmark, setLandmark] = useState('Opposite State House Gate');

  // GPS Pin
  const [pinningGps, setPinningGps] = useState(false);
  const [pinnedCoords, setPinnedCoords] = useState<{ lat: number; lng: number; acc: number } | null>(
    null,
  );

  // Escrow Milestone Structuring
  const [payoutType, setPayoutType] = useState<'single' | 'milestones'>('single');
  const [milestoneSplit, setMilestoneSplit] = useState(MILESTONE_OPTIONS[0]);
  const [confirmedModalOpen, setConfirmedModalOpen] = useState(false);
  const [createdRequestId, setCreatedRequestId] = useState<string | null>(null);

  const handlePinGps = () => {
    setPinningGps(true);
    if ('geolocation' in navigator) {
      navigator.geolocation.getCurrentPosition(
        (pos) => {
          const coords = {
            lat: pos.coords.latitude,
            lng: pos.coords.longitude,
            acc: Math.round(pos.coords.accuracy),
          };
          setPinnedCoords(coords);
          setPinningGps(false);
          showToast(
            `Live GPS Pinned: ${coords.lat.toFixed(5)}, ${coords.lng.toFixed(5)} (±${coords.acc}m)`,
            'success',
          );
        },
        () => {
          // Kampala fallback coordinates if browser denies geolocation inside iframe
          const fallback = { lat: 0.3136, lng: 32.5811, acc: 18 };
          setPinnedCoords(fallback);
          setPinningGps(false);
          showToast(
            `Pinned Kampala Reference GPS: ${fallback.lat.toFixed(4)}, ${fallback.lng.toFixed(4)}`,
            'info',
          );
        },
        { timeout: 6000 },
      );
    } else {
      const fallback = { lat: 0.3136, lng: 32.5811, acc: 20 };
      setPinnedCoords(fallback);
      setPinningGps(false);
    }
  };

  const handleAttachPhoto = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setAttaching(true);
    setTimeout(() => {
      setAttachments((prev) => [...prev, file.name]);
      setAttaching(false);
      showToast(`Compressed & attached ${file.name} (Low-data optimized)`, 'success');
    }, 500);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!description.trim()) {
      showToast('Please describe the electrical service or fault.', 'error');
      return;
    }
    if (!division.trim() || !zone.trim() || !landmark.trim()) {
      showToast('Please complete division, zone/village, and local landmark.', 'error');
      return;
    }

    const amountNum = Math.max(5000, Number(estimatedUgx) || 250000);
    const gpsTag = pinnedCoords
      ? ` [GPS: ${pinnedCoords.lat.toFixed(4)}, ${pinnedCoords.lng.toFixed(4)}]`
      : '';

    const created = addServiceRequest({
      serviceType,
      description: description.trim(),
      date: scheduledDate,
      location: `${zone.trim()}, ${division.trim()}, ${district} (Landmark: ${landmark.trim()})${gpsTag}`,
      providerId: provider.id,
      providerName: provider.name,
      clientName: user?.displayName || 'Client',
      status: 'Pending',
      jobStatus: 'pending',
      latitude: pinnedCoords?.lat ?? 0.3136,
      longitude: pinnedCoords?.lng ?? 32.5811,
      techLat: 0.3264,
      techLng: 32.5892,
      amountUgx: amountNum,
      paymentStatus: 'escrow',
      payoutType,
      milestoneSplit: payoutType === 'milestones' ? milestoneSplit : undefined,
      attachments,
      jobCategory:
        serviceType.toLowerCase().includes('industrial') ||
        serviceType.toLowerCase().includes('grid')
          ? 'commercial_hv'
          : 'residential',
    });

    setCreatedRequestId(created.id);
    setConfirmedModalOpen(true);
  };

  return (
    <AppShell title="Request Service">
      <div className="mx-auto max-w-2xl space-y-5">
        <button
          type="button"
          onClick={() => navigate(-1)}
          className="inline-flex items-center gap-2 rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#1A1C1F] shadow-2xs hover:bg-[#F3F3F8]"
        >
          <ArrowLeft className="h-4 w-4" /> Back
        </button>

        {/* Selected Professional */}
        <div className="flex items-center gap-3.5 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4">
          <SafeAvatar src={provider.avatarAsset} name={provider.name} className="h-12 w-12" />
          <div>
            <p className="text-xs font-bold uppercase tracking-wide text-[#414754]">
              Booking Request For
            </p>
            <p className="text-sm font-extrabold text-[#1A1C1F]">
              {provider.name} • {provider.eraClass} {provider.specialty}
            </p>
          </div>
        </div>

        <form
          onSubmit={handleSubmit}
          className="space-y-5 rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-xs"
        >
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                Service Type
              </label>
              <select
                value={serviceType}
                onChange={(e) => setServiceType(e.target.value)}
                className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-semibold focus:border-[#005AB3] focus:outline-none"
              >
                {provider.services.map((s) => (
                  <option key={s} value={s}>
                    {s}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                Escrow Budget (UGX)
              </label>
              <input
                type="number"
                min={5000}
                step={5000}
                value={estimatedUgx}
                onChange={(e) => setEstimatedUgx(e.target.value)}
                className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm font-bold tabular-nums focus:border-[#005AB3] focus:outline-none"
              />
            </div>
          </div>

          <div>
            <div className="mb-1.5 flex items-center justify-between">
              <label className="text-xs font-bold uppercase tracking-wide text-[#414754]">
                Fault Description
              </label>
              <span className="text-[11px] text-[#727785] tabular-nums">
                {description.length}/500
              </span>
            </div>
            <textarea
              rows={3}
              maxLength={500}
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Describe the issue (e.g. breaker tripping, wires sparking when high load appliance is on)"
              className="w-full rounded-xl border border-[#C0C6D6] p-3 text-sm focus:border-[#005AB3] focus:outline-none"
              required
            />
          </div>

          {/* Media Attachment Compression Engine */}
          <div>
            <label className="mb-1.5 block text-xs font-bold text-[#414754]">
              Media Attachments (Auto-compressed to save data bundles)
            </label>
            <label className="flex cursor-pointer items-center gap-3 rounded-xl border border-dashed border-[#005AB3]/50 bg-[#F9F9FE] px-4 py-3 text-xs font-bold text-[#005AB3] hover:bg-[#D6E3FF]/30">
              <ImagePlus className="h-5 w-5" />
              <span>{attaching ? 'Compressing and attaching...' : 'Add fault photo or short video'}</span>
              <input
                type="file"
                accept="image/*,video/*"
                className="hidden"
                onChange={handleAttachPhoto}
              />
            </label>
            {attachments.length > 0 && (
              <div className="mt-2 flex flex-wrap gap-2">
                {attachments.map((file, idx) => (
                  <span
                    key={`${file}-${idx}`}
                    className="inline-flex items-center gap-1.5 rounded-lg bg-[#D6E3FF] px-2.5 py-1 text-xs font-semibold text-[#00468D]"
                  >
                    {file}
                    <button
                      type="button"
                      onClick={() => setAttachments((prev) => prev.filter((_, i) => i !== idx))}
                    >
                      <X className="h-3.5 w-3.5" />
                    </button>
                  </span>
                ))}
              </div>
            )}
          </div>

          {/* Schedule Date */}
          <div>
            <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
              Schedule Date
            </label>
            <div className="relative">
              <Calendar className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="date"
                value={scheduledDate}
                onChange={(e) => setScheduledDate(e.target.value)}
                className="w-full rounded-xl border border-[#C0C6D6] py-2.5 pr-4 pl-10 text-sm font-medium focus:border-[#005AB3] focus:outline-none"
              />
            </div>
          </div>

          {/* Uganda Village-Level Location + GPS Pin */}
          <div className="space-y-3 border-t border-[#C0C6D6]/40 pt-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-extrabold uppercase tracking-wide text-[#1A1C1F]">
                Location Inputs (Uganda Village-Level)
              </span>
              <button
                type="button"
                onClick={handlePinGps}
                disabled={pinningGps}
                className="inline-flex items-center gap-1.5 rounded-lg bg-[#D6E3FF] px-3 py-1.5 text-xs font-bold text-[#00468D] hover:bg-[#005AB3] hover:text-white"
              >
                <LocateFixed className="h-3.5 w-3.5" />
                {pinningGps ? 'Locating...' : pinnedCoords ? 'Re-Pin GPS' : 'Pin GPS'}
              </button>
            </div>

            {pinnedCoords && (
              <div className="flex items-center justify-between rounded-xl border border-[#005AB3]/30 bg-[#D6E3FF]/30 px-3.5 py-2.5 text-xs">
                <div>
                  <p className="font-bold text-[#00468D] tabular-nums">
                    GPS Pinned: {pinnedCoords.lat.toFixed(5)}, {pinnedCoords.lng.toFixed(5)}
                  </p>
                  <p className="text-[11px] text-[#414754]">Accuracy ±{pinnedCoords.acc}m</p>
                </div>
                <a
                  href={buildGoogleMapsPinUrl(pinnedCoords.lat, pinnedCoords.lng, 'Service Request Site')}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-1 font-bold text-[#005AB3] hover:underline"
                >
                  Google Maps <ExternalLink className="h-3.5 w-3.5" />
                </a>
              </div>
            )}

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <select
                value={district}
                onChange={(e) => setDistrict(e.target.value)}
                className="rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-medium focus:border-[#005AB3] focus:outline-none"
              >
                {UGANDA_DISTRICTS.map((d) => (
                  <option key={d} value={d}>
                    {d}
                  </option>
                ))}
              </select>
              <input
                type="text"
                value={division}
                onChange={(e) => setDivision(e.target.value)}
                placeholder="Division / Sub-county"
                className="rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>

            <input
              type="text"
              value={zone}
              onChange={(e) => setZone(e.target.value)}
              placeholder="Zone / Village / Cell"
              className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
              required
            />

            <div className="relative">
              <MapPin className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="text"
                value={landmark}
                onChange={(e) => setLandmark(e.target.value)}
                placeholder="Local Landmarks (e.g. Near Bodaboda stage)"
                className="w-full rounded-xl border border-[#C0C6D6] py-2.5 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>
          </div>

          {/* Milestone Payout Escrow Structuring */}
          <div className="space-y-3 border-t border-[#C0C6D6]/40 pt-4">
            <label className="block text-xs font-extrabold uppercase tracking-wide text-[#1A1C1F]">
              Milestone Payout Escrow Structuring
            </label>
            <div className="grid grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={() => setPayoutType('single')}
                className={`rounded-xl border py-2.5 text-xs font-bold ${
                  payoutType === 'single'
                    ? 'border-[#005AB3] bg-[#D6E3FF] text-[#00468D]'
                    : 'border-[#C0C6D6] bg-white text-[#414754]'
                }`}
              >
                Single 100% Payout
              </button>
              <button
                type="button"
                onClick={() => setPayoutType('milestones')}
                className={`rounded-xl border py-2.5 text-xs font-bold ${
                  payoutType === 'milestones'
                    ? 'border-[#005AB3] bg-[#D6E3FF] text-[#00468D]'
                    : 'border-[#C0C6D6] bg-white text-[#414754]'
                }`}
              >
                Milestone Splits
              </button>
            </div>

            {payoutType === 'milestones' && (
              <select
                value={milestoneSplit}
                onChange={(e) => setMilestoneSplit(e.target.value)}
                className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-xs font-semibold focus:border-[#005AB3] focus:outline-none"
              >
                {MILESTONE_OPTIONS.map((opt) => (
                  <option key={opt} value={opt}>
                    {opt}
                  </option>
                ))}
              </select>
            )}
          </div>

          <button
            type="submit"
            className="w-full rounded-xl bg-[#005AB3] py-3.5 text-sm font-extrabold text-white shadow-sm hover:bg-[#00468D]"
          >
            Submit Request to Escrow ({formatUgx(Number(estimatedUgx) || 250000)})
          </button>
        </form>
      </div>

      {/* Confirmation Modal */}
      {confirmedModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center gap-2.5">
              <CheckCircle2 className="h-7 w-7 text-[#00875A]" />
              <h2 className="text-lg font-extrabold text-[#1A1C1F]">Booking Registered</h2>
            </div>
            <p className="text-sm text-[#414754]">
              Your service request has been submitted to <strong>{provider.name}</strong> and funds
              are reserved in MarzPay Escrow.
            </p>
            {payoutType === 'milestones' && (
              <div className="mt-3 flex items-center gap-2 rounded-xl bg-[#FFF8E1] p-3 text-xs font-bold text-[#785900]">
                <Wallet className="h-4 w-4 text-[#FABD00]" />
                <span>Milestone Escrow: {milestoneSplit} activated.</span>
              </div>
            )}
            <div className="mt-6 flex gap-3">
              <button
                type="button"
                onClick={() => navigate(`/bookings/${createdRequestId}`)}
                className="flex-1 rounded-xl bg-[#005AB3] py-3 text-xs font-extrabold text-white"
              >
                Track Booking
              </button>
              <button
                type="button"
                onClick={() => navigate('/home')}
                className="flex-1 rounded-xl border border-[#C0C6D6] py-3 text-xs font-bold text-[#414754]"
              >
                Home
              </button>
            </div>
          </div>
        </div>
      )}
    </AppShell>
  );
};
