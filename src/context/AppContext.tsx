import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import {
  AppNotification,
  ChatMessage,
  Conversation,
  DisputeCase,
  ElectricalProvider,
  JobProgressStatus,
  RequestStatus,
  ServiceRequest,
  SubcontractTask,
  ToastMessage,
  TransactionEntry,
  UserProfile,
  UserRole,
  VerificationApplication,
} from '../types';
import {
  INITIAL_CONVERSATIONS,
  INITIAL_DIRECTORY_USERS,
  INITIAL_DISPUTES,
  INITIAL_MESSAGES,
  INITIAL_NOTIFICATIONS,
  INITIAL_PROVIDERS,
  INITIAL_REQUESTS,
  INITIAL_SUBTASKS,
  INITIAL_TRANSACTIONS,
  INITIAL_VERIFICATIONS,
  PLATFORM_COMMISSION_RATE,
} from '../data/seedData';
import { isSupabaseConfigured, supabase } from '../services/supabaseClient';

interface PendingRegistration {
  name: string;
  email: string;
  phone: string;
  password: string;
}

interface StoredState {
  user: UserProfile | null;
  providers: ElectricalProvider[];
  requests: ServiceRequest[];
  availableBalance: number;
  escrowLocked: number;
  totalSpent: number;
  transactions: TransactionEntry[];
  verifications: VerificationApplication[];
  disputes: DisputeCase[];
  subtasks: SubcontractTask[];
  conversations: Conversation[];
  messages: ChatMessage[];
  notifications: AppNotification[];
  directoryUsers: UserProfile[];
  lowDataMode: boolean;
  techOnline: boolean;
}

const STORAGE_KEY = 'muks_connect_state_v1';

function loadInitialState(): StoredState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      return JSON.parse(raw) as StoredState;
    }
  } catch {
    // Fallback to clean seed state if storage is inaccessible or corrupt
  }

  return {
    user: null,
    providers: INITIAL_PROVIDERS,
    requests: INITIAL_REQUESTS,
    availableBalance: 450000,
    escrowLocked: 320000,
    totalSpent: 180000,
    transactions: INITIAL_TRANSACTIONS,
    verifications: INITIAL_VERIFICATIONS,
    disputes: INITIAL_DISPUTES,
    subtasks: INITIAL_SUBTASKS,
    conversations: INITIAL_CONVERSATIONS,
    messages: INITIAL_MESSAGES,
    notifications: INITIAL_NOTIFICATIONS,
    directoryUsers: INITIAL_DIRECTORY_USERS,
    lowDataMode: false,
    techOnline: false,
  };
}

interface AppContextValue extends StoredState {
  pendingRegistration: PendingRegistration | null;
  setPendingRegistration: (reg: PendingRegistration | null) => void;
  toasts: ToastMessage[];
  showToast: (message: string, variant?: ToastMessage['variant']) => void;
  dismissToast: (id: string) => void;
  loginWithEmail: (email: string, password: string) => Promise<boolean>;
  loginDemoRole: (role: UserRole) => void;
  loginWithGoogle: () => Promise<void>;
  registerAccount: (params: {
    name: string;
    email: string;
    phone: string;
    password: string;
    role: UserRole;
    eraClass?: string;
    nin?: string;
    permitFileName?: string;
    idFileName?: string;
  }) => Promise<UserProfile>;
  logout: () => Promise<void>;
  switchWorkspaceRole: (role: UserRole) => void;
  updateAvatar: (dataUrl: string) => void;
  setLowDataMode: (enabled: boolean) => void;
  setTechOnline: (online: boolean) => void;
  addServiceRequest: (req: Omit<ServiceRequest, 'id'>) => ServiceRequest;
  updateRequestStatus: (id: string, status: RequestStatus, jobStatus?: JobProgressStatus) => void;
  updateRequestLocation: (id: string, lat: number, lng: number) => void;
  updateTechLocation: (id: string, lat: number, lng: number) => void;
  payForJob: (id: string) => void;
  submitJobReview: (jobId: string, rating: number, comment: string) => void;
  raiseDispute: (jobId: string, reason: string, evidenceFiles: string[]) => void;
  depositEscrow: (amount: number, providerLabel: string, phone: string) => void;
  withdrawFunds: (amount: number, providerLabel: string, phone: string) => boolean;
  reviewVerification: (id: string, approved: boolean, notes: string) => void;
  arbitrateDispute: (disputeId: string, resolution: 'refunded' | 'released', notes: string) => void;
  addSubtask: (task: Omit<SubcontractTask, 'id' | 'createdAt' | 'status'>) => void;
  updateSubtaskStatus: (id: string, status: SubcontractTask['status']) => void;
  sendMessage: (conversationId: string, text: string, imageUrl?: string) => void;
  startConversationWithProvider: (provider: ElectricalProvider) => string;
  markConversationRead: (conversationId: string) => void;
  markNotificationRead: (id: string) => void;
  markAllNotificationsRead: () => void;
  updateDirectoryUserRole: (uid: string, role: UserRole) => void;
  refreshVerificationStatus: () => void;
}

