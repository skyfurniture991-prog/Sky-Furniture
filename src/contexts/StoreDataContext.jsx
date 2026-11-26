/* eslint-disable react-refresh/only-export-components */
import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import {
  ALL_PRODUCTS,
  COLORS,
  PRODUCTS,
  PRODUCT_BY_ID,
  REVIEW_POOL,
  STORE_REVIEW_STATS,
  getReviews as getStaticReviews,
} from "../data/products";
import { computeReviewStats, enrichReview } from "../data/reviews";
import { HERO_DATA } from "../data/store";
import { isSupabaseConfigured, supabase } from "../lib/supabase";

const StoreDataContext = createContext(null);

const LEGACY_NON_SUMSEL_CITIES = new Set([
  "Tangerang",
  "BSD",
  "Jakarta Selatan",
  "Bandung",
  "Surabaya",
  "Semarang",
]);

const BADGE_CLASS_BY_STYLE = {
  primary: { color: "bg-primary", textColor: "text-on-primary" },
  secondary: { color: "bg-secondary", textColor: "text-on-secondary" },
  tertiary: { color: "bg-tertiary", textColor: "text-on-tertiary" },
  amber: { color: "bg-secondary-container", textColor: "text-on-secondary-container" },
  soft: { color: "bg-primary-fixed", textColor: "text-on-primary-fixed" },
};

function normalizeDbProduct(db, reviewMap) {
  const base = PRODUCT_BY_ID[Number(db.id)] || {};
  const prodReviews = reviewMap[Number(db.id)] || [];
  const hasRealReviews = prodReviews.length > 0;
  const computedAvg = hasRealReviews
    ? Number((prodReviews.reduce((s, r) => s + r.rating, 0) / prodReviews.length).toFixed(1))
    : Number(db.rating ?? base.rating ?? 5.0);

  const colorList = Array.isArray(db.colors)
    ? db.colors.map((k) => (typeof k === "string" ? COLORS[k] : k)).filter(Boolean)
    : base.colors || [];

  const footprint = {
    p: Number(db.footprint_p ?? base.footprint?.p ?? 100),
    l: Number(db.footprint_l ?? base.footprint?.l ?? 80),
    t: Number(db.footprint_t ?? base.footprint?.t ?? 80),
  };

  const originalPrice = Number(db.original_price ?? base.originalPrice ?? 0);
  const price = Number(db.price ?? base.price ?? 0);
  const badgeStyle = BADGE_CLASS_BY_STYLE[db.badge_style] || BADGE_CLASS_BY_STYLE.primary;

  return {
    ...base,
    id: Number(db.id),
    slug: db.slug || base.slug,
    name: db.name || base.name,
    category: db.category_id || base.category,
    subtitle: db.subtitle ?? base.subtitle ?? "",
    description: db.description ?? base.description ?? "",
    about: db.about ?? base.about ?? "",
    image: db.image || base.image || "",
    gallery: Array.isArray(db.gallery) && db.gallery.length ? db.gallery : base.gallery,
    badge: db.badge_text ? { text: db.badge_text, ...badgeStyle } : db.badge_text === null ? null : base.badge,
    rating: computedAvg,
    reviewCount: hasRealReviews ? prodReviews.length : Number(db.review_count ?? base.reviewCount ?? 0),
    soldCount: Number(db.sold_count ?? base.soldCount ?? 0),
    originalPrice,
    price,
    discount: originalPrice > 0 ? Math.max(0, Math.round((1 - price / originalPrice) * 100)) : 0,
    colors: colorList.length ? colorList : base.colors || [],
    materials: Array.isArray(db.materials) ? db.materials : base.materials || [],
    material: db.material ?? base.material ?? null,
    footprint,
    dimensions: `P ${footprint.p}cm × L ${footprint.l}cm × T ${footprint.t}cm`,
    minRoom: {
      w: (footprint.p + 70) / 100,
      l: (footprint.l + 80) / 100,
    },
    frame: db.frame ?? base.frame ?? "",
    cushion: db.cushion ?? base.cushion ?? null,
    stock: db.stock_label ?? base.stock ?? null,
    stockQty: Number(db.stock_qty ?? base.stockQty ?? 12),
    leadTime: db.lead_time ?? base.leadTime ?? "Jahit 3 hari",
    hasOrientation: Boolean(db.has_orientation ?? base.hasOrientation),
    seats: db.seats ?? base.seats ?? null,
    bonusProductId: db.bonus_product_id ?? base.bonusProductId ?? null,
    featured: Boolean(db.featured ?? base.featured),
    isActive: db.is_active !== false,
    specs: Array.isArray(db.specs) && db.specs.length ? db.specs : base.specs || [],
  };
}

