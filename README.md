# MUKS CONNECT

**Connecting Uganda's Verified Electrical Professionals**

MUKS CONNECT is a React + TypeScript + Vite web application connecting clients across Uganda with ERA-verified electricians, electrical technicians, and electrical engineers.

## Features

- **Onboarding, Auth & Legal Compliance**: Ugandan phone validation, Role Selection (`Client`, `Electrician`, `Technician`, `Engineer`, `Admin`), NIRA NIN & ERA Class D–X Permit verification portal, and full Ugandan Terms & Conditions and Privacy Policy (Data Protection and Privacy Act, 2019).
- **Client Marketplace & Emergency SOS**: Search and filter verified professionals by category, rating, skill, and proximity; 3-step 24/7 Emergency Dispatch with Kampala route map preview, masked call relay, and offline SMS notice.
- **Service Requests & Live GPS Tracking**: Uganda village-level location inputs (District, Division, Zone, Landmark), browser geolocation pinning, milestone escrow splits, 4-step job progress timeline, Google Maps directions, ratings/reviews, and Dispute Arbitration.
- **Payments, Escrow & URA EFRIS**: Dual Available/Escrow wallet, MarzPay MTN MoMo & Airtel Money checkout/payout flow, URA EFRIS tax & QR invoice receipt generator, and transaction ledger.
- **Technician Workspace**: Verification approval gate, online availability toggle, Low-Data Bundle Saver mode, 5-point High-Voltage PPE checklist for commercial HV jobs, and B2B sub-contracting task board.
- **Admin Operations Hub & Communications**: 5-tab operations center (Overview, Verifications approval/rejection, Dispute arbitration, Financial Ledger, Users directory), 1:1 messaging with photo attachments, notifications, and support desk.

## Development

```bash
npm install
npm run dev
```

## Environment Variables

Copy `.env.example` to `.env` to configure optional live Supabase and MarzPay credentials:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`
- `VITE_MARZPAY_CHECKOUT_URL`
- `VITE_MARZPAY_MERCHANT_ID`

## Build & Lint

```bash
npm run build
npm run lint
```
