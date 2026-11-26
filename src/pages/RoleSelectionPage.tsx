import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, Building2, Cpu, ShieldCheck, User, Wrench } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { UserRole } from '../types';

const ROLE_OPTIONS: Array<{
  role: UserRole;
  title: string;
  desc: string;
  requiresEra: boolean;
  icon: React.FC<{ className?: string }>;
}> = [
  {
    role: 'customer',
    title: 'Client / Homeowner',
    desc: 'Request electrical repairs, house wiring, solar installations, or emergency dispatch.',
    requiresEra: false,
    icon: User,
  },
  {
    role: 'electrician',
    title: 'Electrician',
    desc: 'Domestic & commercial installations, fault diagnostics, and Class D/C ERA services.',
    requiresEra: true,
    icon: Wrench,
  },
  {
    role: 'technician',
    title: 'Electrical Technician',
    desc: 'Maintenance, switchgear testing, generator servicing, and panel troubleshooting.',
    requiresEra: true,
    icon: Cpu,
  },
  {
    role: 'engineer',
    title: 'Electrical Engineer',
    desc: 'High-voltage grids, industrial BOQs, ERB/ERA Class A & X system certifications.',
    requiresEra: true,
    icon: Building2,
  },
];

export const RoleSelectionPage: React.FC = () => {
  const { pendingRegistration, registerAccount, showToast } = useApp();
  const navigate = useNavigate();
  const [selectedRole, setSelectedRole] = useState<UserRole>('customer');
  const [submitting, setSubmitting] = useState(false);

  const handleContinue = async () => {
    const reg = pendingRegistration || {
      name: 'David Mukula',
      email: 'david@muks.ug',
      phone: '+256772123456',
      password: 'password123',
    };

    if (selectedRole === 'customer') {
      setSubmitting(true);
      await registerAccount({
        ...reg,
        role: 'customer',
      });
      setSubmitting(false);
      showToast('Client account ready! Welcome to MUKS CONNECT.', 'success');
      navigate('/home');
      return;
    }

    navigate(`/era-verification?role=${selectedRole}`);
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-[#F9F9FE] px-4 py-10">
      <div className="w-full max-w-xl rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-sm sm:p-8">
        <button
          type="button"
          onClick={() => navigate(-1)}
          className="mb-4 flex h-9 w-9 items-center justify-center rounded-xl text-[#414754] hover:bg-[#F3F3F8]"
          aria-label="Back"
        >
          <ArrowLeft className="h-5 w-5" />
        </button>

        <h1 className="text-2xl font-extrabold text-[#1A1C1F]">Select Your Role</h1>
        <p className="mt-1 text-sm text-[#414754]">
          Choose how you will use MUKS CONNECT. Electrical professionals require ERA &amp; NIRA
          verification.
        </p>

        <div className="mt-6 space-y-3">
          {ROLE_OPTIONS.map((opt) => {
            const Icon = opt.icon;
            const active = selectedRole === opt.role;
            return (
              <button
                key={opt.role}
                type="button"
                onClick={() => setSelectedRole(opt.role)}
                className={`flex w-full items-start gap-4 rounded-2xl border p-4 text-left transition-all ${
                  active
                    ? 'border-[#005AB3] bg-[#D6E3FF]/35 shadow-xs'
                    : 'border-[#C0C6D6]/70 bg-white hover:bg-[#F3F3F8]'
                }`}
              >
                <div
                  className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl ${
                    active ? 'bg-[#005AB3] text-white' : 'bg-[#F3F3F8] text-[#005AB3]'
                  }`}
                >
                  <Icon className="h-5 w-5" />
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-sm font-extrabold text-[#1A1C1F]">{opt.title}</span>
                    {opt.requiresEra && (
                      <span className="inline-flex items-center gap-1 rounded-md bg-[#FFDF9E] px-2 py-0.5 text-[10px] font-bold text-[#5B4300]">
                        <ShieldCheck className="h-3 w-3" /> ERA Verification
                      </span>
                    )}
                  </div>
                  <p className="mt-1 text-xs leading-relaxed text-[#414754]">{opt.desc}</p>
                </div>
              </button>
            );
          })}
        </div>

        <button
          type="button"
          onClick={handleContinue}
          disabled={submitting}
          className="mt-6 w-full rounded-xl bg-[#005AB3] py-3.5 text-sm font-extrabold text-white hover:bg-[#00468D] disabled:opacity-60"
        >
          {submitting
            ? 'Creating Account...'
            : selectedRole === 'customer'
              ? 'Complete Registration'
              : 'Proceed to ERA & NIRA Portal'}
        </button>
      </div>
    </div>
  );
};
