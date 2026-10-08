-- ============================================================================
-- MIGRATION 005: CHAT ATTACHMENTS & LOCATION COORDINATES
-- Adds image attachments to messages and latitude/longitude to service requests
-- ============================================================================

-- 1. Extend messages table with image_url and make message_text optional when image is present
ALTER TABLE public.messages
  ADD COLUMN IF NOT EXISTS image_url TEXT;

-- In case message_text was strictly NOT NULL, allow empty text if an image is attached
ALTER TABLE public.messages
  ALTER COLUMN message_text DROP NOT NULL;

-- 2. Extend service_requests and jobs with latitude & longitude for live GPS pinning
ALTER TABLE public.service_requests
  ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION,
  ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION;

ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION,
  ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION;

-- 3. Create Storage bucket for chat attachments if it does not exist
INSERT INTO storage.buckets (id, name, public)
VALUES ('chat-attachments', 'chat-attachments', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 4. Storage policies for chat attachments
-- Allow authenticated users to upload files to chat-attachments bucket
CREATE POLICY "Authenticated users can upload chat attachments"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'chat-attachments');

-- Allow anyone to view/read chat attachments (public bucket)
CREATE POLICY "Public read for chat attachments"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'chat-attachments');
