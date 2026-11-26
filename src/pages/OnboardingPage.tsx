import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowRight, ShieldCheck, Wallet, Zap } from 'lucide-react';
import { useApp } from '../context/AppContext';

export const OnboardingPage: React.FC = () => {
  const { loginDemoRole } = useApp();
  const navigate = useNavigate();

  const enterDemo = (role: 'customer' | 'electrician' | 'admin', targetPath: string) => {
    loginDemoRole(role);
    navigate(targetPath);
  };

  return (
    <div className="min-h-screen bg-[#F9F9FE] text-[#1A1C1F]">
      <div className="mx-auto flex min-h-screen max-w-6xl flex-col justify-between px-5 py-8 sm:px-8">
        {/* Top Brand Bar */}
        <header className="flex items-center justify-between">
          <div className="flex items-center gap-3">
            <img
              src="/assets/images/app_logo.png"
              alt="MUKS CONNECT"
              className="h-11 w-11 rounded-xl object-contain"
            />
            <div>
              <span className="text-lg font-extrabold tracking-tight text-[#005AB3]">
                MUKS CONNECT
              </span>
              <p className="text-xs font-medium text-[#414754]">
                Uganda&apos;s Verified Electrical Platform
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            <Link
              to="/login"
              className="whitespace-nowrap rounded-xl px-4 py-2 text-sm font-bold text-[#005AB3] hover:bg-[#D6E3FF]/50"
            >
              Sign In
            </Link>
            <Link
              to="/register"
              className="whitespace-nowrap rounded-xl bg-[#005AB3] px-4 py-2 text-sm font-bold text-white hover:bg-[#00468D]"
            >
              Get Started
            </Link>
          </div>
        </header>

        {/* Hero Split */}
        <div className="my-10 grid items-center gap-10 lg:grid-cols-12">
          <div className="space-y-6 lg:col-span-6">
            <div className="inline-flex items-center gap-2 rounded-full bg-[#D6E3FF] px-3.5 py-1.5 text-xs font-bold text-[#00468D]">
              <ShieldCheck className="h-4 w-4" />
              ERA Permit &amp; NIRA NIN Verified Marketplace
            </div>

            <h1 className="text-3xl leading-tight font-extrabold tracking-tight text-[#1A1C1F] sm:text-5xl">
              Connecting Uganda&apos;s Verified{' '}
              <span className="text-[#005AB3]">Electrical Professionals</span>
            </h1>

            <p className="max-w-xl text-base leading-relaxed text-[#414754]">
              Book licensed Class D, C, B, A &amp; X electricians, electrical technicians, and
              engineers across Kampala, Wakiso, Mukono, and Entebbe with MarzPay escrow protection
              and live GPS tracking.
            </p>

            <div className="flex flex-col gap-3 sm:flex-row">
              <Link
                to="/register"
                className="flex items-center justify-center gap-2 rounded-xl bg-[#005AB3] px-6 py-3.5 text-sm font-extrabold text-white shadow-sm hover:bg-[#00468D]"
              >
                Get Started
                <ArrowRight className="h-4 w-4" />
              </Link>
              <Link
                to="/login"
                className="flex items-center justify-center rounded-xl border border-[#C0C6D6] bg-white px-6 py-3.5 text-sm font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
              >
                I already have an account
              </Link>
            </div>

            {/* Key Capabilities */}
            <div className="grid grid-cols-1 gap-3 pt-2 sm:grid-cols-3">
              <div className="rounded-2xl border border-[#C0C6D6]/50 bg-white p-3.5">
                <Zap className="mb-1.5 h-5 w-5 text-[#BA1A1A]" />
                <p className="text-xs font-extrabold text-[#1A1C1F]">24/7 SOS Dispatch</p>
                <p className="mt-0.5 text-[11px] text-[#414754]">Instant hazard matching</p>
              </div>
              <div className="rounded-2xl border border-[#C0C6D6]/50 bg-white p-3.5">
                <Wallet className="mb-1.5 h-5 w-5 text-[#005AB3]" />
                <p className="text-xs font-extrabold text-[#1A1C1F]">MarzPay Escrow</p>
                <p className="mt-0.5 text-[11px] text-[#414754]">MTN &amp; Airtel MoMo</p>
              </div>
              <div className="rounded-2xl border border-[#C0C6D6]/50 bg-white p-3.5">
                <ShieldCheck className="mb-1.5 h-5 w-5 text-[#00875A]" />
                <p className="text-xs font-extrabold text-[#1A1C1F]">URA EFRIS Ready</p>
                <p className="mt-0.5 text-[11px] text-[#414754]">Automated tax receipts</p>
              </div>
            </div>

            {/* Instant Demo Exploration */}
            <div className="rounded-2xl border border-[#C0C6D6]/60 bg-[#F3F3F8] p-4">
              <p className="mb-2.5 text-xs font-bold uppercase tracking-wider text-[#414754]">
                Quick Workspace Preview
              </p>
              <div className="flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={() => enterDemo('customer', '/home')}
                  className="rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#005AB3] shadow-xs hover:bg-[#D6E3FF]"
                >
                  Explore as Client
                </button>
                <button
                  type="button"
                  onClick={() => enterDemo('electrician', '/technician-dashboard')}
                  className="rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#00875A] shadow-xs hover:bg-[#E8F5E9]"
                >
                  Explore as Electrician
                </button>
                <button
                  type="button"
                  onClick={() => enterDemo('admin', '/admin')}
                  className="rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#785900] shadow-xs hover:bg-[#FFDF9E]"
                >
                  Explore Admin Hub
                </button>
              </div>
            </div>
          </div>

          <div className="lg:col-span-6">
            <div className="overflow-hidden rounded-3xl border border-[#C0C6D6]/50 bg-white p-4 shadow-sm sm:p-6">
              <img
                src="/assets/images/onboarding_illustration.png"
                alt="Verified electrical technician inspecting power equipment in Uganda"
                className="h-auto w-full rounded-2xl object-cover"
              />
            </div>
          </div>
        </div>

        {/* Footer Legal Links */}
        <footer className="flex flex-wrap items-center justify-between gap-3 border-t border-[#C0C6D6]/50 pt-5 text-xs text-[#414754]">
          <span>© 2026 MUKS CONNECT • Kampala, Uganda</span>
          <div className="flex items-center gap-4 font-semibold">
            <Link to="/terms" className="hover:text-[#005AB3]">
              Terms &amp; Conditions
            </Link>
            <Link to="/privacy" className="hover:text-[#00875A]">
              Privacy Policy
            </Link>
          </div>
        </footer>
      </div>
    </div>
  );
};
