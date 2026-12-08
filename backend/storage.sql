-- SwipeWardrobe — Supabase Storage buckets and policies
-- Run AFTER supabase_schema.sql, in the same Supabase project.
--
-- Both buckets are PRIVATE. Object paths must be namespaced by user id:
--   garment-images:      {auth_user_id}/{wardrobe_item_id-or-uuid}.jpg
--   inspiration-images:  {auth_user_id}/{inspiration_upload_id-or-uuid}.jpg
-- The first path segment is checked against auth.uid() in every policy below,
-- so a user can never read, write, or delete another user's images.
-- Clients display images by requesting short-lived signed URLs for paths they
-- own; no public URLs should be used for wardrobe or inspiration photos.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  (
    'garment-images',
    'garment-images',
    false,
    10485760, -- 10 MiB
    array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
  ),
  (
    'inspiration-images',
    'inspiration-images',
    false,
    10485760, -- 10 MiB
    array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
  )
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- SELECT (download / signed-URL creation) — own folder only -------------------
drop policy if exists "swipewardrobe_images_select_own" on storage.objects;
create policy "swipewardrobe_images_select_own" on storage.objects
  for select to authenticated
  using (
    bucket_id in ('garment-images', 'inspiration-images')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- INSERT (upload) — own folder only -------------------------------------------
drop policy if exists "swipewardrobe_images_insert_own" on storage.objects;
create policy "swipewardrobe_images_insert_own" on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('garment-images', 'inspiration-images')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- UPDATE (overwrite / replace) — own folder only -------------------------------
drop policy if exists "swipewardrobe_images_update_own" on storage.objects;
create policy "swipewardrobe_images_update_own" on storage.objects
  for update to authenticated
  using (
    bucket_id in ('garment-images', 'inspiration-images')
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id in ('garment-images', 'inspiration-images')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- DELETE — own folder only ------------------------------------------------------
drop policy if exists "swipewardrobe_images_delete_own" on storage.objects;
create policy "swipewardrobe_images_delete_own" on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('garment-images', 'inspiration-images')
    and (storage.foldername(name))[1] = auth.uid()::text
  );
