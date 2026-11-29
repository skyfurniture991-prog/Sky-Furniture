/**
 * Menghasilkan supabase/seed_palembang_real.sql secara deterministik dan idempoten
 * dari SUMSEL_VERIFIED_ENTRIES (30 pesanan selesai & 30 ulasan area Palembang/Sumsel).
 * Jalankan: node scripts/generate-palembang-seed.mjs
 */
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { createServer } from "vite";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");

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

const q = (v) => (v === null || v === undefined ? "null" : `'${String(v).replace(/'/g, "''")}'`);
const n = (v) => (v === null || v === undefined ? "null" : String(v));
const arr = (list) =>
  !list || list.length === 0 ? "'{}'::text[]" : `array[${list.map(q).join(", ")}]::text[]`;

const MATERIAL_PRICES = Object.fromEntries(productsMod.MATERIALS.map((m) => [m.name, m.price]));
const ALL_PAYMENTS = Object.values(storeMod.PAYMENT_METHODS).flat();
const PAYMENT_BY_ID = Object.fromEntries(ALL_PAYMENTS.map((p) => [p.id, p]));
const SHIPPING_BY_ID = Object.fromEntries(storeMod.SHIPPING_METHODS.map((s) => [s.id, s]));

export function buildOrderComputation(entry) {
  const prod = productsMod.PRODUCT_BY_ID[entry.productId];
  if (!prod) throw new Error(`Produk ID ${entry.productId} tidak ditemukan`);

  const matDelta =
    (MATERIAL_PRICES[entry.material] ?? 0) -
    (MATERIAL_PRICES[prod.material || "Kanvas Linen"] ?? 0);
  const unit = prod.price + matDelta;
  const subtotal = unit * entry.qty;

  const promo = entry.promoCode ? storeMod.PROMO_CODES[entry.promoCode] : null;
  let discount = 0;
  if (promo && subtotal >= promo.min) {
    if (promo.type === "percent") {
      discount = Math.min(Math.round((subtotal * promo.value) / 100), promo.max ?? Number.MAX_SAFE_INTEGER);
    } else if (promo.type === "flat") {
      discount = Math.min(promo.value, subtotal);
    }
  }

  const ship = SHIPPING_BY_ID[entry.shippingId];
  let shippingFee = ship.price;
  if (promo?.type === "shipping" && subtotal >= promo.min) {
    shippingFee = 0;
  } else if (ship.freeAbove != null && subtotal >= ship.freeAbove) {
    shippingFee = 0;
  }

  const total = Math.max(0, subtotal - discount + shippingFee);
  const tax = Math.round((total * storeMod.TAX_RATE) / (1 + storeMod.TAX_RATE));
  const colorName = productsMod.COLORS[entry.colorKey]?.name || entry.colorKey;
  const options = [
    colorName,
    entry.material,
    ...(prod.hasOrientation && entry.orientation ? [entry.orientation] : []),
  ];
  const paymentName = PAYMENT_BY_ID[entry.paymentId]?.name || entry.paymentId.toUpperCase();

  return {
    prod,
    ship,
    paymentName,
    unit,
    subtotal,
    discount,
    shippingFee,
    tax,
    total,
    options,
  };
}

const orderBlocks = reviewsMod.SUMSEL_VERIFIED_ENTRIES.map((e, idx) => {
  const calc = buildOrderComputation(e);
  const orderDays = e.daysAgo + 5;
  const reviewDays = e.daysAgo;
  const tracking = `SKY-${e.shippingId.toUpperCase()}-${String(10101 + idx)}`;

  return `  -- ${idx + 1}. ${e.name} (${e.reviewCity}) - ${calc.prod.name} (${e.rating}★)
  if not exists (select 1 from public.orders where code = ${q(e.orderCode)}) then
    v_created := now() - interval '${orderDays} days';
    select coalesce(image, ${q(calc.prod.image)}), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = ${n(e.productId)};

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      ${q(e.orderCode)}, 'delivered', 'paid', ${q(e.name)}, ${q(e.phone)}, ${q(e.email)},
      ${q(e.address)}, 'Sumatera Selatan', ${q(e.city)}, ${q(e.district)}, ${q(e.postalCode)},
      ${q(calc.ship.id)}, ${q(calc.ship.name)}, ${n(calc.shippingFee)},
      v_created + interval '5 days', ${q(tracking)},
      ${q(e.paymentId)}, ${q(calc.paymentName)}, ${q(e.promoCode)},
      ${n(calc.subtotal)}, ${n(calc.discount)}, ${n(calc.tax)}, ${n(calc.total)},
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, ${n(e.productId)}, coalesce(v_prod_slug, ${q(calc.prod.slug)}),
      coalesce(v_prod_name, ${q(calc.prod.name)}), v_prod_image,
      ${arr(calc.options)}, ${q(e.material)}, ${n(e.qty)}, ${n(calc.unit)}, ${n(calc.subtotal)}
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   ${q(`Pesanan diterima dari ${e.district}, ${e.city} dan masuk antrean workshop.`)}, v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   ${q(`Armada pengiriman menuju ${e.district}, ${e.city}.`)}, v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = ${q(e.name)} and city = ${q(e.reviewCity)} and product_id = ${n(e.productId)}
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      ${n(e.productId)}, ${q(e.name)}, ${q(e.reviewCity)}, ${n(e.rating)},
      ${q(e.comment)}, ${q(e.image ?? null)}, true, now() - interval '${reviewDays} days' + interval '6 hours'
    );
  end if;`;
}).join("\n\n");

