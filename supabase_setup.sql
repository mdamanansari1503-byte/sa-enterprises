-- ============================================================================
-- SA Enterprises — Supabase Database & Storage Setup
-- ============================================================================
-- INSTRUCTIONS:
-- 1. Supabase Dashboard -> Authentication -> Users -> Add User (Owner ka email + password).
-- 2. User banne ke baad uski "User UID" copy karein.
-- 3. Neeche diye gaye SQL mein 'ea5183a4-e336-4044-9344-e487b7d2a5ff' ki jagah wo UID paste karein (4 jagah).
-- 4. Supabase Dashboard -> SQL Editor mein ye poora script run karein.
-- ============================================================================

-- 1. Products Table
CREATE TABLE IF NOT EXISTS public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name_hi TEXT NOT NULL,
  name_en TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('Furniture', 'Electronics')),
  price INTEGER CHECK (price IS NULL OR price >= 0),
  size TEXT DEFAULT '',
  material TEXT DEFAULT '',
  warranty TEXT DEFAULT '',
  in_stock BOOLEAN NOT NULL DEFAULT true,
  photos JSONB NOT NULL DEFAULT '[]'::jsonb, -- Array of { "url": "...", "path": "..." }
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_products_updated_at ON public.products;
CREATE TRIGGER trg_products_updated_at
  BEFORE UPDATE ON public.products
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- 2. Enable Row Level Security (RLS) on products
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

-- Sab log (public) products padh sakte hain
DROP POLICY IF EXISTS "Public can read products" ON public.products;
CREATE POLICY "Public can read products"
  ON public.products
  FOR SELECT
  USING (true);

-- Sirf owner hi product add kar sakta hai
DROP POLICY IF EXISTS "Owner can insert products" ON public.products;
CREATE POLICY "Owner can insert products"
  ON public.products
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid);

-- Sirf owner hi product edit kar sakta hai
DROP POLICY IF EXISTS "Owner can update products" ON public.products;
CREATE POLICY "Owner can update products"
  ON public.products
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid)
  WITH CHECK (auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid);

-- Sirf owner hi product delete kar sakta hai
DROP POLICY IF EXISTS "Owner can delete products" ON public.products;
CREATE POLICY "Owner can delete products"
  ON public.products
  FOR DELETE
  TO authenticated
  USING (auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid);

-- 3. Storage Bucket: product-photos (Public read, Owner-only write/delete)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'product-photos',
  'product-photos',
  true,
  5242880, -- 5MB max per file
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp'];

-- Storage RLS Policies
DROP POLICY IF EXISTS "Public can view product photos" ON storage.objects;
CREATE POLICY "Public can view product photos"
  ON storage.objects
  FOR SELECT
  USING (bucket_id = 'product-photos');

DROP POLICY IF EXISTS "Owner can upload product photos" ON storage.objects;
CREATE POLICY "Owner can upload product photos"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'product-photos'
    AND auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid
  );

DROP POLICY IF EXISTS "Owner can update product photos" ON storage.objects;
CREATE POLICY "Owner can update product photos"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'product-photos'
    AND auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid
  );

DROP POLICY IF EXISTS "Owner can delete product photos" ON storage.objects;
CREATE POLICY "Owner can delete product photos"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'product-photos'
    AND auth.uid() = 'ea5183a4-e336-4044-9344-e487b7d2a5ff'::uuid
  );
