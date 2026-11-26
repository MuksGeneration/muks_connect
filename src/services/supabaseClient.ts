import { createClient, type SupabaseClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined;

export const isSupabaseConfigured = Boolean(
  supabaseUrl &&
    supabaseAnonKey &&
    !supabaseUrl.includes('your-project') &&
    !supabaseAnonKey.includes('replace-with'),
);

export const supabase: SupabaseClient | null = isSupabaseConfigured
  ? createClient(supabaseUrl!, supabaseAnonKey!)
  : null;

export const marzPayConfig = {
  checkoutUrl: (import.meta.env.VITE_MARZPAY_CHECKOUT_URL as string | undefined) || 'https://wallet.wearemarz.com',
  merchantId: (import.meta.env.VITE_MARZPAY_MERCHANT_ID as string | undefined) || '',
  isConfigured: Boolean(import.meta.env.VITE_MARZPAY_MERCHANT_ID),
};
