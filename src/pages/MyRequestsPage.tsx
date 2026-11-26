import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Calendar, MapPin, ShieldAlert, UserCheck } from 'lucide-react';
import { AppShell } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { RequestStatus } from '../types';
import { formatUgx } from '../utils/format';

const FILTERS: Array<'All' | RequestStatus> = ['All', 'Pending', 'Accepted', 'Completed', 'Cancelled'];

export const MyRequestsPage: React.FC = () => {
  const { requests, updateRequestStatus, showToast } = useApp();
  const [filter, setFilter] = useState<'All' | RequestStatus>('All');

  const filtered = useMemo(() => {
    if (filter === 'All') return requests;
    return requests.filter((r) => r.status === filter);
  }, [requests, filter]);

  return (
    <AppShell title="My Service Requests">
      <div className="space-y-5">
        {/* Filter Tabs */}
        <div className="flex flex-wrap gap-2">
          {FILTERS.map((tab) => {
            const active = filter === tab;
            return (
              <button
                key={tab}
                type="button"
                onClick={() => setFilter(tab)}
                className={`rounded-xl px-4 py-2 text-xs font-bold transition-colors ${
                  active
                    ? 'bg-[#005AB3] text-white'
                    : 'border border-[#C0C6D6]/60 bg-white text-[#414754] hover:bg-[#F3F3F8]'
                }`}
              >
                {tab}
              </button>
            );
          })}
        </div>

        {/* Requests List */}
        {filtered.length === 0 ? (
          <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-10 text-center">
            <p className="text-base font-extrabold text-[#1A1C1F]">No {filter} requests</p>
            <p className="mt-1 text-xs text-[#414754]">
              Browse verified professionals to submit a new electrical service request.
            </p>
            <Link
              to="/provider-list"
              className="mt-4 inline-block rounded-xl bg-[#005AB3] px-5 py-2.5 text-xs font-bold text-white"
            >
              Find a Professional
            </Link>
          </div>
        ) : (
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            {filtered.map((req) => {
              const badgeTone =
                req.status === 'Completed'
                  ? 'bg-[#E8F5E9] text-[#1B5E20]'
                  : req.status === 'Accepted'
                    ? 'bg-[#D6E3FF] text-[#00468D]'
                    : req.status === 'Cancelled'
                      ? 'bg-[#FFDAD6] text-[#93000A]'
                      : 'bg-[#FFDF9E] text-[#5B4300]';

              return (
                <div
                  key={req.id}
                  className="flex flex-col justify-between rounded-2xl border border-[#C0C6D6]/60 bg-white p-5 shadow-2xs"
                >
                  <div>
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <div className="flex flex-wrap items-center gap-2">
                          <span className={`rounded-md px-2.5 py-0.5 text-[10px] font-extrabold uppercase ${badgeTone}`}>
                            {req.status}
                          </span>
                          {req.isEmergency && (
                            <span className="inline-flex items-center gap-1 rounded-md bg-[#BA1A1A] px-2 py-0.5 text-[10px] font-bold text-white">
                              <ShieldAlert className="h-3 w-3" /> SOS
                            </span>
                          )}
                        </div>
                        <h3 className="mt-2 text-base font-extrabold text-[#1A1C1F]">
                          {req.serviceType}
                        </h3>
                      </div>
                      <span className="shrink-0 text-sm font-extrabold text-[#005AB3] tabular-nums">
                        {formatUgx(req.amountUgx)}
                      </span>
                    </div>

                    <p className="mt-1.5 text-xs leading-relaxed text-[#414754]">
                      {req.description}
                    </p>

                    <div className="mt-3 space-y-1 text-xs text-[#414754]">
                      <p className="flex items-center gap-1.5">
                        <UserCheck className="h-3.5 w-3.5 text-[#005AB3]" />
                        <strong>{req.providerName}</strong>
                      </p>
                      <p className="flex items-center gap-1.5">
                        <MapPin className="h-3.5 w-3.5 text-[#727785]" />
                        <span className="truncate">{req.location}</span>
                      </p>
                      <p className="flex items-center gap-1.5">
                        <Calendar className="h-3.5 w-3.5 text-[#727785]" />
                        <span>{req.date}</span>
                      </p>
                    </div>
                  </div>

                  <div className="mt-4 flex items-center gap-2 border-t border-[#C0C6D6]/40 pt-3">
                    <Link
                      to={`/bookings/${req.id}`}
                      className="flex-1 rounded-xl bg-[#005AB3] py-2.5 text-center text-xs font-extrabold text-white hover:bg-[#00468D]"
                    >
                      Open Live Tracking
                    </Link>
                    {req.status === 'Pending' && (
                      <button
                        type="button"
                        onClick={() => {
                          updateRequestStatus(req.id, 'Cancelled', 'cancelled');
                          showToast('Request cancelled.', 'info');
                        }}
                        className="rounded-xl border border-[#BA1A1A]/40 px-3.5 py-2.5 text-xs font-bold text-[#BA1A1A] hover:bg-[#FFDAD6]/40"
                      >
                        Cancel
                      </button>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </AppShell>
  );
};