const AppContext = createContext<AppContextValue | undefined>(undefined);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [state, setState] = useState<StoredState>(loadInitialState);
  const [pendingRegistration, setPendingRegistration] = useState<PendingRegistration | null>(null);
  const [toasts, setToasts] = useState<ToastMessage[]>([]);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // Ignore quota errors in restricted iframe environments
    }
  }, [state]);

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const showToast = useCallback(
    (message: string, variant: ToastMessage['variant'] = 'info') => {
      const id = `toast-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
      setToasts((prev) => [...prev, { id, message, variant }]);
      setTimeout(() => {
        setToasts((prev) => prev.filter((t) => t.id !== id));
      }, 4000);
    },
    [],
  );

  const loginWithEmail = useCallback(
    async (email: string, password: string): Promise<boolean> => {
      if (!email.trim() || !password) return false;

      if (isSupabaseConfigured && supabase) {
        try {
          const { data, error } = await supabase.auth.signInWithPassword({ email, password });
          if (!error && data.user) {
            const meta = data.user.user_metadata || {};
            const role = (meta.role as UserRole) || 'customer';
            const profile: UserProfile = {
              uid: data.user.id,
              email: data.user.email || email,
              displayName: (meta.full_name as string) || email.split('@')[0],
              phoneNumber: meta.phone_number as string | undefined,
              role,
              avatarUrl: meta.avatar_url as string | undefined,
              isVerified: role === 'customer' || role === 'admin' || Boolean(meta.is_verified),
              verificationStatus: role === 'customer' || role === 'admin' ? 'approved' : 'under_review',
            };
            setState((prev) => ({ ...prev, user: profile }));
            showToast(`Welcome back, ${profile.displayName}!`, 'success');
            return true;
          }
        } catch {
          // Fall through to local directory lookup
        }
      }

      const lower = email.trim().toLowerCase();
      const matched = state.directoryUsers.find((u) => u.email.toLowerCase() === lower);
      if (matched) {
        setState((prev) => ({ ...prev, user: matched }));
        showToast(`Signed in as ${matched.displayName}`, 'success');
        return true;
      }

      const inferredRole: UserRole = lower.includes('admin')
        ? 'admin'
        : lower.includes('tech') || lower.includes('elec')
          ? 'electrician'
          : lower.includes('eng')
            ? 'engineer'
            : 'customer';

      const newUser: UserProfile = {
        uid: `user-${Date.now()}`,
        email: email.trim(),
        displayName: email.split('@')[0].replace(/[._]/g, ' '),
        phoneNumber: '+256 772 123 456',
        role: inferredRole,
        location: 'Kampala, Uganda',
        isVerified: true,
        verificationStatus: 'approved',
        eraClass: inferredRole === 'engineer' ? 'Class A' : inferredRole === 'electrician' ? 'Class D' : undefined,
      };
      setState((prev) => ({
        ...prev,
        user: newUser,
        directoryUsers: [newUser, ...prev.directoryUsers],
      }));
      showToast(`Signed in as ${newUser.displayName}`, 'success');
      return true;
    },
    [state.directoryUsers, showToast],
  );

  const loginDemoRole = useCallback(
    (role: UserRole) => {
      const existing = state.directoryUsers.find((u) => u.role === role);
      const demoUser: UserProfile =
        existing ||
        ({
          uid: `demo-${role}`,
          email: `${role}@muks.ug`,
          displayName:
            role === 'admin'
              ? 'Muks Operations Admin'
              : role === 'customer'
                ? 'John Client'
                : role === 'engineer'
                  ? 'Zart Electrical'
                  : 'Joseph Kato',
          phoneNumber: '+256 772 812 094',
          role,
          avatarUrl: role === 'customer' ? undefined : '/assets/images/avatar_john.png',
          location: 'Kampala, Uganda',
          isVerified: true,
          verificationStatus: 'approved',
          eraClass: role === 'engineer' ? 'Class A' : role !== 'customer' && role !== 'admin' ? 'Class D' : undefined,
        } satisfies UserProfile);

      setState((prev) => ({ ...prev, user: demoUser }));
      showToast(`Entered ${demoUser.displayName} (${role.toUpperCase()}) workspace`, 'success');
    },
    [state.directoryUsers, showToast],
  );

  const loginWithGoogle = useCallback(async () => {
    if (isSupabaseConfigured && supabase) {
      await supabase.auth.signInWithOAuth({ provider: 'google' });
      return;
    }
    const clientUser = state.directoryUsers[0];
    setState((prev) => ({ ...prev, user: clientUser }));
    showToast(`Signed in with Google as ${clientUser.displayName}`, 'success');
  }, [state.directoryUsers, showToast]);

  const registerAccount = useCallback(
    async (params: {
      name: string;
      email: string;
      phone: string;
      password: string;
      role: UserRole;
      eraClass?: string;
      nin?: string;
      permitFileName?: string;
      idFileName?: string;
    }): Promise<UserProfile> => {
      const isPro = params.role === 'electrician' || params.role === 'technician' || params.role === 'engineer';
      const newUid = `user-${Date.now()}`;

      if (isSupabaseConfigured && supabase) {
        try {
          await supabase.auth.signUp({
            email: params.email,
            password: params.password,
            options: {
              data: {
                full_name: params.name,
                phone_number: params.phone,
                role: params.role,
              },
            },
          });
        } catch {
          // Continue with local store fallback if Supabase isn't reachable
        }
      }

      const profile: UserProfile = {
        uid: newUid,
        email: params.email,
        displayName: params.name,
        phoneNumber: params.phone,
        role: params.role,
        location: 'Kampala, Uganda',
        isVerified: !isPro,
        verificationStatus: isPro ? 'under_review' : 'approved',
        eraClass: params.eraClass,
        nin: params.nin,
      };

      setState((prev) => {
        const nextVerifications = isPro
          ? [
              {
                id: `ver-${Date.now()}`,
                professionalId: newUid,
                fullName: params.name,
                email: params.email,
                category: params.role,
                eraClass: params.eraClass || 'Class D',
                nin: params.nin || 'CM9001234567UG',
                permitFileName: params.permitFileName || 'ERA_Certificate.pdf',
                idFileName: params.idFileName || 'National_ID_Scan.jpg',
                status: 'under_review' as const,
                submittedAt: 'Just now',
              },
              ...prev.verifications,
            ]
          : prev.verifications;

        const nextNotifications: AppNotification[] = isPro
          ? [
              {
                id: `notif-${Date.now()}`,
                title: 'ERA Verification Submitted',
                body: `Your ${params.eraClass || 'Class D'} credentials are under Admin review.`,
                type: 'verification',
                read: false,
                timestamp: 'Just now',
              },
              ...prev.notifications,
            ]
          : prev.notifications;

        return {
          ...prev,
          user: profile,
          techOnline: false,
          directoryUsers: [profile, ...prev.directoryUsers],
          verifications: nextVerifications,
          notifications: nextNotifications,
        };
      });

      setPendingRegistration(null);
      return profile;
    },
    [],
  );

  const logout = useCallback(async () => {
    if (isSupabaseConfigured && supabase) {
      try {
        await supabase.auth.signOut();
      } catch {
        // Ignore signOut errors in fallback mode
      }
    }
    setState((prev) => ({ ...prev, user: null }));
    showToast('Signed out cleanly.', 'info');
  }, [showToast]);

  const switchWorkspaceRole = useCallback(
    (role: UserRole) => {
      setState((prev) => {
        if (!prev.user) {
          const existing = prev.directoryUsers.find((u) => u.role === role);
          const fallbackUser: UserProfile = existing || {
            uid: `demo-${role}`,
            email: `${role}@muks.ug`,
            displayName:
              role === 'admin'
                ? 'Muks Operations Admin'
                : role === 'customer'
                  ? 'John Client'
                  : role === 'engineer'
                    ? 'Zart Electrical'
                    : 'Joseph Kato',
            phoneNumber: '+256 772 812 094',
            role,
            avatarUrl: role === 'customer' ? undefined : '/assets/images/avatar_john.png',
            location: 'Kampala, Uganda',
            isVerified: true,
            verificationStatus: 'approved',
            eraClass: role === 'engineer' ? 'Class A' : role !== 'customer' && role !== 'admin' ? 'Class D' : undefined,
          };
          return { ...prev, user: fallbackUser };
        }
        return {
          ...prev,
          user: {
            ...prev.user,
            role,
            isVerified: true,
            verificationStatus: 'approved',
          },
        };
      });
      showToast(`Switched workspace to ${role.toUpperCase()}`, 'info');
    },
    [showToast],
  );

  const updateAvatar = useCallback(
    (dataUrl: string) => {
      setState((prev) => {
        if (!prev.user) return prev;
        return {
          ...prev,
          user: { ...prev.user, avatarUrl: dataUrl },
        };
      });
      showToast('Profile photo updated!', 'success');
    },
    [showToast],
  );

  const setLowDataMode = useCallback(
    (enabled: boolean) => {
      setState((prev) => ({ ...prev, lowDataMode: enabled }));
      showToast(
        enabled
          ? 'Low-Data Bundle Saver enabled: Images compressed & background polling reduced.'
          : 'Standard high-resolution mode restored.',
        'info',
      );
    },
    [showToast],
  );

  const setTechOnline = useCallback(
    (online: boolean) => {
      setState((prev) => ({ ...prev, techOnline: online }));
      showToast(online ? 'You are now ONLINE and visible for jobs.' : 'You are now OFFLINE.', online ? 'success' : 'info');
    },
    [showToast],
  );

  const addServiceRequest = useCallback(
    (req: Omit<ServiceRequest, 'id'>): ServiceRequest => {
      const created: ServiceRequest = {
        ...req,
        id: `req-${Date.now()}`,
      };
      setState((prev) => ({
        ...prev,
        requests: [created, ...prev.requests],
        escrowLocked: req.paymentStatus === 'escrow' ? prev.escrowLocked + req.amountUgx : prev.escrowLocked,
        transactions:
          req.paymentStatus === 'escrow'
            ? [
                {
                  id: `tx-${Date.now()}`,
                  title: `${req.serviceType} — ${req.providerName} (Escrow Lock)`,
                  type: 'payment_escrow',
                  amountUgx: req.amountUgx,
                  feeUgx: 0,
                  status: 'HELD',
                  createdAt: 'Just now',
                  isCredit: true,
                },
                ...prev.transactions,
              ]
            : prev.transactions,
        notifications: [
          {
            id: `notif-${Date.now()}`,
            title: req.isEmergency ? 'Emergency Dispatch Activated' : 'Service Request Submitted',
            body: `${req.serviceType} assigned to ${req.providerName} (${req.location}).`,
            type: 'booking',
            read: false,
            timestamp: 'Just now',
          },
          ...prev.notifications,
        ],
      }));
      return created;
    },
    [],
  );

  const updateRequestStatus = useCallback(
    (id: string, status: RequestStatus, jobStatus?: JobProgressStatus) => {
      setState((prev) => ({
        ...prev,
        requests: prev.requests.map((r) =>
          r.id === id
            ? {
                ...r,
                status,
                jobStatus:
                  jobStatus ||
                  (status === 'Accepted'
                    ? 'accepted'
                    : status === 'Completed'
                      ? 'completed'
                      : status === 'Cancelled'
                        ? 'cancelled'
                        : 'pending'),
              }
            : r,
        ),
      }));
    },
    [],
  );

  const updateRequestLocation = useCallback(
    (id: string, lat: number, lng: number) => {
      setState((prev) => ({
        ...prev,
        requests: prev.requests.map((r) => (r.id === id ? { ...r, latitude: lat, longitude: lng } : r)),
      }));
      showToast(`Site GPS pinned (${lat.toFixed(4)}, ${lng.toFixed(4)})`, 'success');
    },
    [showToast],
  );

  const updateTechLocation = useCallback(
    (id: string, lat: number, lng: number) => {
      setState((prev) => ({
        ...prev,
        requests: prev.requests.map((r) => (r.id === id ? { ...r, techLat: lat, techLng: lng } : r)),
      }));
      showToast(`Live GPS updated (${lat.toFixed(4)}, ${lng.toFixed(4)})`, 'success');
    },
    [showToast],
  );

  const payForJob = useCallback(
    (id: string) => {
      setState((prev) => {
        const target = prev.requests.find((r) => r.id === id);
        if (!target || target.paymentStatus === 'paid') return prev;
        const commission = Math.round(target.amountUgx * PLATFORM_COMMISSION_RATE);
        const net = target.amountUgx - commission;
        return {
          ...prev,
          requests: prev.requests.map((r) => (r.id === id ? { ...r, paymentStatus: 'paid' } : r)),
          escrowLocked: Math.max(0, prev.escrowLocked - target.amountUgx),
          availableBalance: prev.availableBalance + net,
          totalSpent: prev.totalSpent + target.amountUgx,
          transactions: [
            {
              id: `tx-${Date.now()}`,
              title: `${target.serviceType} — ${target.providerName} (Released)`,
              type: 'payout_released',
              amountUgx: target.amountUgx,
              feeUgx: commission,
              status: 'COMPLETED',
              createdAt: 'Just now',
              isCredit: true,
            },
            ...prev.transactions,
          ],
          notifications: [
            {
              id: `notif-${Date.now()}`,
              title: 'MarzPay Escrow Released',
              body: `UGX ${target.amountUgx.toLocaleString()} released for ${target.serviceType}.`,
              type: 'payment',
              read: false,
              timestamp: 'Just now',
            },
            ...prev.notifications,
          ],
        };
      });
      showToast('Escrow payout released via MarzPay!', 'success');
    },
    [showToast],
  );

  const submitJobReview = useCallback(
    (jobId: string, rating: number, comment: string) => {
      setState((prev) => {
        const req = prev.requests.find((r) => r.id === jobId);
        const updatedRequests = prev.requests.map((r) =>
          r.id === jobId ? { ...r, reviewSubmitted: true, ratingGiven: rating, reviewComment: comment } : r,
        );
        const updatedProviders = req
          ? prev.providers.map((p) =>
              p.id === req.providerId || p.name === req.providerName
                ? {
                    ...p,
                    reviewsCount: p.reviewsCount + 1,
                    rating: Number(((p.rating * p.reviewsCount + rating) / (p.reviewsCount + 1)).toFixed(1)),
                    reviews: [
                      {
                        id: `rev-${Date.now()}`,
                        author: prev.user?.displayName || 'Client',
                        rating,
                        comment: comment || 'Verified job completion.',
                        date: 'Today',
                      },
                      ...p.reviews,
                    ],
                  }
                : p,
            )
          : prev.providers;
        return {
          ...prev,
          requests: updatedRequests,
          providers: updatedProviders,
        };
      });
      showToast('Thank you! Your rating has been recorded.', 'success');
    },
    [showToast],
  );

  const raiseDispute = useCallback(
    (jobId: string, reason: string, evidenceFiles: string[]) => {
      setState((prev) => {
        const req = prev.requests.find((r) => r.id === jobId);
        const newDispute: DisputeCase = {
          id: `disp-${Date.now()}`,
          jobId,
          jobTitle: req?.serviceType || 'Electrical Service Job',
          clientName: prev.user?.email || 'client@muks.ug',
          professionalName: req?.providerName || 'Assigned Professional',
          amountUgx: req?.amountUgx || 150000,
          reason,
          evidenceFiles,
          status: 'open',
          createdAt: 'Just now',
        };
        return {
          ...prev,
          requests: prev.requests.map((r) => (r.id === jobId ? { ...r, disputed: true, disputeReason: reason } : r)),
          disputes: [newDispute, ...prev.disputes],
          notifications: [
            {
              id: `notif-${Date.now()}`,
              title: 'Escrow Dispute Opened',
              body: `Funds frozen for ${newDispute.jobTitle} pending Admin arbitration.`,
              type: 'system',
              read: false,
              timestamp: 'Just now',
            },
            ...prev.notifications,
          ],
        };
      });
      showToast('Dispute filed. Escrow funds are frozen pending admin review.', 'warning');
    },
    [showToast],
  );

  const depositEscrow = useCallback(
    (amount: number, providerLabel: string, phone: string) => {
      setState((prev) => ({
        ...prev,
        escrowLocked: prev.escrowLocked + amount,
        transactions: [
          {
            id: `tx-${Date.now()}`,
            title: `MarzPay ${providerLabel} Escrow Deposit (+256 ${phone})`,
            type: 'payment_escrow',
            amountUgx: amount,
            feeUgx: 0,
            status: 'HELD',
            createdAt: 'Just now',
            isCredit: true,
          },
          ...prev.transactions,
        ],
      }));
      showToast(`UGX ${amount.toLocaleString()} locked in Escrow via ${providerLabel}.`, 'success');
    },
    [showToast],
  );

  const withdrawFunds = useCallback(
    (amount: number, providerLabel: string, phone: string): boolean => {
      if (amount > state.availableBalance) {
        showToast('Insufficient available wallet balance for cashout.', 'error');
        return false;
      }
      setState((prev) => ({
        ...prev,
        availableBalance: prev.availableBalance - amount,
        transactions: [
          {
            id: `tx-${Date.now()}`,
            title: `MarzPay Payout to ${providerLabel} (+256 ${phone})`,
            type: 'withdrawal',
            amountUgx: amount,
            feeUgx: Math.round(amount * 0.015),
            status: 'COMPLETED',
            createdAt: 'Just now',
            isCredit: false,
          },
          ...prev.transactions,
        ],
      }));
      showToast(`UGX ${amount.toLocaleString()} dispatched to ${providerLabel} (+256 ${phone}).`, 'success');
      return true;
    },
    [state.availableBalance, showToast],
  );

  const reviewVerification = useCallback(
    (id: string, approved: boolean, notes: string) => {
      setState((prev) => {
        const target = prev.verifications.find((v) => v.id === id);
        const nextStatus = approved ? 'approved' : 'rejected';
        const updatedUser =
          prev.user && target && prev.user.uid === target.professionalId
            ? {
                ...prev.user,
                isVerified: approved,
                verificationStatus: nextStatus as 'approved' | 'rejected',
              }
            : prev.user;

        return {
          ...prev,
          user: updatedUser,
          verifications: prev.verifications.map((v) =>
            v.id === id ? { ...v, status: nextStatus, reviewNotes: notes } : v,
          ),
          notifications: [
            {
              id: `notif-${Date.now()}`,
              title: approved ? 'ERA Application Approved' : 'ERA Application Rejected',
              body: `${target?.fullName || 'Professional'} verification ${approved ? 'approved' : 'rejected'}.`,
              type: 'verification',
              read: false,
              timestamp: 'Just now',
            },
            ...prev.notifications,
          ],
        };
      });
      showToast(approved ? 'Professional verified & unlocked!' : 'Application marked as rejected.', approved ? 'success' : 'warning');
    },
    [showToast],
  );

  const arbitrateDispute = useCallback(
    (disputeId: string, resolution: 'refunded' | 'released', notes: string) => {
      setState((prev) => {
        const dispute = prev.disputes.find((d) => d.id === disputeId);
        return {
          ...prev,
          disputes: prev.disputes.map((d) =>
            d.id === disputeId ? { ...d, status: resolution, resolutionNotes: notes } : d,
          ),
          escrowLocked: dispute ? Math.max(0, prev.escrowLocked - dispute.amountUgx) : prev.escrowLocked,
          transactions: dispute
            ? [
                {
                  id: `tx-${Date.now()}`,
                  title: `Dispute Arbitration (${resolution === 'refunded' ? 'Client Refund' : 'Tech Release'}) — ${dispute.jobTitle}`,
                  type: resolution === 'refunded' ? 'withdrawal' : 'payout_released',
                  amountUgx: dispute.amountUgx,
                  feeUgx: 0,
                  status: 'COMPLETED',
                  createdAt: 'Just now',
                  isCredit: resolution === 'released',
                },
                ...prev.transactions,
              ]
            : prev.transactions,
        };
      });
      showToast(
        resolution === 'refunded' ? 'Escrow refunded to client.' : 'Escrow payout released to technician.',
        'success',
      );
    },
    [showToast],
  );

  const addSubtask = useCallback(
    (task: Omit<SubcontractTask, 'id' | 'createdAt' | 'status'>) => {
      setState((prev) => ({
        ...prev,
        subtasks: [
          {
            ...task,
            id: `sub-${Date.now()}`,
            status: 'Pending',
            createdAt: 'Just now',
          },
          ...prev.subtasks,
        ],
      }));
      showToast(`Sub-contract task assigned to ${task.assignee}.`, 'success');
    },
    [showToast],
  );

  const updateSubtaskStatus = useCallback((id: string, status: SubcontractTask['status']) => {
    setState((prev) => ({
      ...prev,
      subtasks: prev.subtasks.map((s) => (s.id === id ? { ...s, status } : s)),
    }));
  }, []);

  const sendMessage = useCallback((conversationId: string, text: string, imageUrl?: string) => {
    const msg: ChatMessage = {
      id: `msg-${Date.now()}`,
      conversationId,
      senderName: 'You',
      text,
      imageUrl,
      timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
      isMe: true,
    };
    setState((prev) => ({
      ...prev,
      messages: [...prev.messages, msg],
      conversations: prev.conversations.map((c) =>
        c.id === conversationId
          ? {
              ...c,
              lastMessage: imageUrl ? 'Sent an image attachment' : text,
              lastTimestamp: msg.timestamp,
              unreadCount: 0,
            }
          : c,
      ),
    }));
  }, []);

  const startConversationWithProvider = useCallback(
    (provider: ElectricalProvider): string => {
      const existing = state.conversations.find(
        (c) => c.participantName.toLowerCase() === provider.name.toLowerCase(),
      );
      if (existing) {
        return existing.id;
      }
      const targetId = `conv-${provider.id}-${Date.now()}`;
      const newConv: Conversation = {
        id: targetId,
        participantName: provider.name,
        participantRole: `${provider.eraClass} ${provider.specialty} • ${provider.location}`,
        avatarAsset: provider.avatarAsset,
        lastMessage: 'Start a conversation',
        lastTimestamp: 'Now',
        unreadCount: 0,
      };
      setState((prev) => {
        if (prev.conversations.some((c) => c.id === targetId)) return prev;
        return {
          ...prev,
          conversations: [newConv, ...prev.conversations],
        };
      });
      return targetId;
    },
    [state.conversations],
  );

  const markConversationRead = useCallback((conversationId: string) => {
    setState((prev) => ({
      ...prev,
      conversations: prev.conversations.map((c) => (c.id === conversationId ? { ...c, unreadCount: 0 } : c)),
    }));
  }, []);

  const markNotificationRead = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => (n.id === id ? { ...n, read: true } : n)),
    }));
  }, []);

  const markAllNotificationsRead = useCallback(() => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => ({ ...n, read: true })),
    }));
  }, []);

  const updateDirectoryUserRole = useCallback(
    (uid: string, role: UserRole) => {
      setState((prev) => ({
        ...prev,
        directoryUsers: prev.directoryUsers.map((u) => (u.uid === uid ? { ...u, role } : u)),
      }));
      showToast(`User role updated to ${role.toUpperCase()}`, 'success');
    },
    [showToast],
  );

  const refreshVerificationStatus = useCallback(() => {
    setState((prev) => {
      if (!prev.user) return prev;
      const app = prev.verifications.find((v) => v.professionalId === prev.user!.uid);
      if (!app) return prev;
      const isApproved = app.status === 'approved';
      return {
        ...prev,
        user: {
          ...prev.user,
          isVerified: isApproved,
          verificationStatus: app.status,
        },
      };
    });
    showToast('Verification status synced.', 'info');
  }, [showToast]);

  return (
    <AppContext.Provider
      value={{
        ...state,
        pendingRegistration,
        setPendingRegistration,
        toasts,
        showToast,
        dismissToast,
        loginWithEmail,
        loginDemoRole,
        loginWithGoogle,
        registerAccount,
        logout,
        switchWorkspaceRole,
        updateAvatar,
        setLowDataMode,
        setTechOnline,
        addServiceRequest,
        updateRequestStatus,
        updateRequestLocation,
        updateTechLocation,
        payForJob,
        submitJobReview,
        raiseDispute,
        depositEscrow,
        withdrawFunds,
        reviewVerification,
        arbitrateDispute,
        addSubtask,
        updateSubtaskStatus,
        sendMessage,
        startConversationWithProvider,
        markConversationRead,
        markNotificationRead,
        markAllNotificationsRead,
        updateDirectoryUserRole,
        refreshVerificationStatus,
      }}
    >
      {children}
    </AppContext.Provider>
  );
};

export function useApp(): AppContextValue {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
