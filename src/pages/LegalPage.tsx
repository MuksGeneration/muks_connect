import React from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, FileText, ShieldCheck } from 'lucide-react';
import { LEGAL_EFFECTIVE_DATE, PRIVACY_POLICY_TEXT, TERMS_AND_CONDITIONS_TEXT } from '../data/legal';

export const LegalPage: React.FC<{ mode: 'terms' | 'privacy' }> = ({ mode }) => {
  const navigate = useNavigate();
  const isTerms = mode === 'terms';

  return (
    <div className="min-h-screen bg-[#F9F9FE] px-4 py-8">
      <div className="mx-auto max-w-3xl">
        <div className="mb-4 flex items-center justify-between">
          <button
            type="button"
            onClick={() => navigate(-1)}
            className="flex items-center gap-2 rounded-xl bg-white px-3.5 py-2 text-sm font-bold text-[#1A1C1F] shadow-xs hover:bg-[#F3F3F8]"
          >
            <ArrowLeft className="h-4 w-4" /> Back
          </button>
          <span className="text-xs font-semibold text-[#414754]">
            Effective: {LEGAL_EFFECTIVE_DATE}
          </span>
        </div>

        <div className="rounded-3xl border border-[#C0C6D6]/60 bg-white p-6 shadow-xs sm:p-8">
          <div className="mb-5 flex items-center gap-3 border-b border-[#C0C6D6]/40 pb-4">
            <div
              className={`flex h-11 w-11 items-center justify-center rounded-xl ${
                isTerms ? 'bg-[#D6E3FF] text-[#005AB3]' : 'bg-[#E8F5E9] text-[#00875A]'
              }`}
            >
              {isTerms ? <FileText className="h-6 w-6" /> : <ShieldCheck className="h-6 w-6" />}
            </div>
            <div>
              <h1 className="text-xl font-extrabold text-[#1A1C1F]">
                {isTerms ? 'Terms & Conditions' : 'Privacy Policy'}
              </h1>
              <p className="text-xs text-[#414754]">
                MUKS CONNECT • Republic of Uganda Electronic &amp; Data Protection Framework
              </p>
            </div>
          </div>

          <pre className="whitespace-pre-wrap font-sans text-sm leading-relaxed text-[#414754]">
            {isTerms ? TERMS_AND_CONDITIONS_TEXT : PRIVACY_POLICY_TEXT}
          </pre>
        </div>
      </div>
    </div>
  );
};