const sql = `-- =====================================================================
-- SKY FURNITURE - Seed 30 Pelanggan, Pesanan Selesai & Ulasan Asli Sumsel
-- Area penjualan: Kota Palembang & Kabupaten/Kota Sumatera Selatan
--
-- Cara pakai:
--   1. Buka Supabase Dashboard > SQL Editor > New query
--   2. Tempel seluruh isi file ini lalu klik "Run"
--   3. Aman dijalankan ulang (idempoten, tidak menghapus order yang sudah ada)
-- =====================================================================

-- Pastikan metode pembayaran BRI & lainnya aktif
insert into public.payment_methods (id, group_key, name, code, description, sort_order)
values
  ('bri', 'transfer', 'BRI Virtual Account', 'BRI', 'Pembayaran otomatis via BRIMO / ATM BRI', 3),
  ('bca', 'transfer', 'BCA Virtual Account', 'BCA', 'Pembayaran otomatis, konfirmasi instan', 0),
  ('mandiri', 'transfer', 'Mandiri Virtual Account', 'Mandiri', 'Berlaku 24 jam, bayar via ATM / M-Banking', 1),
  ('bni', 'transfer', 'BNI Virtual Account', 'BNI', 'Pembayaran ATM / Internet Banking BNI', 2)
on conflict (id) do update set is_active = true;

-- Hapus ulasan dummy lama (luar wilayah penjualan Palembang & Sumsel)
delete from public.reviews
 where city in ('Tangerang', 'BSD', 'Jakarta Selatan', 'Bandung', 'Surabaya', 'Semarang');

-- Masukkan 30 pesanan selesai + riwayat status + ulasan terverifikasi Palembang & Sumsel
do $palembang$
declare
  v_order_id   uuid;
  v_created    timestamptz;
  v_prod_image text;
  v_prod_slug  text;
  v_prod_name  text;
begin
${orderBlocks}
end
$palembang$;

-- Hitung ulang rating, review_count, dan sold_count secara RIIL dari tabel reviews & order_items
update public.products p
set
  rating = coalesce(
    (select round(avg(r.rating)::numeric, 1)
       from public.reviews r
      where r.product_id = p.id and r.is_approved),
    5.0
  ),
  review_count = coalesce(
    (select count(*)::int
       from public.reviews r
      where r.product_id = p.id and r.is_approved),
    0
  ),
  sold_count = coalesce(
    (select sum(oi.qty)::int
       from public.order_items oi
       join public.orders o on o.id = oi.order_id
      where oi.product_id = p.id
        and not oi.is_bonus
        and o.status <> 'cancelled'),
    0
  );

-- Perbarui statistik rating Hero di site_settings sesuai kalkulasi rata-rata riil ulasan
update public.site_settings
set value = jsonb_set(
  value,
  '{stats}',
  (
    select jsonb_agg(
      case
        when elem ->> 'label' ilike '%ulasan%' then
          jsonb_set(
            elem,
            '{value}',
            to_jsonb(
              coalesce(
                (select round(avg(r.rating)::numeric, 1) from public.reviews r where r.is_approved),
                4.8
              )
            )
          )
        else elem
      end
    )
    from jsonb_array_elements(value -> 'stats') as elem
  )
)
where key = 'hero'
  and jsonb_typeof(value -> 'stats') = 'array';

-- Sinkronkan ringkasan ulasan & pesanan di pengumuman/footer bila masih memakai teks lama
update public.announcements
   set text = 'Gratis ongkir se-Sumatera Selatan untuk belanja di atas Rp 3 juta'
 where text ilike '%Jawa & Bali%';

-- Perbarui nomor WhatsApp toko di site_settings
insert into public.site_settings (key, value) values
  ('whatsapp_number', to_jsonb(${q(storeMod.WHATSAPP_NUMBER)}::text)),
  ('phone_display', to_jsonb(${q(storeMod.WHATSAPP_DISPLAY)}::text))
on conflict (key) do update set value = excluded.value;
`;

const out = resolve(root, "supabase", "seed_palembang_real.sql");
mkdirSync(dirname(out), { recursive: true });
writeFileSync(out, sql, "utf8");
console.log(`seed_palembang_real.sql ditulis: ${out} (${reviewsMod.SUMSEL_VERIFIED_ENTRIES.length} pesanan & ulasan Sumsel)`);

await vite.close();

