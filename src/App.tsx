import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AppProvider } from './context/AppContext';
import { ToastContainer } from './components/Layout';
import { OnboardingPage } from './pages/OnboardingPage';
import { LoginPage } from './pages/LoginPage';
import { RegisterPage } from './pages/RegisterPage';
import { RoleSelectionPage } from './pages/RoleSelectionPage';
import { EraVerificationPage } from './pages/EraVerificationPage';
import { LegalPage } from './pages/LegalPage';
import { HomeDashboardPage } from './pages/HomeDashboardPage';
import { ProviderListPage } from './pages/ProviderListPage';
import { TechnicianProfilePage } from './pages/TechnicianProfilePage';
import { ServiceRequestPage } from './pages/ServiceRequestPage';
import { MyRequestsPage } from './pages/MyRequestsPage';
import { BookingTrackingPage } from './pages/BookingTrackingPage';
import { PaymentsPage } from './pages/PaymentsPage';
import { TechnicianDashboardPage } from './pages/TechnicianDashboardPage';
import { AdminDashboardPage } from './pages/AdminDashboardPage';
import { MessagesPage } from './pages/MessagesPage';
import { NotificationsPage, SupportPage } from './pages/NotificationsSupportPage';
import { UserProfilePage } from './pages/UserProfilePage';

export const App: React.FC = () => {
  return (
    <AppProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/" element={<Navigate to="/onboarding" replace />} />
          <Route path="/onboarding" element={<OnboardingPage />} />
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />
          <Route path="/role-selection" element={<RoleSelectionPage />} />
          <Route path="/era-verification" element={<EraVerificationPage />} />
          <Route path="/terms" element={<LegalPage mode="terms" />} />
          <Route path="/privacy" element={<LegalPage mode="privacy" />} />

          <Route path="/home" element={<HomeDashboardPage />} />
          <Route path="/provider-list" element={<ProviderListPage />} />
          <Route path="/technician-profile/:id" element={<TechnicianProfilePage />} />
          <Route path="/service-request" element={<ServiceRequestPage />} />
          <Route path="/service-request/:providerId" element={<ServiceRequestPage />} />
          <Route path="/bookings" element={<MyRequestsPage />} />
          <Route path="/bookings/:id" element={<BookingTrackingPage />} />
          <Route path="/payments" element={<PaymentsPage />} />
          <Route path="/earnings" element={<PaymentsPage />} />
          <Route path="/technician-dashboard" element={<TechnicianDashboardPage />} />
          <Route path="/admin" element={<AdminDashboardPage />} />
          <Route path="/messages" element={<MessagesPage />} />
          <Route path="/notifications" element={<NotificationsPage />} />
          <Route path="/support" element={<SupportPage />} />
          <Route path="/profile" element={<UserProfilePage />} />

          <Route path="*" element={<Navigate to="/onboarding" replace />} />
        </Routes>
        <ToastContainer />
      </BrowserRouter>
    </AppProvider>
  );
};

export default App;
