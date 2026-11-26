import React, { useState } from 'react';
import {
  ArrowDownLeft,
  ArrowUpRight,
  CheckCircle2,
  Lock,
  QrCode,
  ReceiptText,
  X,
} from 'lucide-react';
import { AppShell } from '../components/Layout';
import { useApp } from '../context/AppContext';
import { MINIMUM_PAYMENT_UGX, MINIMUM_WITHDRAWAL_UGX } from '../data/seedData';
import { marzPayConfig } from '../services/supabaseClient';
import { formatUgx } from '../utils/format';

export const PaymentsPage: React.FC = () => {
  const {
    user,
    availableBalance,
    escrowLocked,
    totalSpent,
    transactions,
    depositEscrow,
    withdrawFunds,
    showToast,
  } = useApp();

  const isTech =
    user?.role === 'electrician' || user?.role === 'technician' || user?.role === 'engineer';

  // MarzPay MoMo modal
  const [momoOpen, setMomoOpen] = useState(false);
  const [isDepositMode, setIsDepositMode] = useState(!isTech);
  const [momoProvider, setMomoProvider] = useState<'mtn' | 'airtel'>('mtn');
  const [phone, setPhone] = useState('0772123456');
  const [amountInput, setAmountInput] = useState(isTech ? '100000' : '50000');
  const [processingStk, setProcessingStk] = useState(false);

  // URA EFRIS Calculator
  const [grossBoq, setGrossBoq] = useState('500000');
  const [isCommercialTax, setIsCommercialTax] = useState(true);
  const [efrisInvoiceNo, setEfrisInvoiceNo] = useState<string | null>(null);

  const grossNum = Math.max(0, Number(grossBoq) || 0);
  const vatAmount = isCommercialTax ? Math.round(grossNum * 0.18) : 0;
  const whtAmount = isCommercialTax ? Math.round(grossNum * 0.06) : 0;
  const commissionFee = Math.round(grossNum * 0.1);
  const netPayout = Math.max(0, grossNum - vatAmount - whtAmount - commissionFee);

  const openMomoModal = (deposit: boolean) => {
    setIsDepositMode(deposit);
    setAmountInput(deposit ? '50000' : '100000');
    setMomoOpen(true);
  };

  const handleMomoSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const amount = Number(amountInput) || 0;
    if (isDepositMode && amount < MINIMUM_PAYMENT_UGX) {
      showToast(`Minimum escrow deposit is ${formatUgx(MINIMUM_PAYMENT_UGX)}.`, 'error');
      return;
    }
    if (!isDepositMode && amount < MINIMUM_WITHDRAWAL_UGX) {
      showToast(`Minimum withdrawal is ${formatUgx(MINIMUM_WITHDRAWAL_UGX)}.`, 'error');
      return;
    }
    if (!isDepositMode && amount > availableBalance) {
      showToast('Insufficient available wallet balance for cashout.', 'error');
      return;
    }

    setMomoOpen(false);
    setProcessingStk(true);
    const providerLabel = momoProvider === 'mtn' ? 'MTN MoMo' : 'Airtel Money';

    setTimeout(() => {
      setProcessingStk(false);
      if (isDepositMode) {
        depositEscrow(amount, providerLabel, phone);
      } else {
        withdrawFunds(amount, providerLabel, phone);
      }
    }, 1600);
  };

  return (
    <AppShell title={isTech ? 'My Earnings Ledger' : 'Payments & Escrow Wallet'}>
      <div className="space-y-6">
        {processingStk && (
          <div className="flex items-center gap-3 rounded-2xl border border-[#FDC003] bg-[#FFF8E1] px-4 py-3 text-xs font-bold text-[#785900]">
            <div className="h-4 w-4 animate-spin rounded-full border-2 border-[#785900] border-t-transparent" />
            <span>Awaiting MarzPay Mobile Money PIN confirmation on +256 {phone}...</span>
          </div>
        )}

        {/* Dual Balance Card */}
        <section className="rounded-3xl bg-gradient-to-br from-[#005AB3] to-[#003D7A] p-6 text-white shadow-md">
          <div className="grid grid-cols-1 gap-6 sm:grid-cols-2">
            <div>
              <p className="text-[11px] font-bold uppercase tracking-wider text-white/75">
                AVAILABLE WALLET
              </p>
              <p className="mt-1 text-3xl font-extrabold tabular-nums">
                {formatUgx(availableBalance)}
              </p>
            </div>
            <div className="sm:text-right">
              <p className="text-[11px] font-bold uppercase tracking-wider text-[#FFDF9E]">
                SECURED IN ESCROW
              </p>
              <p className="mt-1 text-3xl font-extrabold text-[#FABD00] tabular-nums">
                {formatUgx(escrowLocked)}
              </p>
            </div>
          </div>

          <div className="my-5 h-px bg-white/20" />

          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="text-xs text-white/80 tabular-nums">
              <p>Total spent: {formatUgx(totalSpent)}</p>
              <p className="mt-0.5 text-white/65">
                {isTech
                  ? 'Commission deductions: 10% on escrow release'
                  : 'Escrow protected via MarzPay Uganda'}
              </p>
            </div>

            <div className="flex flex-wrap gap-2">
              <button
                type="button"
                onClick={() => openMomoModal(true)}
                className="rounded-xl bg-white px-4 py-2.5 text-xs font-extrabold text-[#005AB3] hover:bg-[#D6E3FF]"
              >
                Deposit Escrow Funds
              </button>
              <button
                type="button"
                onClick={() => openMomoModal(false)}
                className="rounded-xl bg-[#FDC003] px-4 py-2.5 text-xs font-extrabold text-[#261A00] hover:bg-[#FABD00]"
              >
                Withdraw Earnings
              </button>
            </div>
          </div>
        </section>

        {/* URA EFRIS Engine & Recent Transactions Split */}
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
          {/* URA EFRIS Integration Engine */}
          <section className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 lg:col-span-5">
            <div className="flex items-center gap-2">
              <ReceiptText className="h-5 w-5 text-[#005AB3]" />
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                URA EFRIS Integration Engine
              </h2>
            </div>
            <p className="mt-1 text-xs leading-relaxed text-[#414754]">
              Estimate net payouts after platform matching commission and generate URA EFRIS
              verification receipts for commercial BOQs.
            </p>

            <div className="mt-4 flex gap-2">
              <button
                type="button"
                onClick={() => {
                  setIsCommercialTax(true);
                  setEfrisInvoiceNo(null);
                }}
                className={`flex-1 rounded-xl py-2 text-xs font-bold ${
                  isCommercialTax
                    ? 'bg-[#005AB3] text-white'
                    : 'border border-[#C0C6D6] bg-white text-[#414754]'
                }`}
              >
                Commercial (18% VAT + 6% WHT)
              </button>
              <button
                type="button"
                onClick={() => {
                  setIsCommercialTax(false);
                  setEfrisInvoiceNo(null);
                }}
                className={`flex-1 rounded-xl py-2 text-xs font-bold ${
                  !isCommercialTax
                    ? 'bg-[#005AB3] text-white'
                    : 'border border-[#C0C6D6] bg-white text-[#414754]'
                }`}
              >
                Residential (0% Exempt)
              </button>
            </div>

            <div className="mt-4">
              <label className="mb-1.5 block text-xs font-bold text-[#1A1C1F]">
                Enter Gross Bill of Quantities (UGX)
              </label>
              <input
                type="number"
                value={grossBoq}
                onChange={(e) => {
                  setGrossBoq(e.target.value);
                  setEfrisInvoiceNo(null);
                }}
                className="w-full rounded-xl border border-[#C0C6D6] px-3.5 py-2.5 text-sm font-bold tabular-nums focus:border-[#005AB3] focus:outline-none"
              />
            </div>

            <div className="mt-4 space-y-2 text-xs tabular-nums">
              <div className="flex justify-between text-[#414754]">
                <span>{isCommercialTax ? '18% URA VAT Amount' : 'URA VAT (Exempt 0%)'}</span>
                <span>{isCommercialTax ? `- ${formatUgx(vatAmount)}` : formatUgx(0)}</span>
              </div>
              <div className="flex justify-between text-[#414754]">
                <span>{isCommercialTax ? '6% URA Withholding Tax (WHT)' : 'URA WHT (Exempt 0%)'}</span>
                <span>{isCommercialTax ? `- ${formatUgx(whtAmount)}` : formatUgx(0)}</span>
              </div>
              <div className="flex justify-between text-[#BA1A1A]">
                <span>10% Platform Commission Fee</span>
                <span>- {formatUgx(commissionFee)}</span>
              </div>
              <div className="flex justify-between border-t border-[#C0C6D6]/40 pt-2 text-sm font-extrabold text-[#005AB3]">
                <span>Estimated Net Technician Payout</span>
                <span>{formatUgx(netPayout)}</span>
              </div>
            </div>

            <button
              type="button"
              onClick={() =>
                setEfrisInvoiceNo(
                  `EFRIS-UG-${new Date().getFullYear()}-${Math.floor(100000 + Math.random() * 899999)}`,
                )
              }
              className="mt-5 flex w-full items-center justify-center gap-2 rounded-xl border border-[#005AB3] py-2.5 text-xs font-extrabold text-[#005AB3] hover:bg-[#D6E3FF]/40"
            >
              <ReceiptText className="h-4 w-4" />
              Generate URA EFRIS Receipt
            </button>

            {efrisInvoiceNo && (
              <div className="mt-4 rounded-2xl border border-[#00875A]/40 bg-[#E8F5E9]/40 p-4">
                <div className="flex items-center gap-2 text-xs font-extrabold text-[#1B5E20]">
                  <CheckCircle2 className="h-4 w-4" /> URA EFRIS Verified
                </div>
                <p className="mt-1.5 font-mono text-xs font-bold text-[#1A1C1F]">
                  Invoice No: {efrisInvoiceNo}
                </p>
                <p className="text-[11px] text-[#414754]">
                  Device: ESD Server-014A | E-Invoicing v2
                </p>
                <div className="mt-3 flex justify-center rounded-xl bg-white p-3">
                  <QrCode className="h-16 w-16 text-[#1A1C1F]" />
                </div>
              </div>
            )}
          </section>

          {/* Recent Transactions */}
          <section className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 lg:col-span-7">
            <h2 className="text-base font-extrabold text-[#1A1C1F]">Recent Transactions</h2>
            <div className="mt-4 space-y-3">
              {transactions.map((tx) => (
                <div
                  key={tx.id}
                  className="flex items-center justify-between gap-3 rounded-2xl border border-[#C0C6D6]/40 bg-[#F9F9FE] p-3.5"
                >
                  <div className="flex min-w-0 items-center gap-3">
                    <div
                      className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-full ${
                        tx.isCredit
                          ? 'bg-[#E8F5E9] text-[#00875A]'
                          : 'bg-[#D6E3FF] text-[#005AB3]'
                      }`}
                    >
                      {tx.isCredit ? (
                        <ArrowDownLeft className="h-5 w-5" />
                      ) : (
                        <ArrowUpRight className="h-5 w-5" />
                      )}
                    </div>
                    <div className="min-w-0">
                      <p className="truncate text-xs font-extrabold text-[#1A1C1F]">{tx.title}</p>
                      <p className="text-[11px] text-[#414754]">{tx.createdAt}</p>
                    </div>
                  </div>
                  <div className="shrink-0 text-right tabular-nums">
                    <p
                      className={`text-xs font-extrabold ${
                        tx.isCredit ? 'text-[#00875A]' : 'text-[#1A1C1F]'
                      }`}
                    >
                      {tx.isCredit ? '+' : '-'} {formatUgx(tx.amountUgx)}
                    </p>
                    <p className="text-[10px] font-bold uppercase text-[#414754]">{tx.status}</p>
                  </div>
                </div>
              ))}
            </div>
          </section>
        </div>
      </div>

      {/* MarzPay MoMo Modal */}
      {momoOpen && (
        <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/50 sm:items-center sm:p-4">
          <div className="w-full max-w-md rounded-t-3xl bg-white p-6 shadow-2xl sm:rounded-3xl">
            <div className="mb-4 flex items-center justify-between border-b border-[#C0C6D6]/40 pb-3">
              <h2 className="text-base font-extrabold text-[#1A1C1F]">
                {isDepositMode ? 'MarzPay Checkout' : 'MarzPay Payout'}
              </h2>
              <button
                type="button"
                onClick={() => setMomoOpen(false)}
                className="rounded-lg p-1 text-[#414754] hover:bg-[#F3F3F8]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="mb-4 flex items-start gap-2.5 rounded-xl border border-[#005AB3]/20 bg-[#D6E3FF]/35 p-3 text-xs text-[#00468D]">
              <Lock className="mt-0.5 h-4 w-4 shrink-0" />
              <span>
                {marzPayConfig.isConfigured
                  ? 'Live MarzPay hosted gateway configured.'
                  : 'Running interactive MTN MoMo / Airtel Money STK simulation (configure VITE_MARZPAY_MERCHANT_ID for live gateway).'}
              </span>
            </div>

            <form onSubmit={handleMomoSubmit} className="space-y-4">
              <div className="grid grid-cols-2 gap-3">
                <button
                  type="button"
                  onClick={() => {
                    setMomoProvider('mtn');
                    setPhone('0772123456');
                  }}
                  className={`rounded-2xl border-2 p-3 text-center ${
                    momoProvider === 'mtn'
                      ? 'border-[#FABD00] bg-[#FFFBE6]'
                      : 'border-[#C0C6D6]/60 bg-white'
                  }`}
                >
                  <div className="mx-auto mb-1.5 flex h-9 w-9 items-center justify-center rounded-full bg-[#FABD00] text-xs font-extrabold text-black">
                    MTN
                  </div>
                  <p className="text-xs font-extrabold">MTN MoMo</p>
                </button>

                <button
                  type="button"
                  onClick={() => {
                    setMomoProvider('airtel');
                    setPhone('0701123456');
                  }}
                  className={`rounded-2xl border-2 p-3 text-center ${
                    momoProvider === 'airtel'
                      ? 'border-[#D32F2F] bg-[#FFEBEE]'
                      : 'border-[#C0C6D6]/60 bg-white'
                  }`}
                >
                  <div className="mx-auto mb-1.5 flex h-9 w-9 items-center justify-center rounded-full bg-[#D32F2F] text-[10px] font-extrabold text-white">
                    Airtel
                  </div>
                  <p className="text-xs font-extrabold">Airtel Money</p>
                </button>
              </div>

              <div>
                <label className="mb-1 block text-xs font-bold text-[#414754]">
                  {momoProvider === 'mtn' ? 'MTN Phone Number' : 'Airtel Phone Number'}
                </label>
                <div className="flex items-center overflow-hidden rounded-xl border border-[#C0C6D6]">
                  <span className="bg-[#F3F3F8] px-3 py-2.5 text-xs font-bold text-[#414754]">
                    +256
                  </span>
                  <input
                    type="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    className="w-full px-3 py-2.5 text-sm font-semibold focus:outline-none"
                    required
                  />
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-bold text-[#414754]">Amount (UGX)</label>
                <input
                  type="number"
                  value={amountInput}
                  onChange={(e) => setAmountInput(e.target.value)}
                  className="w-full rounded-xl border border-[#C0C6D6] px-3.5 py-2.5 text-sm font-bold tabular-nums focus:border-[#005AB3] focus:outline-none"
                  required
                />
              </div>

              <button
                type="submit"
                className={`w-full rounded-xl py-3.5 text-xs font-extrabold uppercase ${
                  momoProvider === 'mtn'
                    ? 'bg-[#FABD00] text-black hover:bg-[#FDC003]'
                    : 'bg-[#D32F2F] text-white hover:bg-[#B71C1C]'
                }`}
              >
                {isDepositMode ? 'Initiate STK Push Deposit' : 'Initiate Cashout Payout'}
              </button>
            </form>
          </div>
        </div>
      )}
    </AppShell>
  );
};
