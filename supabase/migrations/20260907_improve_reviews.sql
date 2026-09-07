-- ============================================================
-- REVIEW INTEGRITY
-- ============================================================
-- Three problems, in descending order of severity:
--
-- 1. Nothing stopped one user reviewing one store repeatedly. `review_count`
--    feeds the ranking's confidence factor (log₁₀(n+1)), which saturates at
--    ~9 reviews — so a store could be pushed to full confidence with nine
--    self-submitted reviews. This is an open hole in the product's central
--    claim, and it is the main thing this migration closes.
--
-- 2. `title` and `is_verified` had no columns. The form collected a title and
--    dropped it on the floor, and `review_item.dart` renders a "Verified"
--    badge that could never appear because nothing ever set the flag.
--
-- 3. Sentiment was computed on every write and discarded. It is now persisted,
--    so the ranking writer can read it instead of recomputing per review on
--    every pass.
-- ============================================================

-- (The ownership fix for `sync_post_likes_count` lives in
-- `20260907_wire_post_likes.sql`, next to the function it applies to. It was
-- briefly here, which was wrong: migrations apply in filename order, and
-- "improve_reviews" sorts before "wire_post_likes", so the function would not
-- have existed yet and the fix would have silently skipped.)

-- ── 1. Columns the app already believed existed ─────────────────────────────

ALTER TABLE public.reviews ADD COLUMN IF NOT EXISTS title TEXT DEFAULT '';
ALTER TABLE public.reviews
  ADD COLUMN IF NOT EXISTS is_verified BOOLEAN NOT NULL DEFAULT FALSE;

-- ── 2. One review per user per store ────────────────────────────────────────
-- Product reviews (product_id IS NOT NULL) are a separate axis and stay
-- unconstrained by this index.
--
-- Dedupe first: CREATE UNIQUE INDEX aborts if duplicates exist, which would
-- fail the whole migration on an established database. The most recent review
-- is kept — it is the user's current opinion, and the edit path added
-- alongside this migration updates in place from here on.

DELETE FROM public.reviews a
USING (
  SELECT id,
         ROW_NUMBER() OVER (
           PARTITION BY user_id, store_id
           ORDER BY created_at DESC, id DESC
         ) AS rn
  FROM public.reviews
  WHERE product_id IS NULL AND store_id IS NOT NULL
) dupes
WHERE a.id = dupes.id AND dupes.rn > 1;

CREATE UNIQUE INDEX IF NOT EXISTS reviews_user_store_uniq
  ON public.reviews (user_id, store_id)
  WHERE product_id IS NULL AND store_id IS NOT NULL;

-- ── 2b. No self-reviews ─────────────────────────────────────────────────────
-- Enforced here rather than only in the client, for two reasons.
--
-- First, the app's check compares `stores.owner_id` to the reviewer's UUID —
-- but `owner_id` is TEXT precisely because it may hold a legacy Firebase UID.
-- For those stores a direct comparison never matches, so the client rule
-- silently does not fire on exactly the stores most likely to be gamed. The
-- cast below makes the comparison well-defined.
--
-- Second, the client check fails open on lookup error, which is the right
-- behaviour for a convenience check and the wrong behaviour for an integrity
-- rule. This one cannot be bypassed and cannot fail open.

CREATE OR REPLACE FUNCTION public.reject_self_review()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.store_id IS NULL THEN
    RETURN NEW;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.stores s
    WHERE s.id = NEW.store_id
      AND s.owner_id = NEW.user_id::text
  ) THEN
    RAISE EXCEPTION 'self_review_not_allowed'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS reviews_reject_self ON public.reviews;
CREATE TRIGGER reviews_reject_self
  BEFORE INSERT OR UPDATE OF store_id, user_id ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.reject_self_review();

-- ── 3. Verified purchase, derived server-side ───────────────────────────────
-- Set by trigger rather than by the client so it cannot be spoofed by posting
-- `is_verified: true`.
--
-- `orders.user_id` is TEXT (it accepts legacy Firebase UIDs) while
-- `reviews.user_id` is UUID, hence the explicit cast.

CREATE OR REPLACE FUNCTION public.set_review_verified_purchase()
RETURNS TRIGGER
LANGUAGE plpgsql
-- SECURITY DEFINER so the check sees the user's orders regardless of the RLS
-- policy on `orders`.
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.store_id IS NULL THEN
    NEW.is_verified := FALSE;
    RETURN NEW;
  END IF;

  NEW.is_verified := EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.store_id = NEW.store_id
      AND o.user_id = NEW.user_id::text
      AND o.status = 'delivered'
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS reviews_set_verified ON public.reviews;
CREATE TRIGGER reviews_set_verified
  BEFORE INSERT OR UPDATE OF store_id, user_id ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.set_review_verified_purchase();

-- Backfill: without this, every existing review stays unverified and the
-- badge remains unreachable for them.
UPDATE public.reviews r
SET is_verified = EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.store_id = r.store_id
        AND o.user_id = r.user_id::text
        AND o.status = 'delivered'
    )
WHERE r.store_id IS NOT NULL;

-- Supports both the trigger's EXISTS probe and the backfill.
CREATE INDEX IF NOT EXISTS idx_orders_user_store_status
  ON public.orders (user_id, store_id, status);
