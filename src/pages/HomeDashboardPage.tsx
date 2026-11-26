import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowRight,
  Building2,
  Cpu,
  MapPin,
  Search,
  ShieldCheck,
  Star,
  Wrench,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { EmergencyDispatchModal } from '../components/EmergencyDispatchModal';
import { useApp } from '../context/AppContext';
import { formatUgx } from '../utils/format';

export const HomeDashboardPage: React.FC = () => {
  const { user, providers, requests } = useApp();
  const navigate = useNavigate();
  const [searchQuery, setSearchQuery] = useState('');
  const [emergencyOpen, setEmergencyOpen] = useState(false);

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    navigate(`/provider-list${searchQuery.trim() ? `?q=${encodeURIComponent(searchQuery.trim())}` : ''}`);
  };

  const activeRequests = requests.filter((r) => r.status === 'Pending' || r.status === 'Accepted');

  return (
    <AppShell title="Client Home">
      <div className="space-y-7">
        {/* Greeting + Search Header */}
        <section className="rounded-3xl bg-gradient-to-br from-[#005AB3] to-[#003D7A] p-6 text-white shadow-sm sm:p-8">
          <div className="flex flex-col justify-between gap-6 lg:flex-row lg:items-center">
            <div className="space-y-2">
              <p className="text-xs font-bold uppercase tracking-wider text-[#D6E3FF]">
                Kampala &amp; Uganda Network
              </p>
              <h1 className="text-2xl font-extrabold sm:text-3xl">
                Hello, {user?.displayName || 'Valued Client'}
              </h1>
              <p className="max-w-xl text-sm text-white/85">
                Find ERA-certified electricians, technicians, and electrical engineers backed by
                MarzPay escrow protection.
              </p>
            </div>

            <form onSubmit={handleSearch} className="flex w-full max-w-md items-center gap-2">
              <div className="relative flex-1">
                <Search className="pointer-events-none absolute top-3.5 left-3.5 h-4 w-4 text-[#727785]" />
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Search wiring, solar, breaker repair..."
                  className="w-full rounded-xl bg-white py-3 pr-4 pl-10 text-sm text-[#1A1C1F] placeholder-[#727785] focus:outline-none"
                />
              </div>
              <button
                type="submit"
                className="shrink-0 rounded-xl bg-[#FDC003] px-4 py-3 text-sm font-extrabold text-[#261A00] hover:bg-[#FABD00]"
              >
                Search
              </button>
            </form>
          </div>
        </section>

        {/* Emergency Dispatch Banner */}
        <section className="flex flex-col justify-between gap-4 rounded-2xl border border-[#BA1A1A]/30 bg-[#FFDAD6]/45 p-5 sm:flex-row sm:items-center">
          <div className="flex items-start gap-3.5">
            <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-[#BA1A1A] text-white">
              <AlertTriangle className="h-6 w-6" />
            </div>
            <div>
              <h2 className="text-base font-extrabold text-[#93000A]">
                Electrical Emergency? Sparking Board or Live Cable?
              </h2>
              <p className="mt-0.5 text-xs font-medium text-[#414754]">
                Trigger 24/7 Priority SOS Dispatch to match with the nearest Class D/C licensed
                responder with masked call relay &amp; offline SMS backup.
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={() => setEmergencyOpen(true)}
            className="shrink-0 whitespace-nowrap rounded-xl bg-[#BA1A1A] px-5 py-3 text-xs font-extrabold text-white shadow-xs hover:bg-[#93000A]"
          >
            SOS Emergency Dispatch
          </button>
        </section>

        {/* Categories */}
        <section>
          <div className="mb-3 flex items-center justify-between">
            <h2 className="text-lg font-extrabold text-[#1A1C1F]">Professional Categories</h2>
            <Link
              to="/provider-list"
              className="flex items-center gap-1 text-xs font-bold text-[#005AB3] hover:underline"
            >
              Browse All <ArrowRight className="h-3.5 w-3.5" />
            </Link>
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            {[
              {
                label: 'Electricians',
                sub: 'Home wiring, sockets, breakers & lighting',
                filter: 'Electrician',
                icon: Wrench,
                tone: 'bg-[#D6E3FF] text-[#00468D]',
              },
              {
                label: 'Electrical Technicians',
                sub: 'Commercial panels, inverters & fault tracing',
                filter: 'Electrical Technician',
                icon: Cpu,
                tone: 'bg-[#FFDF9E] text-[#5B4300]',
              },
              {
                label: 'Electrical Engineers',
                sub: 'High-voltage grids, solar plants & ERA sign-off',
                filter: 'Electrical Engineer',
                icon: Building2,
                tone: 'bg-[#E8F5E9] text-[#1B5E20]',
              },
            ].map((cat) => {
              const Icon = cat.icon;
              return (
                <button
                  key={cat.label}
                  type="button"
                  onClick={() => navigate(`/provider-list?category=${encodeURIComponent(cat.filter)}`)}
                  className="flex items-start gap-3.5 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 text-left transition-all hover:border-[#005AB3] hover:shadow-xs"
                >
                  <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl ${cat.tone}`}>
                    <Icon className="h-5 w-5" />
                  </div>
                  <div>
                    <p className="text-sm font-extrabold text-[#1A1C1F]">{cat.label}</p>
                    <p className="mt-0.5 text-xs text-[#414754]">{cat.sub}</p>
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        {/* Top Rated Professionals */}
        <section>
          <div className="mb-3 flex items-center justify-between">
            <h2 className="text-lg font-extrabold text-[#1A1C1F]">Top Rated Professionals</h2>
            <Link to="/provider-list" className="text-xs font-bold text-[#005AB3] hover:underline">
              See Directory
            </Link>
          </div>

          <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
            {providers.map((provider) => (
              <div
                key={provider.id}
                className="flex flex-col justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 shadow-2xs transition-shadow hover:shadow-md"
              >
                <div>
                  <div className="flex items-start gap-3.5">
                    <SafeAvatar
                      src={provider.avatarAsset}
                      name={provider.name}
                      className="h-14 w-14 border border-[#C0C6D6]"
                    />
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-1.5">
                        <h3 className="truncate text-sm font-extrabold text-[#1A1C1F]">
                          {provider.name}
                        </h3>
                        {provider.verified && (
                          <ShieldCheck className="h-4 w-4 shrink-0 text-[#00875A]" />
                        )}
                      </div>
                      <p className="text-xs font-semibold text-[#005AB3]">
                        {provider.specialty} • {provider.eraClass}
                      </p>
                      <div className="mt-1 flex items-center gap-3 text-xs text-[#414754] tabular-nums">
                        <span className="flex items-center gap-1 font-bold text-[#1A1C1F]">
                          <Star className="h-3.5 w-3.5 fill-[#FABD00] text-[#FABD00]" />
                          {provider.rating.toFixed(1)} ({provider.reviewsCount})
                        </span>
                        <span className="flex items-center gap-1">
                          <MapPin className="h-3.5 w-3.5 text-[#727785]" />
                          {provider.location}
                        </span>
                      </div>
                    </div>
                  </div>

                  <p className="mt-3 line-clamp-2 text-xs leading-relaxed text-[#414754]">
                    {provider.biography}
                  </p>
                </div>

                <div className="mt-4 flex items-center gap-2 border-t border-[#C0C6D6]/40 pt-3">
                  <Link
                    to={`/technician-profile/${provider.id}`}
                    className="flex-1 rounded-xl border border-[#C0C6D6] py-2 text-center text-xs font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
                  >
                    View Profile
                  </Link>
                  <Link
                    to={`/service-request/${provider.id}`}
                    className="flex-1 rounded-xl bg-[#005AB3] py-2 text-center text-xs font-bold text-white hover:bg-[#00468D]"
                  >
                    Request Service
                  </Link>
                </div>
              </div>
            ))}
          </div>
        </section>

        {/* Active Requests Strip */}
        {activeRequests.length > 0 && (
          <section>
            <div className="mb-3 flex items-center justify-between">
              <h2 className="text-lg font-extrabold text-[#1A1C1F]">Active Service Requests</h2>
              <Link to="/bookings" className="text-xs font-bold text-[#005AB3] hover:underline">
                View All ({requests.length})
              </Link>
            </div>
            <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
              {activeRequests.slice(0, 2).map((req) => (
                <Link
                  key={req.id}
                  to={`/bookings/${req.id}`}
                  className="flex items-center justify-between gap-3 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 hover:border-[#005AB3]"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <span
                        className={`rounded-md px-2 py-0.5 text-[10px] font-extrabold uppercase ${
                          req.status === 'Accepted'
                            ? 'bg-[#E8F5E9] text-[#1B5E20]'
                            : 'bg-[#FFDF9E] text-[#5B4300]'
                        }`}
                      >
                        {req.status}
                      </span>
                      <span className="truncate text-xs font-bold text-[#414754]">
                        {req.providerName}
                      </span>
                    </div>
                    <p className="mt-1 truncate text-sm font-extrabold text-[#1A1C1F]">
                      {req.serviceType}
                    </p>
                    <p className="mt-0.5 truncate text-xs text-[#414754]">{req.location}</p>
                  </div>
                  <div className="shrink-0 text-right tabular-nums">
                    <p className="text-xs font-extrabold text-[#005AB3]">
                      {formatUgx(req.amountUgx)}
                    </p>
                    <p className="mt-1 text-[11px] font-semibold text-[#414754]">Track →</p>
                  </div>
                </Link>
              ))}
            </div>
          </section>
        )}
      </div>

      <EmergencyDispatchModal open={emergencyOpen} onClose={() => setEmergencyOpen(false)} />
    </AppShell>
  );
};
