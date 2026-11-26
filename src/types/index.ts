export type UserRole = 'customer' | 'electrician' | 'technician' | 'engineer' | 'admin';

export type VerificationStatus = 'not_started' | 'under_review' | 'approved' | 'rejected';

export interface UserProfile {
  uid: string;
  email: string;
  displayName: string;
  phoneNumber?: string;
  role: UserRole;
  avatarUrl?: string;
  location?: string;
  isVerified: boolean;
  verificationStatus: VerificationStatus;
  eraClass?: string;
  nin?: string;
}

export interface ElectricalProvider {
  id: string;
  name: string;
  specialty: 'Electrician' | 'Electrical Technician' | 'Electrical Engineer';
  eraClass: string;
  rating: number;
  reviewsCount: number;
  location: string;
  experience: string;
  jobsDone: string;
  biography: string;
  services: string[];
  avatarAsset: string;
  verified: boolean;
  distanceKm: number;
  phone: string;
  reviews: ProviderReview[];
}

export interface ProviderReview {
  id: string;
  author: string;
  rating: number;
  comment: string;
  date: string;
}

export type RequestStatus = 'Pending' | 'Accepted' | 'Completed' | 'Cancelled';
export type JobProgressStatus = 'pending' | 'accepted' | 'in_progress' | 'completed' | 'cancelled';

export interface ServiceRequest {
  id: string;
  serviceType: string;
  description: string;
  date: string;
  location: string;
  providerId: string;
  providerName: string;
  clientName: string;
  status: RequestStatus;
  jobStatus: JobProgressStatus;
  latitude?: number;
  longitude?: number;
  techLat?: number;
  techLng?: number;
  amountUgx: number;
  paymentStatus: 'unpaid' | 'escrow' | 'paid';
  payoutType: 'single' | 'milestones';
  milestoneSplit?: string;
  attachments: string[];
  reviewSubmitted?: boolean;
  ratingGiven?: number;
  reviewComment?: string;
  disputed?: boolean;
  disputeReason?: string;
  isEmergency?: boolean;
  hazardType?: string;
  jobCategory?: 'residential' | 'commercial_hv';
}

export interface TransactionEntry {
  id: string;
  title: string;
  type: 'payment_escrow' | 'payout_released' | 'commission' | 'withdrawal' | 'deposit';
  amountUgx: number;
  feeUgx: number;
  status: 'COMPLETED' | 'PENDING' | 'HELD';
  createdAt: string;
  isCredit: boolean;
}

export interface VerificationApplication {
  id: string;
  professionalId: string;
  fullName: string;
  email: string;
  category: string;
  eraClass: string;
  nin: string;
  permitFileName: string;
  idFileName: string;
  status: 'under_review' | 'approved' | 'rejected';
  submittedAt: string;
  reviewNotes?: string;
}

export interface DisputeCase {
  id: string;
  jobId: string;
  jobTitle: string;
  clientName: string;
  professionalName: string;
  amountUgx: number;
  reason: string;
  evidenceFiles: string[];
  status: 'open' | 'refunded' | 'released';
  resolutionNotes?: string;
  createdAt: string;
}

export interface SubcontractTask {
  id: string;
  title: string;
  location: string;
  amountUgx: number;
  assignee: string;
  status: 'Pending' | 'Active' | 'Completed';
  createdAt: string;
}

export interface ChatMessage {
  id: string;
  conversationId: string;
  senderName: string;
  text: string;
  imageUrl?: string;
  timestamp: string;
  isMe: boolean;
}

export interface Conversation {
  id: string;
  participantName: string;
  participantRole: string;
  avatarAsset: string;
  lastMessage: string;
  lastTimestamp: string;
  unreadCount: number;
}

export interface AppNotification {
  id: string;
  title: string;
  body: string;
  type: 'booking' | 'payment' | 'verification' | 'system';
  read: boolean;
  timestamp: string;
}

export interface ToastMessage {
  id: string;
  message: string;
  variant: 'info' | 'success' | 'error' | 'warning';
}
