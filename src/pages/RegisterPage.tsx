import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, Eye, EyeOff, Lock, Mail, Phone, User } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { UGANDA_PHONE_REGEX } from '../utils/format';

export const RegisterPage: React.FC = () => {
  const { setPendingRegistration, showToast } = useApp();
  const navigate = useNavigate();

  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [acceptedTerms, setAcceptedTerms] = useState(false);
  const [acceptedPrivacy, setAcceptedPrivacy] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) {
      showToast('Please enter your full name.', 'error');
      return;
    }
    const cleanPhone = phone.replace(/\s+/g, '');
    if (!UGANDA_PHONE_REGEX.test(cleanPhone)) {
      showToast('Enter a valid Ugandan phone number (e.g. +256772123456 or 0772123456).', 'error');
      return;
    }
    if (!email.includes('@')) {
      showToast('Please enter a valid email address.', 'error');
      return;
    }
    if (password.length < 6) {
      showToast('Password must be at least 6 characters.', 'error');
      return;
    }
    if (password !== confirmPassword) {
      showToast('Passwords do not match.', 'error');
      return;
    }
    if (!acceptedTerms || !acceptedPrivacy) {
      showToast('Please accept both the Terms & Conditions and Privacy Policy.', 'error');
      return;
    }

    setPendingRegistration({
      name: name.trim(),
      phone: cleanPhone,
      email: email.trim(),
      password,
    });
    navigate('/role-selection');
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-[#F9F9FE] px-4 py-10">
      <div className="w-full max-w-lg rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-sm sm:p-8">
        <div className="mb-6 flex items-center justify-between">
          <Link
            to="/onboarding"
            className="flex h-9 w-9 items-center justify-center rounded-xl text-[#414754] hover:bg-[#F3F3F8]"
            aria-label="Back"
          >
            <ArrowLeft className="h-5 w-5" />
          </Link>
          <img
            src="/assets/images/app_logo.png"
            alt="MUKS CONNECT"
            className="h-10 w-10 rounded-xl object-contain"
          />
        </div>

        <h1 className="text-2xl font-extrabold text-[#1A1C1F]">Create Account</h1>
        <p className="mt-1 text-sm text-[#414754]">
          Join MUKS CONNECT to hire or work as a verified electrical professional in Uganda.
        </p>

        <form onSubmit={handleSubmit} className="mt-6 space-y-4">
          <div>
            <label className="mb-1 block text-xs font-bold uppercase tracking-wide text-[#414754]">
              Full Name
            </label>
            <div className="relative">
              <User className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="text"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="e.g. David Mukula"
                className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold uppercase tracking-wide text-[#414754]">
              Ugandan Mobile Number
            </label>
            <div className="relative">
              <Phone className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="tel"
                value={phone}
                onChange={(e) => setPhone(e.target.value)}
                placeholder="+256772123456 or 0772123456"
                className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold uppercase tracking-wide text-[#414754]">
              Email Address
            </label>
            <div className="relative">
              <Mail className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="name@muks.ug"
                className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                Password
              </label>
              <div className="relative">
                <Lock className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Min 6 chars"
                  className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-9 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((prev) => !prev)}
                  className="absolute top-3 right-3 text-[#727785]"
                  aria-label="Toggle password"
                >
                  {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
              </div>
            </div>

            <div>
              <label className="mb-1 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                Confirm Password
              </label>
              <div className="relative">
                <Lock className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  placeholder="Repeat password"
                  className="w-full rounded-xl border border-[#C0C6D6] py-3 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                  required
                />
              </div>
            </div>
          </div>

          <div className="space-y-2.5 rounded-2xl border border-[#C0C6D6]/60 bg-[#F3F3F8] p-3.5 text-xs">
            <label className="flex cursor-pointer items-start gap-2.5">
              <input
                type="checkbox"
                checked={acceptedTerms}
                onChange={(e) => setAcceptedTerms(e.target.checked)}
                className="mt-0.5 h-4 w-4 rounded border-[#C0C6D6] accent-[#005AB3]"
              />
              <span className="text-[#414754]">
                I agree to the{' '}
                <Link to="/terms" className="font-bold text-[#005AB3] underline">
                  Terms &amp; Conditions
                </Link>{' '}
                (governed by the laws of Uganda).
              </span>
            </label>

            <label className="flex cursor-pointer items-start gap-2.5">
              <input
                type="checkbox"
                checked={acceptedPrivacy}
                onChange={(e) => setAcceptedPrivacy(e.target.checked)}
                className="mt-0.5 h-4 w-4 rounded border-[#C0C6D6] accent-[#00875A]"
              />
              <span className="text-[#414754]">
                I accept the{' '}
                <Link to="/privacy" className="font-bold text-[#00875A] underline">
                  Privacy Policy
                </Link>{' '}
                (Uganda Data Protection &amp; Privacy Act, 2019).
              </span>
            </label>
          </div>

          <button
            type="submit"
            className="w-full rounded-xl bg-[#005AB3] py-3.5 text-sm font-extrabold text-white hover:bg-[#00468D]"
          >
            Continue to Role Selection
          </button>
        </form>

        <p className="mt-6 text-center text-sm text-[#414754]">
          Already have an account?{' '}
          <Link to="/login" className="font-bold text-[#005AB3] hover:underline">
            Sign In
          </Link>
        </p>
      </div>
    </div>
  );
};
