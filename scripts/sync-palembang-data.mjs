/**
 * Menyinkronkan 30 pelanggan, pesanan selesai, ulasan Palembang & Sumsel,
 * serta kalkulasi ulang rating/review_count/sold_count langsung ke Supabase.
 *
 * Cara pakai:
 *   - Menggunakan Service Role Key:
 *     $env:SUPABASE_SERVICE_ROLE_KEY="eyJ..."; node scripts/sync-palembang-data.mjs
 *   - Atau menggunakan akun Admin toko (yang terdaftar di tabel public.admins):
 *     $env:SKY_ADMIN_EMAIL="..."; $env:SKY_ADMIN_PASSWORD="..."; node scripts/sync-palembang-data.mjs
 */
import { readFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { createInterface } from "node:readline";
import { fileURLToPath } from "node:url";
import { createClient } from "@supabase/supabase-js";
import { createServer } from "vite";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");

const env = Object.fromEntries(
  readFileSync(resolve(root, ".env"), "utf8")
    .split(/\r?\n/)
    .filter((l) => l.trim() && !l.trim().startsWith("#") && l.includes("="))
    .map((l) => [l.slice(0, l.indexOf("=")).trim(), l.slice(l.indexOf("=") + 1).trim()])
);

const url = (env.VITE_SUPABASE_URL || "").replace(/\/rest\/v1\/?$/i, "").replace(/\/+$/, "");
const anonKey = env.VITE_SUPABASE_ANON_KEY;
const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY || env.SUPABASE_SERVICE_ROLE_KEY;

if (!url || (!anonKey && !serviceKey)) {
  throw new Error("VITE_SUPABASE_URL dan key Supabase belum diisi di .env");
}

const ask = (question, hidden = false) =>
  new Promise((done) => {
    const rl = createInterface({ input: process.stdin, output: process.stdout, terminal: true });
    if (hidden) {
      rl._writeToOutput = (s) => {
        if (s.startsWith(question)) rl.output.write(question);
        else if (!/\r?\n/.test(s)) rl.output.write("*");
        else rl.output.write(s);
      };
    }
    rl.question(question, (answer) => {
      rl.close();
      if (hidden) process.stdout.write("\n");
      done(answer.trim());
    });
  });

let supabase;
if (serviceKey) {
  supabase = createClient(url, serviceKey, { auth: { persistSession: false } });
  console.log("✓ Terhubung menggunakan SUPABASE_SERVICE_ROLE_KEY");
} else {
  const email = process.env.SKY_ADMIN_EMAIL || (await ask("Email admin   : "));
  const password = process.env.SKY_ADMIN_PASSWORD || (await ask("Password admin: ", true));
  supabase = createClient(url, anonKey, { auth: { persistSession: false } });
  const { error: loginErr } = await supabase.auth.signInWithPassword({ email, password });
  if (loginErr) throw new Error(`Login gagal: ${loginErr.message}`);
  const { data: isAdmin } = await supabase.rpc("is_admin");
  if (!isAdmin) throw new Error("Akun ini tidak terdaftar sebagai admin di public.admins.");
  console.log("✓ Login admin berhasil");
}

const vite = await createServer({
  root,
  logLevel: "error",
  appType: "custom",
  server: { middlewareMode: true, hmr: false, ws: false },
  optimizeDeps: { noDiscovery: true, include: [] },
});

const productsMod = await vite.ssrLoadModule("/src/data/products.js");
const storeMod = await vite.ssrLoadModule("/src/data/store.js");
const reviewsMod = await vite.ssrLoadModule("/src/data/reviews.js");
await vite.close();

const MATERIAL_PRICES = Object.fromEntries(productsMod.MATERIALS.map((m) => [m.name, m.price]));
const PAYMENT_BY_ID = Object.fromEntries(Object.values(storeMod.PAYMENT_METHODS).flat().map((p) => [p.id, p]));
const SHIPPING_BY_ID = Object.fromEntries(storeMod.SHIPPING_METHODS.map((s) => [s.id, s]));

// 1. Bersihkan ulasan dummy non-Sumsel
const legacyCities = ["Tangerang", "BSD", "Jakarta Selatan", "Bandung", "Surabaya", "Semarang"];
const { error: delErr } = await supabase.from("reviews").delete().in("city", legacyCities);
if (delErr) throw new Error(`Hapus ulasan dummy lama gagal: ${delErr.message}`);
console.log("✓ Ulasan dummy non-Sumsel dibersihkan");

// 2. Muat daftar produk aktif di DB agar image/slug sinkron
const { data: dbProducts, error: prodFetchErr } = await supabase.from("products").select("id, slug, name, image");
if (prodFetchErr) throw new Error(`Gagal memuat produk: ${prodFetchErr.message}`);
const dbProdMap = Object.fromEntries((dbProducts || []).map((p) => [Number(p.id), p]));

// 3. Masukkan 30 pesanan selesai + riwayat + ulasan secara idempoten
for (const e of reviewsMod.SUMSEL_VERIFIED_ENTRIES) {
  const prod = productsMod.PRODUCT_BY_ID[e.productId];
  const dbProd = dbProdMap[e.productId] || {};
  const ship = SHIPPING_BY_ID[e.shippingId];
  const matDelta = (MATERIAL_PRICES[e.material] ?? 0) - (MATERIAL_PRICES[prod.material || "Kanvas Linen"] ?? 0);
  const unit = prod.price + matDelta;
  const subtotal = unit * e.qty;

  const promo = e.promoCode ? storeMod.PROMO_CODES[e.promoCode] : null;
  let discount = 0;
  if (promo && subtotal >= promo.min) {
    discount =
      promo.type === "percent"
        ? Math.min(Math.round((subtotal * promo.value) / 100), promo.max ?? Number.MAX_SAFE_INTEGER)
        : promo.type === "flat"
        ? Math.min(promo.value, subtotal)
        : 0;
  }

  let shippingFee = ship.price;
  if (promo?.type === "shipping" && subtotal >= promo.min) shippingFee = 0;
  else if (ship.freeAbove != null && subtotal >= ship.freeAbove) shippingFee = 0;

  const total = Math.max(0, subtotal - discount + shippingFee);
  const tax = Math.round((total * storeMod.TAX_RATE) / (1 + storeMod.TAX_RATE));
  const colorName = productsMod.COLORS[e.colorKey]?.name || e.colorKey;
  const options = [
    colorName,
    e.material,
    ...(prod.hasOrientation && e.orientation ? [e.orientation] : []),
  ];

  const createdAt = new Date(Date.now() - (e.daysAgo + 5) * 86400000);
  const paidAt = new Date(createdAt.getTime() + 25 * 60000);
  const prodAt = new Date(createdAt.getTime() + 1 * 86400000);
  const qcAt = new Date(createdAt.getTime() + 3 * 86400000);
  const shipAt = new Date(createdAt.getTime() + 4 * 86400000);
  const deliveredAt = new Date(createdAt.getTime() + 5 * 86400000);

  const { data: existingOrder } = await supabase
    .from("orders")
    .select("id")
    .eq("code", e.orderCode)
    .maybeSingle();

  if (!existingOrder) {
    const { data: inserted, error: ordErr } = await supabase
      .from("orders")
      .insert({
        code: e.orderCode,
        status: "delivered",
        payment_status: "paid",
        customer_name: e.name,
        customer_phone: e.phone,
        customer_email: e.email,
        address: e.address,
        province: "Sumatera Selatan",
        city: e.city,
        district: e.district,
        postal_code: e.postalCode,
        shipping_id: ship.id,
        shipping_name: ship.name,
        shipping_fee: shippingFee,
        shipping_eta: deliveredAt.toISOString(),
        tracking_number: `SKY-${e.shippingId.toUpperCase()}-${e.orderCode.slice(-5)}`,
        payment_id: e.paymentId,
        payment_name: PAYMENT_BY_ID[e.paymentId]?.name || e.paymentId.toUpperCase(),
        promo_code: e.promoCode,
        subtotal,
        discount,
        tax,
        total,
        paid_at: paidAt.toISOString(),
        created_at: createdAt.toISOString(),
        updated_at: deliveredAt.toISOString(),
      })
      .select("id")
      .single();

    if (ordErr) throw new Error(`Insert order ${e.orderCode} gagal: ${ordErr.message}`);

    const { error: itemErr } = await supabase.from("order_items").insert({
      order_id: inserted.id,
      product_id: e.productId,
      slug: dbProd.slug || prod.slug,
      name: dbProd.name || prod.name,
      image: dbProd.image || prod.image,
      options,
      material: e.material,
      qty: e.qty,
      unit,
      total: subtotal,
    });
    if (itemErr) throw new Error(`Insert item ${e.orderCode} gagal: ${itemErr.message}`);

    await supabase.from("order_status_history").delete().eq("order_id", inserted.id);
    await supabase.from("order_status_history").insert([
      {
        order_id: inserted.id,
        status: "received",
        note: `Pesanan diterima dari ${e.district}, ${e.city} dan masuk antrean workshop.`,
        created_at: createdAt.toISOString(),
      },
      {
        order_id: inserted.id,
        status: "paid",
        note: "Pembayaran terverifikasi lunas oleh tim finance.",
        created_at: paidAt.toISOString(),
      },
      {
        order_id: inserted.id,
        status: "production",
        note: "Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.",
        created_at: prodAt.toISOString(),
      },
      {
        order_id: inserted.id,
        status: "qc",
        note: "Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.",
        created_at: qcAt.toISOString(),
      },
      {
        order_id: inserted.id,
        status: "shipping",
        note: `Armada pengiriman menuju ${e.district}, ${e.city}.`,
        created_at: shipAt.toISOString(),
      },
      {
        order_id: inserted.id,
        status: "delivered",
        note: "Sofa tiba dan selesai dipasang di rumah pelanggan.",
        created_at: deliveredAt.toISOString(),
      },
    ]);
  }

  const { data: existingRev } = await supabase
    .from("reviews")
    .select("id")
    .eq("name", e.name)
    .eq("city", e.reviewCity)
    .eq("product_id", e.productId)
    .maybeSingle();

  if (!existingRev) {
    const reviewAt = new Date(Date.now() - e.daysAgo * 86400000 + 6 * 3600000);
    const { error: revErr } = await supabase.from("reviews").insert({
      product_id: e.productId,
      name: e.name,
      city: e.reviewCity,
      rating: e.rating,
      comment: e.comment,
      image: e.image || null,
      is_approved: true,
      created_at: reviewAt.toISOString(),
    });
    if (revErr) throw new Error(`Insert review ${e.name} gagal: ${revErr.message}`);
  }
}
console.log(`✓ ${reviewsMod.SUMSEL_VERIFIED_ENTRIES.length} pesanan & ulasan Sumsel tersinkron`);

// 4. Kalkulasi ulang rating, review_count, dan sold_count per produk dari seluruh data riil di Supabase
const { data: allReviews } = await supabase.from("reviews").select("product_id, rating, is_approved");
const { data: allOrders } = await supabase.from("orders").select("id, status, items:order_items(product_id, qty, is_bonus)");

for (const p of dbProducts || []) {
  const relRevs = (allReviews || []).filter((r) => r.is_approved !== false && Number(r.product_id) === Number(p.id));
  const avg = relRevs.length > 0 ? Number((relRevs.reduce((s, r) => s + r.rating, 0) / relRevs.length).toFixed(1)) : 5.0;

  let sold = 0;
  for (const ord of allOrders || []) {
    if (ord.status === "cancelled") continue;
    for (const it of ord.items || []) {
      if (!it.is_bonus && Number(it.product_id) === Number(p.id)) sold += Number(it.qty) || 0;
    }
  }

  const { error: updErr } = await supabase
    .from("products")
    .update({ rating: avg, review_count: relRevs.length, sold_count: sold })
    .eq("id", p.id);
  if (updErr) throw new Error(`Update produk ${p.id} gagal: ${updErr.message}`);
}

const stats = reviewsMod.computeReviewStats(allReviews || []);
console.log(`✓ Produk dihitung ulang! Rating global riil: ${stats.average}/5.0 dari ${stats.total} ulasan terverifikasi.`);

