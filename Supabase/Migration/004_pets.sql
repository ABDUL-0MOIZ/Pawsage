-- ==========================================
-- PAWSAGE PROJECT
-- Migration 004 - Pet Profile Management
-- Developer: Husnain
-- Sprint 1
-- ==========================================

BEGIN;

-- 1. Create Pets Table

CREATE TABLE public.pets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    owner_id UUID NOT NULL
        REFERENCES public.profiles(id)
        ON DELETE CASCADE,

    name TEXT NOT NULL
        CHECK (length(trim(name)) BETWEEN 1 AND 80),

    species TEXT NOT NULL
        CHECK (species IN ('Cat', 'Dog')),

    breed TEXT NOT NULL
        CHECK (length(trim(breed)) BETWEEN 1 AND 80),

    age NUMERIC NOT NULL
        CHECK (age >= 0 AND age < 'Infinity'::numeric),

    weight NUMERIC NOT NULL
        CHECK (weight > 0 AND weight < 'Infinity'::numeric),

    photo TEXT
        CHECK (
            photo IS NULL OR
            split_part(photo, '/', 1) = owner_id::text
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. Create Index

CREATE INDEX idx_pets_owner_id
ON public.pets(owner_id, created_at);

-- 3. Automatically Update Timestamp

CREATE FUNCTION public.update_pet_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trigger_update_pet_timestamp
BEFORE UPDATE ON public.pets
FOR EACH ROW
EXECUTE FUNCTION public.update_pet_timestamp();

-- 4. Enable Row Level Security

ALTER TABLE public.pets
ENABLE ROW LEVEL SECURITY;

-- 5. Database Permissions

REVOKE ALL ON public.pets
FROM PUBLIC, anon, authenticated;

GRANT SELECT ON public.pets
TO authenticated;

GRANT INSERT (
    owner_id, name, species, breed,
    age, weight, photo
) ON public.pets TO authenticated;

GRANT UPDATE (
    name, species, breed,
    age, weight, photo
) ON public.pets TO authenticated;

-- 6. Owner Can View Own Pets

CREATE POLICY "Owners can view own pets"
ON public.pets
FOR SELECT
TO authenticated
USING (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
);

-- 7. Owner Can Add Pets

CREATE POLICY "Owners can add pets"
ON public.pets
FOR INSERT
TO authenticated
WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
);

-- 8. Owner Can Edit Own Pets

CREATE POLICY "Owners can edit own pets"
ON public.pets
FOR UPDATE
TO authenticated
USING (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
)
WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
);

-- 9. Create Private Pet Photos Bucket

INSERT INTO storage.buckets (
    id,
    name,
    public,
    file_size_limit,
    allowed_mime_types
)
VALUES (
    'pet-photos',
    'pet-photos',
    false,
    5242880,
    ARRAY[
        'image/jpeg',
        'image/png',
        'image/webp'
    ]
);

-- 10. Allow Owners To Upload Photos

CREATE POLICY "Owners can upload pet photos"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'pet-photos'
    AND (storage.foldername(name))[1]
        = (SELECT auth.uid())::text
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
);

-- 11. Allow Owners To View Photos

CREATE POLICY "Owners can view pet photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (
    bucket_id = 'pet-photos'
    AND (storage.foldername(name))[1]
        = (SELECT auth.uid())::text
    AND EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = (SELECT auth.uid())
        AND role = 'owner'
    )
);

COMMIT;