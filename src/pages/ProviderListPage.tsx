import React, { useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { MapPin, Search, ShieldCheck, SlidersHorizontal, Star, X } from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';

const SKILLS = [
  'All Skills',
  'Electrical Installation',
  'Wiring & Rewiring',
  'Fault Finding & Repair',
  'Commercial Wiring',
  'Industrial Installation',
  'Solar System Setup',
  'Emergency Repair',
];

export const ProviderListPage: React.FC = () => {
  const { providers } = useApp();
  const [searchParams] = useSearchParams();

  const [query, setQuery] = useState(searchParams.get('q') || '');
  const [categoryFilter, setCategoryFilter] = useState(searchParams.get('category') || 'All');
  const [filterModalOpen, setFilterModalOpen] = useState(false);

  // Advanced Filter states
  const [eraOnly, setEraOnly] = useState(false);
  const [minRating, setMinRating] = useState(0);
  const [selectedSkill, setSelectedSkill] = useState('All Skills');
  const [maxDistanceKm, setMaxDistanceKm] = useState(50);

  const filteredProviders = useMemo(() => {
    const q = query.trim().toLowerCase();
    return providers.filter((p) => {
      if (categoryFilter !== 'All' && p.specialty !== categoryFilter) return false;
      if (eraOnly && !p.verified) return false;
      if (minRating > 0 && p.rating < minRating) return false;
      if (selectedSkill !== 'All Skills' && !p.services.includes(selectedSkill)) return false;
      if (p.distanceKm > maxDistanceKm) return false;
      if (!q) return true;
      return (
        p.name.toLowerCase().includes(q) ||
        p.specialty.toLowerCase().includes(q) ||
        p.location.toLowerCase().includes(q) ||
        p.services.some((s) => s.toLowerCase().includes(q))
      );
    });
  }, [providers, query, categoryFilter, eraOnly, minRating, selectedSkill, maxDistanceKm]);

  const activeFiltersCount =
    (eraOnly ? 1 : 0) +
    (minRating > 0 ? 1 : 0) +
    (selectedSkill !== 'All Skills' ? 1 : 0) +
    (maxDistanceKm < 50 ? 1 : 0);

  return (
    <AppShell title="Verified Professionals">
      <div className="space-y-5">
        {/* Search & Filter Toolbar */}
        <div className="flex flex-col gap-3 rounded-2xl border border-[#C0C6D6]/60 bg-white p-4 sm:flex-row sm:items-center">
          <div className="relative flex-1">
            <Search className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#727785]" />
            <input
              type="text"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search name, Kampala/Wakiso/Mukono, solar, rewiring..."
              className="w-full rounded-xl border border-[#C0C6D6] py-2.5 pr-4 pl-10 text-sm focus:border-[#005AB3] focus:outline-none"
            />
          </div>
          <button
            type="button"
            onClick={() => setFilterModalOpen(true)}
            className="flex shrink-0 items-center justify-center gap-2 rounded-xl border border-[#005AB3] bg-[#D6E3FF]/30 px-4 py-2.5 text-xs font-extrabold text-[#00468D] hover:bg-[#D6E3FF]/60"
          >
            <SlidersHorizontal className="h-4 w-4" />
            Advanced Filters{activeFiltersCount > 0 ? ` (${activeFiltersCount})` : ''}
          </button>
        </div>

        {/* Category Chips */}
        <div className="flex flex-wrap gap-2">
          {['All', 'Electrician', 'Electrical Technician', 'Electrical Engineer'].map((cat) => {
            const active = categoryFilter === cat;
            return (
              <button
                key={cat}
                type="button"
                onClick={() => setCategoryFilter(cat)}
                className={`rounded-xl px-3.5 py-2 text-xs font-bold transition-colors ${
                  active
                    ? 'bg-[#005AB3] text-white'
                    : 'border border-[#C0C6D6]/60 bg-white text-[#414754] hover:bg-[#F3F3F8]'
                }`}
              >
                {cat}
              </button>
            );
          })}
        </div>

        {/* Results */}
        {filteredProviders.length === 0 ? (
          <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-10 text-center">
            <p className="text-base font-extrabold text-[#1A1C1F]">
              No matching professionals found
            </p>
            <p className="mt-1 text-xs text-[#414754]">
              Try clearing your search query or expanding the proximity radius.
            </p>
            <button
              type="button"
              onClick={() => {
                setQuery('');
                setCategoryFilter('All');
                setEraOnly(false);
                setMinRating(0);
                setSelectedSkill('All Skills');
                setMaxDistanceKm(50);
              }}
              className="mt-4 rounded-xl bg-[#005AB3] px-4 py-2 text-xs font-bold text-white"
            >
              Reset All Filters
            </button>
          </div>
        ) : (
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            {filteredProviders.map((provider) => (
              <div
                key={provider.id}
                className="flex flex-col justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-5 shadow-2xs"
              >
                <div className="flex items-start gap-4">
                  <SafeAvatar
                    src={provider.avatarAsset}
                    name={provider.name}
                    className="h-16 w-16 border border-[#C0C6D6]"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center justify-between gap-2">
                      <div className="flex min-w-0 items-center gap-1.5">
                        <h3 className="truncate text-base font-extrabold text-[#1A1C1F]">
                          {provider.name}
                        </h3>
                        {provider.verified && (
                          <ShieldCheck className="h-4 w-4 shrink-0 text-[#00875A]" />
                        )}
                      </div>
                      <span className="shrink-0 rounded-md bg-[#D6E3FF] px-2 py-0.5 text-[10px] font-bold text-[#00468D]">
                        {provider.eraClass}
                      </span>
                    </div>

                    <p className="text-xs font-semibold text-[#005AB3]">{provider.specialty}</p>

                    <div className="mt-1.5 flex flex-wrap items-center gap-3 text-xs text-[#414754] tabular-nums">
                      <span className="flex items-center gap-1 font-bold text-[#1A1C1F]">
                        <Star className="h-3.5 w-3.5 fill-[#FABD00] text-[#FABD00]" />
                        {provider.rating.toFixed(1)} ({provider.reviewsCount})
                      </span>
                      <span className="flex items-center gap-1">
                        <MapPin className="h-3.5 w-3.5 text-[#727785]" />
                        {provider.location} • {provider.distanceKm.toFixed(1)} km
                      </span>
                    </div>

                    <div className="mt-2.5 flex flex-wrap gap-1.5">
                      {provider.services.slice(0, 3).map((srv) => (
                        <span
                          key={srv}
                          className="rounded-md bg-[#F3F3F8] px-2 py-0.5 text-[11px] font-medium text-[#414754]"
                        >
                          {srv}
                        </span>
                      ))}
                    </div>
                  </div>
                </div>

                <div className="mt-4 flex gap-2 border-t border-[#C0C6D6]/40 pt-3">
                  <Link
                    to={`/technician-profile/${provider.id}`}
                    className="flex-1 rounded-xl border border-[#C0C6D6] py-2.5 text-center text-xs font-bold text-[#1A1C1F] hover:bg-[#F3F3F8]"
                  >
                    View Profile
                  </Link>
                  <Link
                    to={`/service-request/${provider.id}`}
                    className="flex-1 rounded-xl bg-[#005AB3] py-2.5 text-center text-xs font-bold text-white hover:bg-[#00468D]"
                  >
                    Book Now
                  </Link>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Advanced Filters Modal */}
      {filterModalOpen && (
        <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/50 sm:items-center sm:p-4">
          <div className="w-full max-w-md rounded-t-3xl bg-white p-6 shadow-2xl sm:rounded-3xl">
            <div className="mb-4 flex items-center justify-between border-b border-[#C0C6D6]/40 pb-3">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">Advanced Provider Filters</h2>
              <button
                type="button"
                onClick={() => setFilterModalOpen(false)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="space-y-5">
              <label className="flex cursor-pointer items-center justify-between rounded-xl border border-[#C0C6D6]/60 bg-[#F9F9FE] p-3.5">
                <div>
                  <p className="text-sm font-bold text-[#1A1C1F]">ERA Certified Only</p>
                  <p className="text-xs text-[#414754]">Show only verified permit holders</p>
                </div>
                <input
                  type="checkbox"
                  checked={eraOnly}
                  onChange={(e) => setEraOnly(e.target.checked)}
                  className="h-5 w-5 accent-[#005AB3]"
                />
              </label>

              <div>
                <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                  Minimum Rating
                </label>
                <div className="grid grid-cols-4 gap-2">
                  {[0, 4.0, 4.5, 4.8].map((r) => (
                    <button
                      key={r}
                      type="button"
                      onClick={() => setMinRating(r)}
                      className={`rounded-xl py-2 text-xs font-bold ${
                        minRating === r
                          ? 'bg-[#005AB3] text-white'
                          : 'border border-[#C0C6D6] bg-white text-[#414754]'
                      }`}
                    >
                      {r === 0 ? 'Any' : `${r}+ ★`}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-[#414754]">
                  Technical Skill
                </label>
                <select
                  value={selectedSkill}
                  onChange={(e) => setSelectedSkill(e.target.value)}
                  className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-medium focus:border-[#005AB3] focus:outline-none"
                >
                  {SKILLS.map((s) => (
                    <option key={s} value={s}>
                      {s}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <div className="mb-1 flex items-center justify-between text-xs font-bold text-[#414754]">
                  <span>PROXIMITY RADIUS</span>
                  <span className="text-[#005AB3] tabular-nums">Up to {maxDistanceKm} km</span>
                </div>
                <input
                  type="range"
                  min={5}
                  max={50}
                  step={5}
                  value={maxDistanceKm}
                  onChange={(e) => setMaxDistanceKm(Number(e.target.value))}
                  className="w-full accent-[#005AB3]"
                />
              </div>

              <div className="flex gap-3 pt-2">
                <button
                  type="button"
                  onClick={() => {
                    setEraOnly(false);
                    setMinRating(0);
                    setSelectedSkill('All Skills');
                    setMaxDistanceKm(50);
                  }}
                  className="flex-1 rounded-xl border border-[#C0C6D6] py-3 text-xs font-bold text-[#414754]"
                >
                  Reset
                </button>
                <button
                  type="button"
                  onClick={() => setFilterModalOpen(false)}
                  className="flex-1 rounded-xl bg-[#005AB3] py-3 text-xs font-extrabold text-white"
                >
                  Apply Filters
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </AppShell>
  );
};