async function fetchPublicStoreSnapshot() {
  if (!isSupabaseConfigured || !supabase) return null;
  const { data, error } = await supabase.rpc("public_content");
  if (error || !data) return null;

  const rawReviews = Array.isArray(data.reviews) ? data.reviews : [];
  const approvedRaw = rawReviews.filter((r) => r && r.is_approved !== false);

  // Bila DB masih hanya berisi data seed lama non-Sumsel (belum di-seed Sumsel),
  // pertahankan data Palembang & Sumsel terbaru agar UI tetap akurat sebelum SQL dijalankan.
  const isOnlyLegacySeed =
    approvedRaw.length > 0 &&
    approvedRaw.every((r) => LEGACY_NON_SUMSEL_CITIES.has(String(r.city || "").trim()));

  const rawProducts = Array.isArray(data.products) ? data.products : [];
  const nameLookup = new Map(ALL_PRODUCTS.map((p) => [p.id, p.name]));
  for (const dp of rawProducts) {
    if (dp?.id && dp?.name) nameLookup.set(Number(dp.id), dp.name);
  }

  let nextReviews = null;
  let nextProducts = null;

  if (!isOnlyLegacySeed && approvedRaw.length > 0) {
    nextReviews = approvedRaw.map((r, i) =>
      enrichReview(
        {
          ...r,
          productName: r.product_id ? nameLookup.get(Number(r.product_id)) || null : null,
        },
        i
      )
    );

    const byProduct = {};
    for (const r of nextReviews) {
      if (!r.productId) continue;
      const pid = Number(r.productId);
      if (!byProduct[pid]) byProduct[pid] = [];
      byProduct[pid].push(r);
    }

    if (rawProducts.length > 0) {
      const normalized = rawProducts
        .filter((dp) => dp.is_active !== false)
        .map((dp) => normalizeDbProduct(dp, byProduct));
      if (normalized.length > 0) nextProducts = normalized;
    }
  } else if (rawProducts.length > 0 && !isOnlyLegacySeed) {
    const normalized = rawProducts
      .filter((dp) => dp.is_active !== false)
      .map((dp) => normalizeDbProduct(dp, {}));
    if (normalized.length > 0) nextProducts = normalized;
  }

  return {
    reviews: nextReviews,
    products: nextProducts,
    hero: data.settings?.hero && typeof data.settings.hero === "object" ? data.settings.hero : null,
  };
}

export function StoreDataProvider({ children }) {
  const [products, setProducts] = useState(PRODUCTS);
  const [reviews, setReviews] = useState(REVIEW_POOL);
  const [heroData, setHeroData] = useState(HERO_DATA);
  const [hydrated, setHydrated] = useState(false);

  const applySnapshot = useCallback((snap) => {
    if (!snap) return;
    if (snap.reviews) setReviews(snap.reviews);
    if (snap.products) setProducts(snap.products);
    if (snap.hero) setHeroData((prev) => ({ ...prev, ...snap.hero }));
    setHydrated(true);
  }, []);

  const refreshStoreData = useCallback(async () => {
    try {
      const snap = await fetchPublicStoreSnapshot();
      applySnapshot(snap);
    } catch (err) {
      console.warn("Gagal memuat konten toko live:", err);
    }
  }, [applySnapshot]);

  useEffect(() => {
    let active = true;
    fetchPublicStoreSnapshot()
      .then((snap) => {
        if (active) applySnapshot(snap);
      })
      .catch((err) => {
        console.warn("Gagal memuat konten toko live:", err);
      });
    return () => {
      active = false;
    };
  }, [applySnapshot]);

  const ratingStats = useMemo(() => computeReviewStats(reviews), [reviews]);

  const productsById = useMemo(
    () => Object.fromEntries(products.map((p) => [p.id, p])),
    [products]
  );

  const productsBySlug = useMemo(
    () => Object.fromEntries(products.map((p) => [p.slug, p])),
    [products]
  );

  const featuredProducts = useMemo(
    () => products.filter((p) => p.featured),
    [products]
  );

  const getProduct = useCallback(
    (idOrSlug) => productsBySlug[idOrSlug] ?? productsById[Number(idOrSlug)] ?? null,
    [productsBySlug, productsById]
  );

  const getProductReviews = useCallback(
    (product) => getStaticReviews(product, reviews),
    [reviews]
  );

  const value = useMemo(
    () => ({
      products,
      featuredProducts,
      productsById,
      productsBySlug,
      reviews,
      ratingStats: reviews.length ? ratingStats : STORE_REVIEW_STATS,
      heroData,
      hydrated,
      getProduct,
      getProductReviews,
      refreshStoreData,
    }),
    [
      products,
      featuredProducts,
      productsById,
      productsBySlug,
      reviews,
      ratingStats,
      heroData,
      hydrated,
      getProduct,
      getProductReviews,
      refreshStoreData,
    ]
  );

  return <StoreDataContext.Provider value={value}>{children}</StoreDataContext.Provider>;
}

export function useStoreData() {
  const ctx = useContext(StoreDataContext);
  if (!ctx) throw new Error("useStoreData must be used within StoreDataProvider");
  return ctx;
}
