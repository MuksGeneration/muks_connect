import React, { useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import {
  ArrowLeft,
  BadgeCheck,
  Camera,
  CheckCircle2,
  FileUp,
  Hourglass,
  Shield,
  Sparkles,
} from 'lucide-react';
import { ERA_CLASSES } from '../data/seedData';
import { NIRA_NIN_REGEX } from '../utils/format';
import { useApp } from '../context/AppContext';
import { UserRole } from '../types';

export const EraVerificationPage: React.FC = () => {
  const { pendingRegistration, registerAccount, user, showToast } = useApp();
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const roleParam = (searchParams.get('role') as UserRole) || user?.role || 'electrician';

  const [nin, setNin] = useState(user?.nin || '');
  const [selectedClass, setSelectedClass] = useState(user?.eraClass || 'Class D');
  const [idFileName, setIdFileName] = useState<string | null>(null);
  const [permitFileName, setPermitFileName] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [pendingModalOpen, setPendingModalOpen] = useState(false);

  const selectedClassMeta = ERA_CLASSES.find((c) => c.eraClass === selectedClass) || ERA_CLASSES[0];

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const formattedNin = nin.trim().toUpperCase();
    if (!NIRA_NIN_REGEX.test(formattedNin)) {
      showToast('Invalid NIN format. Must be 14 characters starting with CM or CF.', 'error');
      return;
    }
    if (!idFileName) {
      showToast('Please upload your National ID scan to verify identity.', 'error');
      return;
    }
    if (!permitFileName) {
      showToast('Please upload your ERA permit certificate to proceed.', 'error');
      return;
    }

    setSubmitting(true);
    const rawName = pendingRegistration?.name || user?.displayName || 'David Mukula';
    const baseName = rawName.replace(/\s*\([^)]*Class\s+[A-Z]\)$/, '').trim();
    await registerAccount({
      name: `${baseName} (${roleParam.toUpperCase()} - ${selectedClassMeta.badge})`,
      email: pendingRegistration?.email || user?.email || 'tech@muks.ug',
      phone: pendingRegistration?.phone || user?.phoneNumber || '+256772123456',
      password: pendingRegistration?.password || '123456',
      role: roleParam === 'customer' ? 'electrician' : roleParam,
      eraClass: selectedClass,
      nin: formattedNin,
      permitFileName,
      idFileName,
    });
    setSubmitting(false);
    setPendingModalOpen(true);
  };

  return (
    <div className="min-h-screen bg-[#F9F9FE] px-4 py-8">
      <div className="mx-auto max-w-2xl">
        <button
          type="button"
          onClick={() => navigate(-1)}
          className="mb-4 flex h-9 w-9 items-center justify-center rounded-xl text-[#414754] hover:bg-white"
          aria-label="Back"
        >
          <ArrowLeft className="h-5 w-5" />
        </button>

        {/* Banner */}
        <div className="rounded-3xl bg-gradient-to-br from-[#005AB3] to-[#003D7A] p-6 text-white shadow-sm">
          <div className="flex items-center gap-3">
            <Shield className="h-8 w-8 text-[#FABD00]" />
            <div>
              <h1 className="text-xl font-extrabold">ERA &amp; Identity Portal</h1>
              <p className="text-xs text-white/80">
                Submit your NIRA &amp; ERA credentials to obtain the verified badge for{' '}
                <span className="font-bold capitalize">{roleParam}</span> services in Uganda.
              </p>
            </div>
          </div>
        </div>

        <form onSubmit={handleSubmit} className="mt-6 space-y-6 rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-xs">
          {/* 1. NIRA NIN */}
          <section className="space-y-3">
            <div>
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                1. Identity Verification (NIRA)
              </h2>
              <p className="mt-0.5 text-xs text-[#414754]">
                Enter your 14-character Ugandan National Identification Number (NIN). Must start with CM or CF.
              </p>
            </div>

            <div className="relative">
              <BadgeCheck className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="text"
                maxLength={14}
                value={nin}
                onChange={(e) => setNin(e.target.value.toUpperCase())}
                placeholder="e.g. CM8501234567XY"
                className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-4 pl-10 font-mono text-sm uppercase focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>

            <label className="flex cursor-pointer items-center justify-between gap-3 rounded-2xl border-2 border-dashed border-[#C0C6D6] bg-[#F9F9FE] px-4 py-4 hover:border-[#005AB3]">
              <div className="flex items-center gap-3">
                {idFileName ? (
                  <CheckCircle2 className="h-6 w-6 text-[#00875A]" />
                ) : (
                  <Camera className="h-6 w-6 text-[#005AB3]" />
                )}
                <div>
                  <p className={`text-sm font-bold ${idFileName ? 'text-[#00875A]' : 'text-[#1A1C1F]'}`}>
                    {idFileName || 'Tap to Upload National ID Card Scan'}
                  </p>
                  <p className="text-[11px] text-[#414754]">PDF, JPG, or PNG accepted</p>
                </div>
              </div>
              <span className="rounded-lg bg-[#D6E3FF] px-3 py-1 text-xs font-bold text-[#00468D]">
                {idFileName ? 'Change' : 'Browse'}
              </span>
              <input
                type="file"
                accept=".pdf,.jpg,.jpeg,.png"
                className="hidden"
                onChange={(e) => {
                  const f = e.target.files?.[0];
                  if (f) {
                    setIdFileName(f.name);
                    showToast(`National ID selected: ${f.name}`, 'success');
                  }
                }}
              />
            </label>
          </section>

          {/* 2. ERA Installation Permit */}
          <section className="space-y-3 border-t border-[#C0C6D6]/40 pt-5">
            <h2 className="text-base font-extrabold text-[#1A1C1F]">
              2. ERA Installation Permit Certificate
            </h2>

            <select
              value={selectedClass}
              onChange={(e) => {
                setSelectedClass(e.target.value);
                setPermitFileName(null);
              }}
              className="w-full rounded-xl border border-[#C0C6D6] bg-white px-4 py-3 text-sm font-semibold focus:border-[#005AB3] focus:outline-none"
            >
              {ERA_CLASSES.map((c) => (
                <option key={c.eraClass} value={c.eraClass}>
                  {c.label}
                </option>
              ))}
            </select>

            <div className="rounded-2xl border border-[#FFEFA6] bg-[#FFFEFA] p-4">
              <p className="text-xs font-extrabold text-[#785900]">
                Scope for {selectedClassMeta.eraClass}:
              </p>
              <p className="mt-1 text-xs leading-relaxed text-[#6C5000]">{selectedClassMeta.desc}</p>
              <div className="mt-2.5 flex items-center gap-1.5 text-xs font-extrabold text-[#261A00]">
                <Sparkles className="h-4 w-4 text-[#FABD00]" />
                Profile Badge: {selectedClassMeta.badge}
              </div>
            </div>

            <label className="flex cursor-pointer items-center justify-between gap-3 rounded-2xl border-2 border-dashed border-[#C0C6D6] bg-[#F9F9FE] px-4 py-4 hover:border-[#005AB3]">
              <div className="flex items-center gap-3">
                {permitFileName ? (
                  <CheckCircle2 className="h-6 w-6 text-[#00875A]" />
                ) : (
                  <FileUp className="h-6 w-6 text-[#005AB3]" />
                )}
                <div>
                  <p className={`text-sm font-bold ${permitFileName ? 'text-[#00875A]' : 'text-[#1A1C1F]'}`}>
                    {permitFileName || 'Tap to Upload ERA Certificate (PDF/Image)'}
                  </p>
                  <p className="text-[11px] text-[#414754]">Must match selected ERA Class</p>
                </div>
              </div>
              <span className="rounded-lg bg-[#D6E3FF] px-3 py-1 text-xs font-bold text-[#00468D]">
                {permitFileName ? 'Change' : 'Browse'}
              </span>
              <input
                type="file"
                accept=".pdf,.jpg,.jpeg,.png"
                className="hidden"
                onChange={(e) => {
                  const f = e.target.files?.[0];
                  if (f) {
                    setPermitFileName(f.name);
                    showToast(`ERA Certificate selected: ${f.name}`, 'success');
                  }
                }}
              />
            </label>
          </section>

          <div className="rounded-xl border border-[#005AB3]/20 bg-[#D6E3FF]/30 p-3 text-xs text-[#414754]">
            By submitting, you agree to comply with the{' '}
            <Link to="/terms" className="font-bold text-[#005AB3] underline">
              Terms &amp; Conditions
            </Link>
            ,{' '}
            <Link to="/privacy" className="font-bold text-[#00875A] underline">
              Privacy Policy
            </Link>
            , and Ugandan Electrical Safety Code.
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-xl bg-[#005AB3] py-3.5 text-sm font-extrabold text-white hover:bg-[#00468D] disabled:opacity-60"
          >
            {submitting ? 'Submitting Credentials...' : 'Complete Verification'}
          </button>
        </form>
      </div>

      {pendingModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div className="mb-3 flex items-center gap-2.5">
              <Hourglass className="h-7 w-7 text-[#FABD00]" />
              <h2 className="text-lg font-extrabold text-[#1A1C1F]">Pending Admin Review</h2>
            </div>
            <p className="text-sm leading-relaxed text-[#414754]">
              Your NIRA ID (<span className="font-mono font-bold text-[#1A1C1F]">{nin}</span>) and{' '}
              <strong>{selectedClass}</strong> permit have been submitted for administrator review.
              You are signed in automatically, while online dispatch features remain locked until an
              Admin approves your documents.
            </p>
            <button
              type="button"
              onClick={() => {
                setPendingModalOpen(false);
                navigate('/technician-dashboard');
              }}
              className="mt-6 w-full rounded-xl bg-[#005AB3] py-3 text-sm font-extrabold text-white hover:bg-[#00468D]"
            >
              Proceed to Workspace
            </button>
          </div>
        </div>
      )}
    </div>
  );
};
