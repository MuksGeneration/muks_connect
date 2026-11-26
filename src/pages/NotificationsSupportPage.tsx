import React, { useState } from 'react';
import { Bell, CheckCheck, HelpCircle, Mail, Phone, Send } from 'lucide-react';
import { AppShell } from '../components/Layout';
import { useApp } from '../context/AppContext';

export const NotificationsPage: React.FC = () => {
  const { notifications, markNotificationRead, markAllNotificationsRead } = useApp();

  return (
    <AppShell title="Notifications">
      <div className="mx-auto max-w-2xl space-y-4">
        <div className="flex items-center justify-between">
          <h1 className="text-lg font-extrabold text-[#1A1C1F]">Activity Alerts</h1>
          <button
            type="button"
            onClick={markAllNotificationsRead}
            className="inline-flex items-center gap-1.5 rounded-xl bg-white px-3 py-1.5 text-xs font-bold text-[#005AB3] shadow-2xs hover:bg-[#D6E3FF]/40"
          >
            <CheckCheck className="h-4 w-4" /> Mark All Read
          </button>
        </div>

        <div className="space-y-3">
          {notifications.map((n) => (
            <button
              key={n.id}
              type="button"
              onClick={() => markNotificationRead(n.id)}
              className={`flex w-full items-start gap-3.5 rounded-2xl border p-4 text-left transition-colors ${
                n.read
                  ? 'border-[#C0C6D6]/50 bg-white'
                  : 'border-[#005AB3]/40 bg-[#D6E3FF]/25'
              }`}
            >
              <div
                className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl ${
                  n.read ? 'bg-[#F3F3F8] text-[#414754]' : 'bg-[#005AB3] text-white'
                }`}
              >
                <Bell className="h-5 w-5" />
              </div>
              <div className="min-w-0 flex-1">
                <div className="flex items-center justify-between gap-2">
                  <p className="text-sm font-extrabold text-[#1A1C1F]">{n.title}</p>
                  <span className="shrink-0 text-[11px] text-[#727785]">{n.timestamp}</span>
                </div>
                <p className="mt-1 text-xs leading-relaxed text-[#414754]">{n.body}</p>
              </div>
            </button>
          ))}
        </div>
      </div>
    </AppShell>
  );
};

export const SupportPage: React.FC = () => {
  const { showToast } = useApp();
  const [subject, setSubject] = useState('Escrow & MarzPay Inquiry');
  const [message, setMessage] = useState('');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!message.trim()) return;
    showToast('Support ticket submitted! Kampala desk will respond shortly.', 'success');
    setMessage('');
  };

  return (
    <AppShell title="Help & Support">
      <div className="mx-auto max-w-3xl space-y-6">
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
            <Phone className="mb-2 h-5 w-5 text-[#005AB3]" />
            <h2 className="text-sm font-extrabold text-[#1A1C1F]">Uganda Dispatch Desk</h2>
            <p className="mt-1 text-xs font-semibold text-[#414754]">+256 746 716 477</p>
          </div>
          <div className="rounded-2xl border border-[#C0C6D6]/60 bg-white p-5">
            <Mail className="mb-2 h-5 w-5 text-[#00875A]" />
            <h2 className="text-sm font-extrabold text-[#1A1C1F]">Compliance &amp; Billing</h2>
            <p className="mt-1 text-xs font-semibold text-[#414754]">mukuladavid6@gmail.com</p>
          </div>
        </div>

        <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6">
          <div className="mb-4 flex items-center gap-2">
            <HelpCircle className="h-5 w-5 text-[#005AB3]" />
            <h2 className="text-base font-extrabold text-[#1A1C1F]">Frequently Asked Topics</h2>
          </div>
          <div className="space-y-3 text-xs leading-relaxed text-[#414754]">
            <p>
              <strong>How does MarzPay Escrow work?</strong> Client deposits are held safely until
              the electrical inspection or milestone stage is marked complete.
            </p>
            <p>
              <strong>ERA Verification Turnaround:</strong> Submitted NIRA NIN and ERA Class D/C/B/A/X
              permits are verified by the Operations Admin team within 24 hours.
            </p>
          </div>

          <form onSubmit={handleSubmit} className="mt-6 space-y-3 border-t border-[#C0C6D6]/40 pt-5">
            <h3 className="text-sm font-extrabold text-[#1A1C1F]">Contact Support</h3>
            <select
              value={subject}
              onChange={(e) => setSubject(e.target.value)}
              className="w-full rounded-xl border border-[#C0C6D6] bg-white px-3 py-2.5 text-sm font-medium"
            >
              <option>Escrow &amp; MarzPay Inquiry</option>
              <option>ERA Verification Assistance</option>
              <option>Dispute Escalation</option>
              <option>Technical Issue</option>
            </select>
            <textarea
              rows={3}
              value={message}
              onChange={(e) => setMessage(e.target.value)}
              placeholder="Describe how we can assist you..."
              className="w-full rounded-xl border border-[#C0C6D6] p-3 text-sm focus:border-[#005AB3] focus:outline-none"
              required
            />
            <button
              type="submit"
              className="inline-flex items-center gap-2 rounded-xl bg-[#005AB3] px-5 py-3 text-xs font-extrabold text-white hover:bg-[#00468D]"
            >
              <Send className="h-4 w-4" /> Send Message
            </button>
          </form>
        </div>
      </div>
    </AppShell>
  );
};
