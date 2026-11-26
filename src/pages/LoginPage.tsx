import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, Eye, EyeOff, Lock, Mail, X } from 'lucide-react';
import { useApp } from '../context/AppContext';

export const LoginPage: React.FC = () => {
  const { loginWithEmail, loginWithGoogle, loginDemoRole, showToast } = useApp();
  const navigate = useNavigate();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [forgotOpen, setForgotOpen] = useState(false);
  const [resetEmail, setResetEmail] = useState('');

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email.trim() || !password) {
      showToast('Please enter both email and password.', 'error');
      return;
    }
    setSubmitting(true);
    const ok = await loginWithEmail(email, password);
    setSubmitting(false);
    if (ok) {
      const lower = email.toLowerCase();
      if (lower.includes('admin')) navigate('/admin');
      else if (lower.includes('tech') || lower.includes('elec') || lower.includes('eng')) {
        navigate('/technician-dashboard');
      } else {
        navigate('/home');
      }
    }
  };

  const handleDemoLogin = (role: 'customer' | 'electrician' | 'admin') => {
    loginDemoRole(role);
    navigate(role === 'admin' ? '/admin' : role === 'electrician' ? '/technician-dashboard' : '/home');
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-[#F9F9FE] px-4 py-10">
      <div className="w-full max-w-md rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-sm sm:p-8">
        <div className="mb-6 flex items-center justify-between">
          <Link
            to="/onboarding"
            className="flex h-9 w-9 items-center justify-center rounded-xl text-[#414754] hover:bg-[#F3F3F8]"
            aria-label="Back to onboarding"
          >
            <ArrowLeft className="h-5 w-5" />
          </Link>
          <img
            src="/assets/images/app_logo.png"
            alt="MUKS CONNECT"
            className="h-10 w-10 rounded-xl object-contain"
          />
        </div>

        <h1 className="text-2xl font-extrabold text-[#1A1C1F]">Welcome Back</h1>
        <p className="mt-1 text-sm text-[#414754]">
          Sign in to access verified electrical bookings, escrow wallet, and live dispatch.
        </p>

        <form onSubmit={handleLogin} className="mt-6 space-y-4">
          <div>
            <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
              Email Address
            </label>
            <div className="relative">
              <Mail className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="name@muks.ug"
                className="w-full rounded-xl border border-[#C0C6D6] bg-white py-3 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
            </div>
          </div>

          <div>
            <div className="mb-1.5 flex items-center justify-between">
              <label className="text-xs font-bold uppercase tracking-wide text-[#414754]">
                Password
              </label>
              <button
                type="button"
                onClick={() => {
                  setResetEmail(email);
                  setForgotOpen(true);
                }}
                className="text-xs font-bold text-[#005AB3] hover:underline"
              >
                Forgot Password?
              </button>
            </div>
            <div className="relative">
              <Lock className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
              <input
                type={showPassword ? 'text' : 'password'}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Enter your password"
                className="w-full rounded-xl border border-[#C0C6D6] bg-white py-3 pr-10 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
                required
              />
              <button
                type="button"
                onClick={() => setShowPassword((prev) => !prev)}
                className="absolute top-3 right-3 text-[#727785] hover:text-[#1A1C1F]"
                aria-label="Toggle password visibility"
              >
                {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
              </button>
            </div>
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-xl bg-[#005AB3] py-3.5 text-sm font-extrabold text-white hover:bg-[#00468D] disabled:opacity-60"
          >
            {submitting ? 'Signing in...' : 'Sign In'}
          </button>
        </form>

        <div className="my-5 flex items-center gap-3">
          <div className="h-px flex-1 bg-[#C0C6D6]/60" />
          <span className="text-xs font-semibold text-[#727785]">OR</span>
          <div className="h-px flex-1 bg-[#C0C6D6]/60" />
        </div>

        <button
          type="button"
          onClick={async () => {
            await loginWithGoogle();
            navigate('/home');
          }}
          className="flex w-full items-center justify-center gap-2 rounded-xl border border-[#C0C6D6] bg-white py-3 text-sm font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
        >
          <span>Continue with Google</span>
        </button>

        {/* Quick Demo Accounts */}
        <div className="mt-6 rounded-2xl border border-[#C0C6D6]/50 bg-[#F3F3F8] p-3.5">
          <p className="mb-2 text-[11px] font-bold uppercase tracking-wider text-[#414754]">
            Instant Demo Sign-In
          </p>
          <div className="grid grid-cols-3 gap-2">
            <button
              type="button"
              onClick={() => handleDemoLogin('customer')}
              className="rounded-xl bg-white py-2 text-xs font-bold text-[#005AB3] hover:bg-[#D6E3FF]"
            >
              Client
            </button>
            <button
              type="button"
              onClick={() => handleDemoLogin('electrician')}
              className="rounded-xl bg-white py-2 text-xs font-bold text-[#00875A] hover:bg-[#E8F5E9]"
            >
              Electrician
            </button>
            <button
              type="button"
              onClick={() => handleDemoLogin('admin')}
              className="rounded-xl bg-white py-2 text-xs font-bold text-[#785900] hover:bg-[#FFDF9E]"
            >
              Admin
            </button>
          </div>
        </div>

        <p className="mt-6 text-center text-sm text-[#414754]">
          Don&apos;t have an account?{' '}
          <Link to="/register" className="font-bold text-[#005AB3] hover:underline">
            Register
          </Link>
        </p>
      </div>

      {/* Forgot Password Modal */}
      {forgotOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-sm rounded-2xl bg-white p-6 shadow-xl">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">Reset Password</h2>
              <button
                type="button"
                onClick={() => setForgotOpen(false)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="mb-4 text-xs text-[#414754]">
              Enter your registered email address to receive a password reset link.
            </p>
            <input
              type="email"
              value={resetEmail}
              onChange={(e) => setResetEmail(e.target.value)}
              placeholder="name@muks.ug"
              className="mb-4 w-full rounded-xl border border-[#C0C6D6] px-3 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
            />
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setForgotOpen(false)}
                className="rounded-xl px-4 py-2 text-xs font-bold text-[#414754] hover:bg-[#F3F3F8]"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => {
                  if (!resetEmail.includes('@')) {
                    showToast('Please enter a valid email address.', 'error');
                    return;
                  }
                  setForgotOpen(false);
                  showToast(`Password reset instructions sent to ${resetEmail}.`, 'success');
                }}
                className="rounded-xl bg-[#005AB3] px-4 py-2 text-xs font-bold text-white hover:bg-[#00468D]"
              >
                Send Link
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
