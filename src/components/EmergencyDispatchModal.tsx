import React, { useEffect, useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  MapPin,
  MessageSquare,
  Phone,
  PhoneOff,
  Radio,
  ShieldAlert,
  ShieldCheck,
  X,
} from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { EMERGENCY_HAZARDS, UGANDA_DISTRICTS } from '../data/seedData';
import { useApp } from '../context/AppContext';

export const EmergencyDispatchModal: React.FC<{
  open: boolean;
  onClose: () => void;
}> = ({ open, onClose }) => {
  const {
    addServiceRequest,
    updateRequestStatus,
    showToast,
    providers,
    startConversationWithProvider,
    user,
  } = useApp();
  const navigate = useNavigate();

  const [step, setStep] = useState<'form' | 'scanning' | 'matched'>('form');
  const [selectedHazard, setSelectedHazard] = useState(EMERGENCY_HAZARDS[0].id);
  const [district, setDistrict] = useState('Kampala');
  const [division, setDivision] = useState('Kawempe');
  const [zone, setZone] = useState('Kagoma Zone B');
  const [landmark, setLandmark] = useState('Opposite TotalEnergies Station');
  const [phone, setPhone] = useState('0772 812 094');
  const [statusStep, setStatusStep] = useState<'Accepted' | 'Arrived' | 'Started' | 'Finished'>('Accepted');
  const [createdJobId, setCreatedJobId] = useState<string | null>(null);
  const [maskedCallOpen, setMaskedCallOpen] = useState(false);

  useEffect(() => {
    if (!open) {
      setStep('form');
      setStatusStep('Accepted');
      setCreatedJobId(null);
      setMaskedCallOpen(false);
    }
  }, [open]);

  if (!open) return null;

  const matchedTech = providers[0]; // Joseph Kato (Class D Kampala)

  const handleDispatch = (e: React.FormEvent) => {
    e.preventDefault();
    if (!division.trim() || !zone.trim() || !landmark.trim()) {
      showToast('Please enter division, zone/village, and local landmark.', 'error');
      return;
    }

    setStep('scanning');
    setTimeout(() => {
      const created = addServiceRequest({
        serviceType: `EMERGENCY: ${selectedHazard}`,
        description: `Emergency hazard reported (${selectedHazard}). Contact: ${phone}`,
        date: 'Immediate Dispatch',
        location: `${zone}, ${division}, ${district} (Landmark: ${landmark})`,
        providerId: matchedTech.id,
        providerName: matchedTech.name,
        clientName: user?.displayName || 'Client',
        status: 'Accepted',
        jobStatus: 'accepted',
        latitude: 0.3652,
        longitude: 32.5592,
        techLat: 0.3436,
        techLng: 32.5711,
        amountUgx: 150000,
        paymentStatus: 'escrow',
        payoutType: 'single',
        attachments: [],
        isEmergency: true,
        hazardType: selectedHazard,
        jobCategory: 'residential',
      });
      setCreatedJobId(created.id);
      setStep('matched');
    }, 1800);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/50 p-0 sm:items-center sm:p-4">
      <div className="max-h-[92vh] w-full max-w-xl overflow-y-auto rounded-t-3xl bg-white shadow-2xl sm:rounded-3xl">
        {/* Header */}
        <div className="sticky top-0 z-10 flex items-center justify-between border-b border-[#C0C6D6]/40 bg-white px-5 py-4">
          <div className="flex items-center gap-2.5">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#FFDAD6] text-[#BA1A1A]">
              <ShieldAlert className="h-5 w-5" />
            </div>
            <div>
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                {step === 'form'
                  ? 'Emergency SOS Dispatch'
                  : step === 'scanning'
                    ? 'Locating Class D Responder'
                    : 'Technician Dispatched'}
              </h2>
              <p className="text-xs text-[#414754]">24/7 Priority Electrical Safety Unit</p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-xl p-2 text-[#414754] hover:bg-[#F3F3F8]"
            aria-label="Close emergency modal"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <div className="p-5 sm:p-6">
          {step === 'form' && (
            <form onSubmit={handleDispatch} className="space-y-4">
              <div className="rounded-xl border border-[#BA1A1A]/20 bg-[#FFDAD6]/40 p-3 text-xs font-medium text-[#93000A]">
                Select the electrical hazard and confirm your village/landmark so an ERA-certified electrician can reach you without delays.
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                  Select Electrical Hazard
                </label>
                <div className="space-y-2">
                  {EMERGENCY_HAZARDS.map((h) => {
                    const selected = selectedHazard === h.id;
                    return (
                      <button
                        key={h.id}
                        type="button"
                        onClick={() => setSelectedHazard(h.id)}
                        className={`flex w-full items-center justify-between rounded-xl border px-3.5 py-2.5 text-left text-sm transition-colors ${
                          selected
                            ? 'border-[#BA1A1A] bg-[#FFDAD6]/30 font-bold text-[#93000A]'
                            : 'border-[#C0C6D6] bg-white font-medium text-[#1A1C1F] hover:bg-[#F3F3F8]'
                        }`}
                      >
                        <span>{h.label}</span>
                        <span
                          className={`ml-2 shrink-0 rounded px-2 py-0.5 text-[10px] font-extrabold ${
                            h.severity === 'CRITICAL'
                              ? 'bg-[#BA1A1A] text-white'
                              : 'bg-[#FDC003] text-[#261A00]'
                          }`}
                        >
                          {h.severity}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">District</label>
                  <select
                    value={district}
                    onChange={(e) => setDistrict(e.target.value)}
                    className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-medium focus:border-[#005AB3] focus:outline-none"
                  >
                    {UGANDA_DISTRICTS.map((d) => (
                      <option key={d} value={d}>
                        {d}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">Division / Sub-county</label>
                  <input
                    type="text"
                    value={division}
                    onChange={(e) => setDivision(e.target.value)}
                    placeholder="e.g. Kawempe"
                    className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">Zone / Village / Cell</label>
                  <input
                    type="text"
                    value={zone}
                    onChange={(e) => setZone(e.target.value)}
                    placeholder="e.g. Kagoma Zone B"
                    className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold text-[#414754]">Callback Phone</label>
                  <input
                    type="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                  />
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-bold text-[#414754]">Local Landmark</label>
                <input
                  type="text"
                  value={landmark}
                  onChange={(e) => setLandmark(e.target.value)}
                  placeholder="e.g. Opposite TotalEnergies Station"
                  className="w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                />
              </div>

              <button
                type="submit"
                className="flex w-full items-center justify-center gap-2 rounded-xl bg-[#BA1A1A] px-4 py-3.5 text-sm font-extrabold text-white shadow-sm hover:bg-[#93000A]"
              >
                <AlertTriangle className="h-4 w-4" />
                DISPATCH NEAREST VERIFIED ELECTRICIAN
              </button>
            </form>
          )}

          {step === 'scanning' && (
            <div className="flex flex-col items-center py-10 text-center">
              <div className="relative mb-5 flex h-24 w-24 items-center justify-center rounded-full bg-[#FFDAD6] text-[#BA1A1A]">
                <Radio className="h-10 w-10 animate-spin" />
              </div>
              <h3 className="text-lg font-extrabold text-[#1A1C1F]">
                Scanning ERA Responders in {district}...
              </h3>
              <p className="mt-2 max-w-sm text-sm text-[#414754]">
                Matching your coordinates ({zone}, {division}) with the closest active Class D/C licensed technician.
              </p>
            </div>
          )}

          {step === 'matched' && (
            <div className="space-y-4">
              {/* Matched Technician Card */}
              <div className="rounded-2xl border border-[#00875A]/30 bg-[#E8F5E9]/60 p-4">
                <div className="flex items-center justify-between gap-3">
                  <div className="flex items-center gap-3">
                    <img
                      src={matchedTech.avatarAsset}
                      alt={matchedTech.name}
                      className="h-14 w-14 rounded-full border-2 border-[#00875A] object-cover"
                    />
                    <div>
                      <div className="flex items-center gap-1.5">
                        <span className="text-base font-extrabold text-[#1A1C1F]">{matchedTech.name}</span>
                        <ShieldCheck className="h-4 w-4 text-[#00875A]" />
                      </div>
                      <p className="text-xs font-semibold text-[#414754]">
                        {matchedTech.eraClass} Electrician • ★ {matchedTech.rating} ({matchedTech.reviewsCount} reviews)
                      </p>
                      <p className="mt-0.5 text-xs font-bold text-[#00875A]">
                        ETA: 7 mins • 2.4 km away
                      </p>
                    </div>
                  </div>
                </div>

                <div className="mt-3 grid grid-cols-2 gap-2.5">
                  <button
                    type="button"
                    onClick={() => setMaskedCallOpen(true)}
                    className="flex items-center justify-center gap-1.5 rounded-xl bg-[#005AB3] px-3 py-2.5 text-xs font-bold text-white hover:bg-[#00468D]"
                  >
                    <Phone className="h-4 w-4" />
                    Call (Masked Relay)
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      const convId = startConversationWithProvider(matchedTech);
                      onClose();
                      navigate(`/messages?conv=${convId}`);
                    }}
                    className="flex items-center justify-center gap-1.5 rounded-xl border border-[#005AB3] bg-white px-3 py-2.5 text-xs font-bold text-[#005AB3] hover:bg-[#D6E3FF]/40"
                  >
                    <MessageSquare className="h-4 w-4" />
                    Direct Chat
                  </button>
                </div>
              </div>

              {/* Offline SMS Relay Notice */}
              <div className="rounded-xl border border-[#FDC003]/50 bg-[#FFF8E1] px-3.5 py-2.5 text-xs text-[#785900]">
                <strong>Offline SMS Engine Ready:</strong> If data drops, Uganda SMS Bridge automatically relays landmark coordinates ({zone}, {landmark}) to {matchedTech.name}.
              </div>

              {/* Kampala SVG Route Map */}
              <div className="overflow-hidden rounded-2xl border border-[#C0C6D6]/60 bg-[#F1F5F9]">
                <svg viewBox="0 0 400 150" className="h-40 w-full">
                  <rect width="400" height="150" fill="#EEF2F7" />
                  <path d="M0 45 L400 95" stroke="#FFFFFF" strokeWidth="7" />
                  <path d="M90 0 L185 150" stroke="#FFFFFF" strokeWidth="7" />
                  <path d="M0 115 L400 35" stroke="#FFFFFF" strokeWidth="5" />
                  <path
                    d="M95 52 L145 70 L185 88 L285 104"
                    fill="none"
                    stroke="#005AB3"
                    strokeWidth="4"
                    strokeDasharray="6 4"
                    strokeLinecap="round"
                  />
                  <circle cx="95" cy="52" r="10" fill="#005AB3" />
                  <text x="95" y="56" textAnchor="middle" fill="#FFF" fontSize="9" fontWeight="bold">
                    JK
                  </text>
                  <circle cx="285" cy="104" r="9" fill="#BA1A1A" />
                  <rect x="235" y="118" width="100" height="18" rx="4" fill="#FFFFFF" />
                  <text x="285" y="130" textAnchor="middle" fill="#1A1C1F" fontSize="9" fontWeight="bold">
                    You ({zone.slice(0, 12)})
                  </text>
                </svg>
                <div className="flex items-center justify-between bg-[#1A1C1F] px-3.5 py-2 text-[11px] font-bold text-white tabular-nums">
                  <span className="flex items-center gap-1.5">
                    <MapPin className="h-3.5 w-3.5 text-[#FDC003]" /> Kampala North Corridor
                  </span>
                  <span>Speed: 25 km/h | ETA: 7 mins</span>
                </div>
              </div>

              {/* Status Milestones */}
              <div className="grid grid-cols-4 gap-2">
                {(['Accepted', 'Arrived', 'Started', 'Finished'] as const).map((label) => {
                  const active = statusStep === label;
                  return (
                    <button
                      key={label}
                      type="button"
                      onClick={() => {
                        setStatusStep(label);
                        if (createdJobId) {
                          if (label === 'Finished') {
                            updateRequestStatus(createdJobId, 'Completed', 'completed');
                          } else if (label === 'Started') {
                            updateRequestStatus(createdJobId, 'Accepted', 'in_progress');
                          } else {
                            updateRequestStatus(createdJobId, 'Accepted', 'accepted');
                          }
                        }
                      }}
                      className={`flex flex-col items-center rounded-xl border px-2 py-2.5 text-[11px] font-bold transition-colors ${
                        active
                          ? 'border-[#00875A] bg-[#E8F5E9] text-[#1B5E20]'
                          : 'border-[#C0C6D6]/60 bg-white text-[#414754]'
                      }`}
                    >
                      <CheckCircle2 className={`mb-1 h-4 w-4 ${active ? 'text-[#00875A]' : 'text-[#C0C6D6]'}`} />
                      {label}
                    </button>
                  );
                })}
              </div>

              <div className="flex gap-3 pt-1">
                <button
                  type="button"
                  onClick={() => {
                    onClose();
                    navigate(createdJobId ? `/bookings/${createdJobId}` : '/bookings');
                  }}
                  className="flex-1 rounded-xl border border-[#005AB3] px-4 py-3 text-xs font-extrabold text-[#005AB3] hover:bg-[#D6E3FF]/40"
                >
                  Open Live Tracking
                </button>
                <button
                  type="button"
                  onClick={onClose}
                  className="flex-1 rounded-xl bg-[#005AB3] px-4 py-3 text-xs font-extrabold text-white hover:bg-[#00468D]"
                >
                  Done
                </button>
              </div>
            </div>
          )}

          {/* Masked Voice Relay Overlay */}
          {maskedCallOpen && (
            <div className="mt-4 rounded-2xl border border-[#005AB3]/30 bg-[#001B3E] p-4 text-white">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-[11px] font-bold uppercase tracking-wider text-[#D6E3FF]">
                    Privacy-Protected Masked Relay
                  </p>
                  <p className="mt-0.5 text-sm font-extrabold">{matchedTech.name} • +256 77X XXX 094</p>
                  <p className="mt-0.5 text-xs text-white/75">
                    Simulated voice bridge connected (personal numbers hidden)
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => setMaskedCallOpen(false)}
                  className="flex items-center gap-1.5 rounded-xl bg-[#BA1A1A] px-3 py-2 text-xs font-bold text-white"
                >
                  <PhoneOff className="h-4 w-4" />
                  End
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
