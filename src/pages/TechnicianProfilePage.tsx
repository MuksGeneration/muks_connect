import React from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import {
  ArrowLeft,
  Award,
  Briefcase,
  CheckCircle2,
  MapPin,
  MessageSquare,
  ShieldCheck,
  Star,
} from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';

export const TechnicianProfilePage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { providers, startConversationWithProvider } = useApp();

  const provider = providers.find((p) => p.id === id) || providers[0];

  const handleMessage = () => {
    const convId = startConversationWithProvider(provider);
    navigate(`/messages?conv=${convId}`);
  };

  return (
    <AppShell title="Professional Profile">
      <div className="space-y-6">
        <button
          type="button"
          onClick={() => navigate(-1)}
          className="inline-flex items-center gap-2 rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#1A1C1F] shadow-2xs hover:bg-[#F3F3F8]"
        >
          <ArrowLeft className="h-4 w-4" /> Back to Directory
        </button>

        {/* Hero Profile Card */}
        <div className="overflow-hidden rounded-3xl border border-[#C0C6D6]/60 bg-white shadow-xs">
          <div className="h-28 bg-gradient-to-r from-[#005AB3] to-[#003D7A]" />
          <div className="px-6 pb-6">
            <div className="-mt-12 flex flex-col justify-between gap-4 sm:flex-row sm:items-end">
              <div className="flex items-end gap-4">
                <SafeAvatar
                  src={provider.avatarAsset}
                  name={provider.name}
                  className="h-24 w-24 border-4 border-white shadow-md"
                />
                <div className="pb-1">
                  <div className="flex items-center gap-2">
                    <h1 className="text-xl font-extrabold text-[#1A1C1F] sm:text-2xl">
                      {provider.name}
                    </h1>
                    {provider.verified && (
                      <span className="inline-flex items-center gap-1 rounded-md bg-[#E8F5E9] px-2 py-0.5 text-[11px] font-bold text-[#1B5E20]">
                        <ShieldCheck className="h-3.5 w-3.5" /> ERA {provider.eraClass}
                      </span>
                    )}
                  </div>
                  <p className="text-sm font-semibold text-[#005AB3]">{provider.specialty}</p>
                  <div className="mt-1 flex items-center gap-2 text-xs text-[#414754] tabular-nums">
                    <span className="flex items-center gap-1 font-bold text-[#1A1C1F]">
                      <Star className="h-4 w-4 fill-[#FABD00] text-[#FABD00]" />
                      {provider.rating.toFixed(1)}
                    </span>
                    <span>• {provider.reviewsCount} verified reviews</span>
                  </div>
                </div>
              </div>

              <div className="flex gap-2.5">
                <button
                  type="button"
                  onClick={handleMessage}
                  className="flex items-center gap-2 rounded-xl border border-[#005AB3] px-4 py-2.5 text-xs font-extrabold text-[#005AB3] hover:bg-[#D6E3FF]/40"
                >
                  <MessageSquare className="h-4 w-4" />
                  Message
                </button>
                <Link
                  to={`/service-request/${provider.id}`}
                  className="rounded-xl bg-[#005AB3] px-5 py-2.5 text-xs font-extrabold text-white hover:bg-[#00468D]"
                >
                  Request Service
                </Link>
              </div>
            </div>

            {/* Stats Row */}
            <div className="mt-6 grid grid-cols-3 gap-3">
              <div className="rounded-2xl bg-[#F3F3F8] p-3.5 text-center">
                <MapPin className="mx-auto mb-1 h-5 w-5 text-[#005AB3]" />
                <p className="text-xs font-extrabold text-[#1A1C1F]">{provider.location}</p>
                <p className="text-[11px] text-[#414754]">Service District</p>
              </div>
              <div className="rounded-2xl bg-[#F3F3F8] p-3.5 text-center">
                <Award className="mx-auto mb-1 h-5 w-5 text-[#785900]" />
                <p className="text-xs font-extrabold text-[#1A1C1F]">{provider.experience}</p>
                <p className="text-[11px] text-[#414754]">Experience</p>
              </div>
              <div className="rounded-2xl bg-[#F3F3F8] p-3.5 text-center">
                <Briefcase className="mx-auto mb-1 h-5 w-5 text-[#00875A]" />
                <p className="text-xs font-extrabold text-[#1A1C1F] tabular-nums">
                  {provider.jobsDone}
                </p>
                <p className="text-[11px] text-[#414754]">Jobs Completed</p>
              </div>
            </div>
          </div>
        </div>

        {/* About & Services */}
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
          <div className="space-y-5 lg:col-span-7">
            <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">About Professional</h2>
              <p className="mt-2 text-sm leading-relaxed text-[#414754]">{provider.biography}</p>

              <h3 className="mt-6 text-sm font-extrabold text-[#1A1C1F]">Authorized Services</h3>
              <ul className="mt-3 grid grid-cols-1 gap-2 sm:grid-cols-2">
                {provider.services.map((service) => (
                  <li
                    key={service}
                    className="flex items-center gap-2 rounded-xl bg-[#F9F9FE] px-3 py-2 text-xs font-semibold text-[#1A1C1F]"
                  >
                    <CheckCircle2 className="h-4 w-4 shrink-0 text-[#00875A]" />
                    <span>{service}</span>
                  </li>
                ))}
              </ul>
            </div>
          </div>

          <div className="lg:col-span-5">
            <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                Client Reviews ({provider.reviews.length})
              </h2>
              <div className="mt-4 space-y-3">
                {provider.reviews.map((rev) => (
                  <div
                    key={rev.id}
                    className="rounded-2xl border border-[#C0C6D6]/40 bg-[#F9F9FE] p-3.5"
                  >
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-extrabold text-[#1A1C1F]">{rev.author}</span>
                      <span className="text-[11px] text-[#727785]">{rev.date}</span>
                    </div>
                    <div className="my-1 flex items-center gap-0.5">
                      {Array.from({ length: rev.rating }).map((_, idx) => (
                        <Star
                          key={idx}
                          className="h-3.5 w-3.5 fill-[#FABD00] text-[#FABD00]"
                        />
                      ))}
                    </div>
                    <p className="text-xs leading-relaxed text-[#414754]">{rev.comment}</p>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>
    </AppShell>
  );
};
