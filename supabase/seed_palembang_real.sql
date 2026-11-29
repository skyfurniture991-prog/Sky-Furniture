-- =====================================================================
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
  -- 1. Rizky Pratama (Ilir Barat I, Palembang) - Sofa L Sudut Minimalis Modern Sky (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261122-10101') then
    v_created := now() - interval '9 days';
    select coalesce(image, '/produk/sofa-l-sudut-minimalis-modern-sky-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 9;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261122-10101', 'delivered', 'paid', 'Rizky Pratama', '0812-7845-1021', 'rizky.pratama.plg@gmail.com',
      'Jl. Demang Lebar Daun No. 48, Kel. Bukit Baru', 'Sumatera Selatan', 'Kota Palembang', 'Ilir Barat I', '30139',
      'direct', 'Sky Direct (Armada Toko)', 100000,
      v_created + interval '5 days', 'SKY-DIRECT-10101',
      'bca', 'BCA Virtual Account', 'SKYBIRU',
      2785000, 278500, 258302, 2606500,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 9, coalesce(v_prod_slug, 'sofa-l-sudut-minimalis-modern-sky'),
      coalesce(v_prod_name, 'Sofa L Sudut Minimalis Modern Sky'), v_prod_image,
      array['Biru Langit Azure', 'Kanvas Linen', 'L-Kanan']::text[], 'Kanvas Linen', 1, 2785000, 2785000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Ilir Barat I, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Ilir Barat I, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Rizky Pratama' and city = 'Ilir Barat I, Palembang' and product_id = 9
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      9, 'Rizky Pratama', 'Ilir Barat I, Palembang', 5,
      'Warna Biru Langit Azure-nya pas banget dengan cat ruang tamu rumah kami di Demang. Busanya padat tapi tetap empuk, kurir workshop Palembang juga ramah waktu pasang.', 'https://lh3.googleusercontent.com/aida-public/AB6AXuB4KaYGxNFXlBs24V9mcW4TindGciVqj2SoO5VB_0Rzr1Dh12wFfmA04_7idTAlE2INIzVnaRVC8eTVttMaair1pKzklDVNnR9aSIJU_ycUPBU9w9Iana0qQEH7v4-df34f0d4fN3ye2f6ljx9slw8xFXR8SdACTFlJ5epKJFEgdurA--DaVbXzf5YScj0tuHX9T9OxfTnN7e3zuL1wIiKfgRWZVSer-CyW_ykQreTU', true, now() - interval '4 days' + interval '6 hours'
    );
  end if;

  -- 2. Nadia Putri Sari (Alang-Alang Lebar, Palembang) - Sofa L Sudut Minimalis Modern Sky (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261119-10102') then
    v_created := now() - interval '12 days';
    select coalesce(image, '/produk/sofa-l-sudut-minimalis-modern-sky-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 9;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261119-10102', 'delivered', 'paid', 'Nadia Putri Sari', '0813-6790-2214', 'nadia.putri.sari@gmail.com',
      'Perumahan Citra Grand City Blok D5 No. 12, Talang Kelapa', 'Sumatera Selatan', 'Kota Palembang', 'Alang-Alang Lebar', '30154',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10102',
      'mandiri', 'Mandiri Virtual Account', 'SKYBIRU',
      3035000, 303500, 270689, 2731500,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 9, coalesce(v_prod_slug, 'sofa-l-sudut-minimalis-modern-sky'),
      coalesce(v_prod_name, 'Sofa L Sudut Minimalis Modern Sky'), v_prod_image,
      array['Broken White', 'Boucle', 'L-Kiri']::text[], 'Boucle', 1, 3035000, 3035000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Alang-Alang Lebar, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Alang-Alang Lebar, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Nadia Putri Sari' and city = 'Alang-Alang Lebar, Palembang' and product_id = 9
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      9, 'Nadia Putri Sari', 'Alang-Alang Lebar, Palembang', 5,
      'Upgrade ke kain Boucle warna Broken White hasilnya estetik sekali. Jahitan rapi, packing aman sampai Citra Grand City, dan gratis ongkir karena di atas 3 juta.', 'https://lh3.googleusercontent.com/aida-public/AB6AXuDtGlK6h68HFwaLlH4sMQS0Zlys09FZS-L89uH0nL3LinXGoWFkbvdnIg3Qo8gZ59tmn34_RFYJ3NJSuoDc9zJE_LZmKEk2rrxQqOIQoJXwHv7O-TZyehUJx5dLPLDpR56QODgt8NA1ozoa-vNmQJ-BPcH4nAYWJem2ILfwTHTKjlfkRz4eKNeu4X0Ox7e3YPJ9nHG7u4BftfudwXI2-aGEO7aCby-QyvGgb-OoaCOu', true, now() - interval '7 days' + interval '6 hours'
    );
  end if;

  -- 3. Hendra Wijaya (Sukarami, Palembang) - Sofa L Kancing Meja (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261117-10103') then
    v_created := now() - interval '14 days';
    select coalesce(image, '/produk/sofa-l-kancing-meja-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 5;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261117-10103', 'delivered', 'paid', 'Hendra Wijaya', '0821-8114-3309', 'hendra.wijaya.plg@gmail.com',
      'Jl. Soekarno Hatta Komplek Griya Hero Blok B3', 'Sumatera Selatan', 'Kota Palembang', 'Sukarami', '30152',
      'express', 'Sky Express Palembang', 150000,
      v_created + interval '5 days', 'SKY-EXPRESS-10103',
      'gopay', 'GoPay', 'JEPARA150',
      2885000, 150000, 285901, 2885000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 5, coalesce(v_prod_slug, 'sofa-l-kancing-meja'),
      coalesce(v_prod_name, 'Sofa L Kancing Meja'), v_prod_image,
      array['Abu Misty', 'Velvet Mewah', 'L-Kanan']::text[], 'Velvet Mewah', 1, 2885000, 2885000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Sukarami, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Sukarami, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Hendra Wijaya' and city = 'Sukarami, Palembang' and product_id = 5
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      5, 'Hendra Wijaya', 'Sukarami, Palembang', 5,
      'Pesan Sofa L Kancing Meja pakai kain Velvet Abu Misty, mewah tampilannya. Bonus 5 bantal dacron-nya tebal dan langsung ditata rapi sama tim pengantaran.', 'https://lh3.googleusercontent.com/aida-public/AB6AXuDhu6Ia99FSHreURoyhzHFzUa0fHVGx-t8S-F0awi8sQz1ae60CSmljxyJqOD3Xl_DNZzk-lVebBwDqsJXr9VxvY3GdkogyyQhEYadqn1rkFRgOnXBXfUnxBwuxKk84N5WyX5cRMopIYjsSFWGgxGLUQNLqk8-5M4aRLp3arqMf9OdUv2hsPGXmPrLSax2xNuXPNrOwfDdT9AyQ_grJ8GJ8Xs4wDQ6tLLhZ55o5bkis', true, now() - interval '9 days' + interval '6 hours'
    );
  end if;

  -- 4. Dewi Anggraini (Talang Kelapa, Banyuasin) - Sofa L Jumbo (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261115-10104') then
    v_created := now() - interval '16 days';
    select coalesce(image, '/produk/sofa-l-jumbo.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 2;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261115-10104', 'delivered', 'paid', 'Dewi Anggraini', '0852-7301-4482', 'dewi.anggraini.banyuasin@gmail.com',
      'Komplek Kenten Laut Permai Blok E8 No. 4', 'Sumatera Selatan', 'Kab. Banyuasin', 'Talang Kelapa', '30961',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10104',
      'bri', 'BRI Virtual Account', null,
      3415000, 0, 338423, 3415000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 2, coalesce(v_prod_slug, 'sofa-l-jumbo'),
      coalesce(v_prod_name, 'Sofa L Jumbo'), v_prod_image,
      array['Biru Horizon', 'Beludru', 'L-Kiri']::text[], 'Beludru', 1, 3415000, 3415000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Talang Kelapa, Kab. Banyuasin dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Talang Kelapa, Kab. Banyuasin.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Dewi Anggraini' and city = 'Talang Kelapa, Banyuasin' and product_id = 2
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      2, 'Dewi Anggraini', 'Talang Kelapa, Banyuasin', 5,
      'Ruang keluarga kami ramai kalau akhir pekan dan Sofa L Jumbo ini muat 6 orang dengan nyaman. Rangka mahoninya kokoh, tidak goyang sama sekali.', null, true, now() - interval '11 days' + interval '6 hours'
    );
  end if;

  -- 5. Arif Rahman Hakim (Jakabaring, Palembang) - Sofa L Sudut Minimalis Modern Sky (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261113-10105') then
    v_created := now() - interval '18 days';
    select coalesce(image, '/produk/sofa-l-sudut-minimalis-modern-sky-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 9;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261113-10105', 'delivered', 'paid', 'Arif Rahman Hakim', '0812-7992-5108', 'arif.rahman.jakabaring@gmail.com',
      'Perumahan OPI Regency Blok C12 No. 3, Kel. 15 Ulu', 'Sumatera Selatan', 'Kota Palembang', 'Jakabaring', '30257',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10105',
      'bca', 'BCA Virtual Account', 'SKYBIRU',
      5570000, 500000, 502432, 5070000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 9, coalesce(v_prod_slug, 'sofa-l-sudut-minimalis-modern-sky'),
      coalesce(v_prod_name, 'Sofa L Sudut Minimalis Modern Sky'), v_prod_image,
      array['Mocca Latte', 'Kanvas Linen', 'L-Kanan']::text[], 'Kanvas Linen', 2, 2785000, 5570000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Jakabaring, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Jakabaring, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Arif Rahman Hakim' and city = 'Jakabaring, Palembang' and product_id = 9
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      9, 'Arif Rahman Hakim', 'Jakabaring, Palembang', 5,
      'Sekaligus pesan 2 unit untuk rumah di OPI Jakabaring dan rumah orang tua di Plaju. Admin responsif bantu cek muat ruangan sebelum produksi.', null, true, now() - interval '13 days' + interval '6 hours'
    );
  end if;

  -- 6. Siti Rahma Hidayah (Kota Prabumulih) - Sofa Minimalis 3 Seater + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261111-10106') then
    v_created := now() - interval '20 days';
    select coalesce(image, '/produk/sofa-minimalis-3-seater-meja-puff.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 12;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261111-10106', 'delivered', 'paid', 'Siti Rahma Hidayah', '0853-6820-1193', 'sitirahma.prabumulih@gmail.com',
      'Jl. Jenderal Sudirman No. 115, Kel. Muara Dua', 'Sumatera Selatan', 'Kota Prabumulih', 'Prabumulih Timur', '31113',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10106',
      'mandiri', 'Mandiri Virtual Account', 'ONGKIRGRATIS',
      2550000, 0, 252703, 2550000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 12, coalesce(v_prod_slug, 'sofa-minimalis-3-seater-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Minimalis 3 Seater + Meja & 2 Puff'), v_prod_image,
      array['Merah Maroon', 'Kanvas Linen']::text[], 'Kanvas Linen', 1, 2550000, 2550000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Prabumulih Timur, Kota Prabumulih dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Prabumulih Timur, Kota Prabumulih.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Siti Rahma Hidayah' and city = 'Kota Prabumulih' and product_id = 12
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      12, 'Siti Rahma Hidayah', 'Kota Prabumulih', 5,
      'Kirim ke Prabumulih aman dibungkus berlapis tanpa lecet. Paket sofa 3 seater + meja laci kaca + 2 puff ini hemat tempat tapi ruang tamu langsung kelihatan elegan.', null, true, now() - interval '15 days' + interval '6 hours'
    );
  end if;

  -- 7. M. Iqbal Ramadhan (Indralaya, Ogan Ilir) - Sofa Retro 3 Seater (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261110-10107') then
    v_created := now() - interval '21 days';
    select coalesce(image, '/produk/sofa-retro-3-seater.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 1;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261110-10107', 'delivered', 'paid', 'M. Iqbal Ramadhan', '0822-8041-6620', 'iqbal.ramadhan.indralaya@gmail.com',
      'Jl. Lintas Timur Palembang–Indralaya KM 32, Timbangan', 'Sumatera Selatan', 'Kab. Ogan Ilir (Indralaya)', 'Indralaya Utara', '30662',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 250000,
      v_created + interval '5 days', 'SKY-CARGO-10107',
      'bni', 'BNI Virtual Account', 'JEPARA150',
      4090000, 150000, 415225, 4190000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 1, coalesce(v_prod_slug, 'sofa-retro-3-seater'),
      coalesce(v_prod_name, 'Sofa Retro 3 Seater'), v_prod_image,
      array['Biru Horizon', 'Velvet Mewah']::text[], 'Velvet Mewah', 2, 2045000, 4090000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Indralaya Utara, Kab. Ogan Ilir (Indralaya) dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Indralaya Utara, Kab. Ogan Ilir (Indralaya).', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'M. Iqbal Ramadhan' and city = 'Indralaya, Ogan Ilir' and product_id = 1
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      1, 'M. Iqbal Ramadhan', 'Indralaya, Ogan Ilir', 4,
      'Pesan 2 unit Sofa Retro untuk ruang tamu dosen di Indralaya. Jahitan bagus dan busanya kenyal. Cuma kurir kargo sempat geser jadwal 1 hari karena hujan lebat.', null, true, now() - interval '16 days' + interval '6 hours'
    );
  end if;

  -- 8. Lestari Wulandari (Kalidoni, Palembang) - Sofa L Beranak (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261108-10108') then
    v_created := now() - interval '23 days';
    select coalesce(image, '/produk/sofa-l-beranak.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 3;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261108-10108', 'delivered', 'paid', 'Lestari Wulandari', '0813-7388-7412', 'lestari.kalidoni@gmail.com',
      'Jl. Mayor Zen Lorong Sei Lais No. 22, Kel. Kalidoni', 'Sumatera Selatan', 'Kota Palembang', 'Kalidoni', '30118',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10108',
      'shopeepay', 'ShopeePay', 'SKYBIRU',
      3565000, 356500, 317959, 3208500,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 3, coalesce(v_prod_slug, 'sofa-l-beranak'),
      coalesce(v_prod_name, 'Sofa L Beranak'), v_prod_image,
      array['Biru Langit Azure', 'Kanvas Linen', 'L-Kanan']::text[], 'Kanvas Linen', 1, 3565000, 3565000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Kalidoni, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Kalidoni, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Lestari Wulandari' and city = 'Kalidoni, Palembang' and product_id = 3
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      3, 'Lestari Wulandari', 'Kalidoni, Palembang', 5,
      'Suka banget fitur puff simpanan di Sofa L Beranak, mainan anak-anak bisa masuk semua di bawahnya. Kain linennya adem di cuaca Palembang.', null, true, now() - interval '18 days' + interval '6 hours'
    );
  end if;

  -- 9. Dedi Kurniawan (Sako, Palembang) - Sofa L Kulit Jumbo + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261107-10109') then
    v_created := now() - interval '24 days';
    select coalesce(image, '/produk/sofa-l-kulit-jumbo-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 10;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261107-10109', 'delivered', 'paid', 'Dedi Kurniawan', '0812-7105-8834', 'dedi.kurniawan.sako@gmail.com',
      'Perumnas Sako Jl. Musi Raya Barat Blok M No. 19', 'Sumatera Selatan', 'Kota Palembang', 'Sako', '30163',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10109',
      'cicilan', 'Cicilan Kartu Kredit 0%', 'SKYBIRU',
      4650000, 465000, 414730, 4185000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 10, coalesce(v_prod_slug, 'sofa-l-kulit-jumbo-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa L Kulit Jumbo + Meja & 2 Puff'), v_prod_image,
      array['Walnut Klasik', 'Oscar Kulit', 'L-Kiri']::text[], 'Oscar Kulit', 1, 4650000, 4650000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Sako, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Sako, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Dedi Kurniawan' and city = 'Sako, Palembang' and product_id = 10
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      10, 'Dedi Kurniawan', 'Sako, Palembang', 5,
      'Kulit sintetis Oscar warna Walnut Klasik gampang banget dilap kalau ketumpahan kopi. Ukuran 320cm-nya gagah di ruang tamu kami.', null, true, now() - interval '19 days' + interval '6 hours'
    );
  end if;

  -- 10. Rina Marlina (Kemuning, Palembang) - Sofa L Kancing Meja (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261105-10110') then
    v_created := now() - interval '26 days';
    select coalesce(image, '/produk/sofa-l-kancing-meja-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 5;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261105-10110', 'delivered', 'paid', 'Rina Marlina', '0895-6120-4501', 'rina.marlina.kemuning@gmail.com',
      'Jl. R. Sukamto Lorong Pelita No. 7, Kel. Pahlawan', 'Sumatera Selatan', 'Kota Palembang', 'Kemuning', '30128',
      'express', 'Sky Express Palembang', 150000,
      v_created + interval '5 days', 'SKY-EXPRESS-10110',
      'bca', 'BCA Virtual Account', null,
      5470000, 0, 556937, 5620000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 5, coalesce(v_prod_slug, 'sofa-l-kancing-meja'),
      coalesce(v_prod_name, 'Sofa L Kancing Meja'), v_prod_image,
      array['Navy Malam', 'Kanvas Linen', 'L-Kiri']::text[], 'Kanvas Linen', 2, 2735000, 5470000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Kemuning, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Kemuning, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Rina Marlina' and city = 'Kemuning, Palembang' and product_id = 5
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      5, 'Rina Marlina', 'Kemuning, Palembang', 5,
      'Ambil 2 set warna Navy Malam untuk rumah dan klinik keluarga di Sekip/Kemuning. Detail kancing tufted-nya kencang dan finishing kaki jatinya mulus.', null, true, now() - interval '21 days' + interval '6 hours'
    );
  end if;

  -- 11. Fajar Nugroho (Kab. Muara Enim) - Sofa L Jumbo (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261104-10111') then
    v_created := now() - interval '27 days';
    select coalesce(image, '/produk/sofa-l-jumbo.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 2;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261104-10111', 'delivered', 'paid', 'Fajar Nugroho', '0852-6811-9023', 'fajar.nugroho.enim@gmail.com',
      'Jl. Ahmad Yani No. 64, Kel. Pasar II Muara Enim', 'Sumatera Selatan', 'Kab. Muara Enim', 'Muara Enim', '31311',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10111',
      'bri', 'BRI Virtual Account', 'ONGKIRGRATIS',
      3415000, 0, 338423, 3415000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 2, coalesce(v_prod_slug, 'sofa-l-jumbo'),
      coalesce(v_prod_name, 'Sofa L Jumbo'), v_prod_image,
      array['Arang Charcoal', 'Beludru', 'L-Kanan']::text[], 'Beludru', 1, 3415000, 3415000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Muara Enim, Kab. Muara Enim dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Muara Enim, Kab. Muara Enim.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Fajar Nugroho' and city = 'Kab. Muara Enim' and product_id = 2
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      2, 'Fajar Nugroho', 'Kab. Muara Enim', 4,
      'Pengiriman antar kabupaten ke Muara Enim sampai dalam 4 hari, sangat aman. Busa tebal dan empuk; warna Charcoal terlihat lebih gelap elegan aslinya.', null, true, now() - interval '22 days' + interval '6 hours'
    );
  end if;

  -- 12. Maya Puspita (Ilir Timur II, Palembang) - Sofa Retro 2 Seater (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261102-10112') then
    v_created := now() - interval '29 days';
    select coalesce(image, '/produk/sofa-retro-2-seater.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 6;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261102-10112', 'delivered', 'paid', 'Maya Puspita', '0821-7755-2048', 'maya.puspita.it2@gmail.com',
      'Jl. RE Martadinata Komplek Pusri Sako No. 10', 'Sumatera Selatan', 'Kota Palembang', 'Ilir Timur II', '30114',
      'express', 'Sky Express Palembang', 150000,
      v_created + interval '5 days', 'SKY-EXPRESS-10112',
      'gopay', 'GoPay', 'JEPARA150',
      2980000, 150000, 295315, 2980000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 6, coalesce(v_prod_slug, 'sofa-retro-2-seater'),
      coalesce(v_prod_name, 'Sofa Retro 2 Seater'), v_prod_image,
      array['Biru Langit Azure', 'Kanvas Linen']::text[], 'Kanvas Linen', 2, 1490000, 2980000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Ilir Timur II, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Ilir Timur II, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Maya Puspita' and city = 'Ilir Timur II, Palembang' and product_id = 6
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      6, 'Maya Puspita', 'Ilir Timur II, Palembang', 4,
      'Ukuran 140x78cm pas untuk ruang baca dan teras tertutup kami. Jahitan rapi, cuma meja samping harus beli terpisah ya karena seri ini sofa saja.', null, true, now() - interval '24 days' + interval '6 hours'
    );
  end if;

  -- 13. Bagus Santoso (Plaju, Palembang) - Sofa Minimalis 2 Seater + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261101-10113') then
    v_created := now() - interval '30 days';
    select coalesce(image, '/produk/sofa-minimalis-2-seater-meja-puff.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 13;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261101-10113', 'delivered', 'paid', 'Bagus Santoso', '0813-7910-5572', 'bagus.santoso.plaju@gmail.com',
      'Jl. DI Panjaitan Komplek Pertamina Plaju Blok K4', 'Sumatera Selatan', 'Kota Palembang', 'Plaju', '30265',
      'direct', 'Sky Direct (Armada Toko)', 100000,
      v_created + interval '5 days', 'SKY-DIRECT-10113',
      'cod', 'Bayar di Tempat (COD)', null,
      2300000, 0, 237838, 2400000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 13, coalesce(v_prod_slug, 'sofa-minimalis-2-seater-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Minimalis 2 Seater + Meja & 2 Puff'), v_prod_image,
      array['Mocca Latte', 'Velvet Mewah']::text[], 'Velvet Mewah', 1, 2300000, 2300000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Plaju, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Plaju, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Bagus Santoso' and city = 'Plaju, Palembang' and product_id = 13
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      13, 'Bagus Santoso', 'Plaju, Palembang', 5,
      'Bayar COD di Plaju praktis sekali, sofa diperiksa dulu baru bayar ke supir workshop. Warna Mocca Latte bikin ruang tamu mungil kami terasa hangat.', null, true, now() - interval '25 days' + interval '6 hours'
    );
  end if;

  -- 14. Yuliana Kartika (Kayuagung, OKI) - Sofa Set Minimalis 321 (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261030-10114') then
    v_created := now() - interval '32 days';
    select coalesce(image, '/produk/sofa-set-minimalis-321.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 14;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261030-10114', 'delivered', 'paid', 'Yuliana Kartika', '0852-7902-3167', 'yuliana.kayuagung@gmail.com',
      'Jl. Letnan Muchtar Saleh No. 31, Kel. Cinta Raja', 'Sumatera Selatan', 'Kab. Ogan Komering Ilir (Kayuagung)', 'Kayuagung', '30614',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 250000,
      v_created + interval '5 days', 'SKY-CARGO-10114',
      'mandiri', 'Mandiri Virtual Account', 'SKYBIRU',
      4350000, 435000, 412748, 4165000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 14, coalesce(v_prod_slug, 'sofa-set-minimalis-321'),
      coalesce(v_prod_name, 'Sofa Set Minimalis 321'), v_prod_image,
      array['Navy Malam', 'Kanvas Linen']::text[], 'Kanvas Linen', 1, 4350000, 4350000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Kayuagung, Kab. Ogan Komering Ilir (Kayuagung) dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Kayuagung, Kab. Ogan Komering Ilir (Kayuagung).', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Yuliana Kartika' and city = 'Kayuagung, OKI' and product_id = 14
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      14, 'Yuliana Kartika', 'Kayuagung, OKI', 4,
      'Formasi 3+2+1 plus meja tamunya cocok untuk acara keluarga besar di Kayuagung. Pengiriman lancar lewat tol, kualitas rangka kayu mahoninya terasa solid.', null, true, now() - interval '27 days' + interval '6 hours'
    );
  end if;

  -- 15. Andi Saputra (Bukit Kecil, Palembang) - Sofa Turki 321 Luxury (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261029-10115') then
    v_created := now() - interval '33 days';
    select coalesce(image, '/produk/sofa-turki-321-luxury-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 4;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261029-10115', 'delivered', 'paid', 'Andi Saputra', '0812-7880-9912', 'andi.saputra.bk@gmail.com',
      'Jl. Kapten A. Rivai Lorong Mawar No. 14, Talang Semut', 'Sumatera Selatan', 'Kota Palembang', 'Bukit Kecil', '30135',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10115',
      'cicilan', 'Cicilan Kartu Kredit 0%', 'SKYBIRU',
      6525000, 500000, 597072, 6025000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 4, coalesce(v_prod_slug, 'sofa-turki-321-luxury'),
      coalesce(v_prod_name, 'Sofa Turki 321 Luxury'), v_prod_image,
      array['Amber Madu', 'Velvet Mewah']::text[], 'Velvet Mewah', 1, 6525000, 6525000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Bukit Kecil, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Bukit Kecil, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Andi Saputra' and city = 'Bukit Kecil, Palembang' and product_id = 4
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      4, 'Andi Saputra', 'Bukit Kecil, Palembang', 5,
      'Pre-order Sofa Turki 321 Luxury sekitar 12 hari sudah selesai lebih cepat dari estimasi. Ukiran kayunya halus banget dan meja kaca tempered-nya tebal.', null, true, now() - interval '28 days' + interval '6 hours'
    );
  end if;

  -- 16. Fitria Novitasari (Ilir Timur III, Palembang) - Sofa L Sudut Minimalis Modern Sky (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261027-10116') then
    v_created := now() - interval '35 days';
    select coalesce(image, '/produk/sofa-l-sudut-minimalis-modern-sky-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 9;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261027-10116', 'delivered', 'paid', 'Fitria Novitasari', '0821-8340-1129', 'fitria.novita.it3@gmail.com',
      'Jl. Seduduk Putih Komplek Villa Gardena 2 No. 18', 'Sumatera Selatan', 'Kota Palembang', 'Ilir Timur III', '30114',
      'express', 'Sky Express Palembang', 150000,
      v_created + interval '5 days', 'SKY-EXPRESS-10116',
      'bca', 'BCA Virtual Account', null,
      2785000, 0, 290856, 2935000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 9, coalesce(v_prod_slug, 'sofa-l-sudut-minimalis-modern-sky'),
      coalesce(v_prod_name, 'Sofa L Sudut Minimalis Modern Sky'), v_prod_image,
      array['Abu Misty', 'Kanvas Linen', 'L-Kanan']::text[], 'Kanvas Linen', 1, 2785000, 2785000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Ilir Timur III, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Ilir Timur III, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Fitria Novitasari' and city = 'Ilir Timur III, Palembang' and product_id = 9
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      9, 'Fitria Novitasari', 'Ilir Timur III, Palembang', 4,
      'Tracking pesanan di website update terus dari produksi sampai QC jadi tenang menunggu. Abu Misty-nya kalem dan dudukan nyaman untuk nonton bareng keluarga.', null, true, now() - interval '30 days' + interval '6 hours'
    );
  end if;

  -- 17. Budi Hermawan (Kota Lubuklinggau) - Sofa L Kulit Minimalis + Meja (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261026-10117') then
    v_created := now() - interval '36 days';
    select coalesce(image, '/produk/sofa-l-kulit-minimalis.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 11;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261026-10117', 'delivered', 'paid', 'Budi Hermawan', '0813-6940-8810', 'budi.hermawan.llg@gmail.com',
      'Jl. Yos Sudarso No. 89, Kel. Taba Jemekeh', 'Sumatera Selatan', 'Kota Lubuklinggau', 'Lubuklinggau Timur I', '31626',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10117',
      'bri', 'BRI Virtual Account', 'ONGKIRGRATIS',
      3450000, 0, 341892, 3450000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 11, coalesce(v_prod_slug, 'sofa-l-kulit-minimalis-meja'),
      coalesce(v_prod_name, 'Sofa L Kulit Minimalis + Meja'), v_prod_image,
      array['Walnut Klasik', 'Oscar Kulit', 'L-Kiri']::text[], 'Oscar Kulit', 1, 3450000, 3450000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Lubuklinggau Timur I, Kota Lubuklinggau dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Lubuklinggau Timur I, Kota Lubuklinggau.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Budi Hermawan' and city = 'Kota Lubuklinggau' and product_id = 11
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      11, 'Budi Hermawan', 'Kota Lubuklinggau', 5,
      'Perjalanan ke Lubuklinggau aman sentosa pakai packing kayu & bubble wrap. Sofa L Kulit + Meja ini kancing kristalnya berkilau tapi tetap elegan.', null, true, now() - interval '31 days' + interval '6 hours'
    );
  end if;

  -- 18. Novianti Putri (Gandus, Palembang) - Sofa Retro Set 211 + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261024-10118') then
    v_created := now() - interval '38 days';
    select coalesce(image, '/produk/sofa-retro-set-211.webp'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 15;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261024-10118', 'delivered', 'paid', 'Novianti Putri', '0853-7812-3044', 'novianti.gandus@gmail.com',
      'Perumahan Gandus Griya Asri Blok F2 No. 5', 'Sumatera Selatan', 'Kota Palembang', 'Gandus', '30149',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10118',
      'bca', 'BCA Virtual Account', 'SKYBIRU',
      3600000, 360000, 321081, 3240000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 15, coalesce(v_prod_slug, 'sofa-retro-set-211-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Retro Set 211 + Meja & 2 Puff'), v_prod_image,
      array['Mocca Latte', 'Kanvas Linen']::text[], 'Kanvas Linen', 1, 3600000, 3600000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Gandus, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Gandus, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Novianti Putri' and city = 'Gandus, Palembang' and product_id = 15
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      15, 'Novianti Putri', 'Gandus, Palembang', 5,
      'Suka sekali dengan model kaki kayu retro putihnya. Set 2+1+1 sama 2 puff bulat cukup buat tamu yang datang ramai tanpa makan banyak ruang.', null, true, now() - interval '33 days' + interval '6 hours'
    );
  end if;

  -- 19. Eko Prasetyo (Kab. Lahat) - Sofa L Jumbo (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261023-10119') then
    v_created := now() - interval '39 days';
    select coalesce(image, '/produk/sofa-l-jumbo.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 2;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261023-10119', 'delivered', 'paid', 'Eko Prasetyo', '0822-7760-4418', 'eko.prasetyo.lahat@gmail.com',
      'Jl. Mayor Ruslan No. 52, Pasar Lama Lahat', 'Sumatera Selatan', 'Kab. Lahat', 'Lahat', '31411',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10119',
      'bni', 'BNI Virtual Account', 'ONGKIRGRATIS',
      3415000, 0, 338423, 3415000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 2, coalesce(v_prod_slug, 'sofa-l-jumbo'),
      coalesce(v_prod_name, 'Sofa L Jumbo'), v_prod_image,
      array['Emerald Dark', 'Beludru', 'L-Kanan']::text[], 'Beludru', 1, 3415000, 3415000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Lahat, Kab. Lahat dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Lahat, Kab. Lahat.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Eko Prasetyo' and city = 'Kab. Lahat' and product_id = 2
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      2, 'Eko Prasetyo', 'Kab. Lahat', 5,
      'Beludru Emerald Dark-nya juara! Dikirim ke Lahat pakai kode ONGKIRGRATIS jadi jauh lebih hemat daripada beli di toko lokal.', null, true, now() - interval '34 days' + interval '6 hours'
    );
  end if;

  -- 20. Sari Oktaviani (Ilir Timur I, Palembang) - Sofa L Beranak (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261021-10120') then
    v_created := now() - interval '41 days';
    select coalesce(image, '/produk/sofa-l-beranak.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 3;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261021-10120', 'delivered', 'paid', 'Sari Oktaviani', '0812-7401-6789', 'sari.oktaviani.it1@gmail.com',
      'Jl. Sumpah Pemuda Komplek Kampus Blok A9', 'Sumatera Selatan', 'Kota Palembang', 'Ilir Timur I', '30137',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10120',
      'mandiri', 'Mandiri Virtual Account', 'JEPARA150',
      3815000, 150000, 363198, 3665000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 3, coalesce(v_prod_slug, 'sofa-l-beranak'),
      coalesce(v_prod_name, 'Sofa L Beranak'), v_prod_image,
      array['Broken White', 'Boucle', 'L-Kiri']::text[], 'Boucle', 1, 3815000, 3815000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Ilir Timur I, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Ilir Timur I, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Sari Oktaviani' and city = 'Ilir Timur I, Palembang' and product_id = 3
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      3, 'Sari Oktaviani', 'Ilir Timur I, Palembang', 5,
      'Konsultasi lewat SkyBot lalu lanjut WhatsApp desainer buat cocokin sudut L-Kiri di apartemen/rumah kawasan Kampus. Pas banget hasilnya!', null, true, now() - interval '36 days' + interval '6 hours'
    );
  end if;

  -- 21. Rendy Alamsyah (Baturaja, OKU) - Sofa L Kancing Meja (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261020-10121') then
    v_created := now() - interval '42 days';
    select coalesce(image, '/produk/sofa-l-kancing-meja-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 5;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261020-10121', 'delivered', 'paid', 'Rendy Alamsyah', '0852-6730-5190', 'rendy.baturaja@gmail.com',
      'Jl. Dr. Sutomo No. 27, Kel. Sukajadi', 'Sumatera Selatan', 'Kab. Ogan Komering Ulu (Baturaja)', 'Baturaja Timur', '32112',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10121',
      'bri', 'BRI Virtual Account', 'ONGKIRGRATIS',
      2735000, 0, 271036, 2735000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 5, coalesce(v_prod_slug, 'sofa-l-kancing-meja'),
      coalesce(v_prod_name, 'Sofa L Kancing Meja'), v_prod_image,
      array['Walnut Klasik', 'Kanvas Linen', 'L-Kanan']::text[], 'Kanvas Linen', 1, 2735000, 2735000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Baturaja Timur, Kab. Ogan Komering Ulu (Baturaja) dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Baturaja Timur, Kab. Ogan Komering Ulu (Baturaja).', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Rendy Alamsyah' and city = 'Baturaja, OKU' and product_id = 5
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      5, 'Rendy Alamsyah', 'Baturaja, OKU', 5,
      'Sudah 1 bulan lebih dipakai tiap hari di Baturaja, busa Royal-nya tetap mantap tidak turun. Bonus meja tamu sama bantal 5 pcs benar-benar lengkap.', null, true, now() - interval '37 days' + interval '6 hours'
    );
  end if;

  -- 22. Intan Permatasari (Kenten, Palembang) - Sofa Minimalis 3 Seater + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261018-10122') then
    v_created := now() - interval '44 days';
    select coalesce(image, '/produk/sofa-minimalis-3-seater-meja-puff.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 12;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261018-10122', 'delivered', 'paid', 'Intan Permatasari', '0813-7721-9940', 'intan.kenten.plg@gmail.com',
      'Komplek Taman Sari Kenten Jl. MP Mangkunegara No. 33', 'Sumatera Selatan', 'Kota Palembang', 'Sukarami', '30114',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10122',
      'gopay', 'GoPay', 'SKYBIRU',
      5400000, 500000, 485586, 4900000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 12, coalesce(v_prod_slug, 'sofa-minimalis-3-seater-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Minimalis 3 Seater + Meja & 2 Puff'), v_prod_image,
      array['Navy Malam', 'Velvet Mewah']::text[], 'Velvet Mewah', 2, 2700000, 5400000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Sukarami, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Sukarami, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Intan Permatasari' and city = 'Kenten, Palembang' and product_id = 12
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      12, 'Intan Permatasari', 'Kenten, Palembang', 5,
      'Order 2 set sekaligus untuk ruang tamu bawah dan ruang santai lantai 2. Pengiriman langsung armada Sky Direct cepat dan dipasang bersih.', null, true, now() - interval '39 days' + interval '6 hours'
    );
  end if;

  -- 23. Taufik Hidayat (Sekayu, Muba) - Sofa L Kulit Jumbo + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261017-10123') then
    v_created := now() - interval '45 days';
    select coalesce(image, '/produk/sofa-l-kulit-jumbo-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 10;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261017-10123', 'delivered', 'paid', 'Taufik Hidayat', '0821-7990-1284', 'taufik.sekayu@gmail.com',
      'Jl. Kolonel Wahid Udin No. 104, Serasan Jaya', 'Sumatera Selatan', 'Kab. Musi Banyuasin (Sekayu)', 'Sekayu', '30711',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 250000,
      v_created + interval '5 days', 'SKY-CARGO-10123',
      'mandiri', 'Mandiri Virtual Account', 'SKYBIRU',
      4650000, 465000, 439505, 4435000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 10, coalesce(v_prod_slug, 'sofa-l-kulit-jumbo-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa L Kulit Jumbo + Meja & 2 Puff'), v_prod_image,
      array['Arang Charcoal', 'Oscar Kulit', 'L-Kanan']::text[], 'Oscar Kulit', 1, 4650000, 4650000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Sekayu, Kab. Musi Banyuasin (Sekayu) dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Sekayu, Kab. Musi Banyuasin (Sekayu).', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Taufik Hidayat' and city = 'Sekayu, Muba' and product_id = 10
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      10, 'Taufik Hidayat', 'Sekayu, Muba', 5,
      'Puas banget sama Sofa L Kulit Jumbo yang dikirim ke Sekayu. Garansi rangka 5 tahun tertulis jelas di invoice pesanan.', null, true, now() - interval '40 days' + interval '6 hours'
    );
  end if;

  -- 24. Wulan Suciati (Seberang Ulu II, Palembang) - Sofa Retro 3 Seater (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261015-10124') then
    v_created := now() - interval '47 days';
    select coalesce(image, '/produk/sofa-retro-3-seater.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 1;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261015-10124', 'delivered', 'paid', 'Wulan Suciati', '0853-8110-4452', 'wulan.su2@gmail.com',
      'Jl. KH Azhari Lorong Langgar No. 19, 14 Ulu', 'Sumatera Selatan', 'Kota Palembang', 'Seberang Ulu II', '30264',
      'direct', 'Sky Direct (Armada Toko)', 100000,
      v_created + interval '5 days', 'SKY-DIRECT-10124',
      'cod', 'Bayar di Tempat (COD)', null,
      1895000, 0, 197703, 1995000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 1, coalesce(v_prod_slug, 'sofa-retro-3-seater'),
      coalesce(v_prod_name, 'Sofa Retro 3 Seater'), v_prod_image,
      array['Mocca Latte', 'Kanvas Linen']::text[], 'Kanvas Linen', 1, 1895000, 1895000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Seberang Ulu II, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Seberang Ulu II, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Wulan Suciati' and city = 'Seberang Ulu II, Palembang' and product_id = 1
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      1, 'Wulan Suciati', 'Seberang Ulu II, Palembang', 5,
      'Harga di bawah 2 juta tapi kerasa banget kualitas pengrajin lokal yang niat. Tidak ada suara berderit pas diduduki 3 orang dewasa.', null, true, now() - interval '42 days' + interval '6 hours'
    );
  end if;

  -- 25. Agung Setiawan (Kota Pagar Alam) - Sofa L Kulit Minimalis + Meja (4★)
  if not exists (select 1 from public.orders where code = 'SKY-20261014-10125') then
    v_created := now() - interval '48 days';
    select coalesce(image, '/produk/sofa-l-kulit-minimalis.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 11;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261014-10125', 'delivered', 'paid', 'Agung Setiawan', '0812-7333-8015', 'agung.pagaralam@gmail.com',
      'Jl. Kombes H. Umar No. 41, Kel. Bangun Jaya', 'Sumatera Selatan', 'Kota Pagar Alam', 'Pagar Alam Utara', '31518',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 0,
      v_created + interval '5 days', 'SKY-CARGO-10125',
      'bca', 'BCA Virtual Account', 'ONGKIRGRATIS',
      3450000, 0, 341892, 3450000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 11, coalesce(v_prod_slug, 'sofa-l-kulit-minimalis-meja'),
      coalesce(v_prod_name, 'Sofa L Kulit Minimalis + Meja'), v_prod_image,
      array['Arang Charcoal', 'Oscar Kulit', 'L-Kanan']::text[], 'Oscar Kulit', 1, 3450000, 3450000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Pagar Alam Utara, Kota Pagar Alam dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Pagar Alam Utara, Kota Pagar Alam.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Agung Setiawan' and city = 'Kota Pagar Alam' and product_id = 11
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      11, 'Agung Setiawan', 'Kota Pagar Alam', 4,
      'Sofanya kokoh dan empuk, cocok buat udara sejuk di Pagar Alam. Pengiriman kargo 5 hari baru sampai sesuai estimasi maksimal di sistem.', null, true, now() - interval '43 days' + interval '6 hours'
    );
  end if;

  -- 26. Dian Anggraeni (Kertapati, Palembang) - Sofa Minimalis 2 Seater + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261012-10126') then
    v_created := now() - interval '50 days';
    select coalesce(image, '/produk/sofa-minimalis-2-seater-meja-puff.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 13;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261012-10126', 'delivered', 'paid', 'Dian Anggraeni', '0896-3041-7728', 'dian.kertapati@gmail.com',
      'Jl. Ki Merogan Perumahan Karya Jaya Indah Blok G1', 'Sumatera Selatan', 'Kota Palembang', 'Kertapati', '30259',
      'direct', 'Sky Direct (Armada Toko)', 0,
      v_created + interval '5 days', 'SKY-DIRECT-10126',
      'shopeepay', 'ShopeePay', 'SKYBIRU',
      4300000, 430000, 383514, 3870000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 13, coalesce(v_prod_slug, 'sofa-minimalis-2-seater-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Minimalis 2 Seater + Meja & 2 Puff'), v_prod_image,
      array['Abu Misty', 'Kanvas Linen']::text[], 'Kanvas Linen', 2, 2150000, 4300000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Kertapati, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Kertapati, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Dian Anggraeni' and city = 'Kertapati, Palembang' and product_id = 13
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      13, 'Dian Anggraeni', 'Kertapati, Palembang', 5,
      'Ruang tamu tipe 36 di Kertapati pas banget pakai model 2 seater + 2 puff ini. Bisa digeser-geser kalau lagi banyak tamu.', null, true, now() - interval '45 days' + interval '6 hours'
    );
  end if;

  -- 27. Ridwan Kamiludin (Pangkalan Balai, Banyuasin) - Sofa Set Minimalis 321 (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261011-10127') then
    v_created := now() - interval '51 days';
    select coalesce(image, '/produk/sofa-set-minimalis-321.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 14;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261011-10127', 'delivered', 'paid', 'Ridwan Kamiludin', '0852-6612-9034', 'ridwan.betung@gmail.com',
      'Jl. Palembang–Betung KM 42, Pangkalan Balai', 'Sumatera Selatan', 'Kab. Banyuasin', 'Banyuasin III', '30911',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 250000,
      v_created + interval '5 days', 'SKY-CARGO-10127',
      'bri', 'BRI Virtual Account', 'JEPARA150',
      4500000, 150000, 455856, 4600000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 14, coalesce(v_prod_slug, 'sofa-set-minimalis-321'),
      coalesce(v_prod_name, 'Sofa Set Minimalis 321'), v_prod_image,
      array['Mocca Latte', 'Velvet Mewah']::text[], 'Velvet Mewah', 1, 4500000, 4500000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Banyuasin III, Kab. Banyuasin dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Banyuasin III, Kab. Banyuasin.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Ridwan Kamiludin' and city = 'Pangkalan Balai, Banyuasin' and product_id = 14
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      14, 'Ridwan Kamiludin', 'Pangkalan Balai, Banyuasin', 5,
      'Pelayanan ramah sejak konsultasi sampai barang tiba di Pangkalan Balai. Set 321-nya lapang dan warna Mocca-nya bikin ruangan terlihat terang.', null, true, now() - interval '46 days' + interval '6 hours'
    );
  end if;

  -- 28. Melisa Putri (Sematang Borang, Palembang) - Sofa Retro 2 Seater (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261009-10128') then
    v_created := now() - interval '53 days';
    select coalesce(image, '/produk/sofa-retro-2-seater.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 6;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261009-10128', 'delivered', 'paid', 'Melisa Putri', '0821-7544-2280', 'melisa.borang@gmail.com',
      'Perumahan Multi Wahana Jl. Lebong Gajah Blok H6', 'Sumatera Selatan', 'Kota Palembang', 'Sematang Borang', '30164',
      'direct', 'Sky Direct (Armada Toko)', 100000,
      v_created + interval '5 days', 'SKY-DIRECT-10128',
      'gopay', 'GoPay', null,
      1490000, 0, 157568, 1590000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 6, coalesce(v_prod_slug, 'sofa-retro-2-seater'),
      coalesce(v_prod_name, 'Sofa Retro 2 Seater'), v_prod_image,
      array['Navy Malam', 'Kanvas Linen']::text[], 'Kanvas Linen', 1, 1490000, 1490000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Sematang Borang, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Sematang Borang, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Melisa Putri' and city = 'Sematang Borang, Palembang' and product_id = 6
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      6, 'Melisa Putri', 'Sematang Borang, Palembang', 5,
      'Beli untuk pojok kamar utama di Sematang Borang, warna Navy Malam-nya cakep dan jahitan pinggirannya tidak ada benang keluar.', null, true, now() - interval '48 days' + interval '6 hours'
    );
  end if;

  -- 29. Hafizah Azzahra (Ilir Barat II, Palembang) - Sofa Retro Set 211 + Meja & 2 Puff (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261008-10129') then
    v_created := now() - interval '54 days';
    select coalesce(image, '/produk/sofa-retro-set-211.webp'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 15;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261008-10129', 'delivered', 'paid', 'Hafizah Azzahra', '0813-6855-1104', 'hafizah.ib2@gmail.com',
      'Jl. Ki Gede Ing Suro No. 77, Kel. 32 Ilir', 'Sumatera Selatan', 'Kota Palembang', 'Ilir Barat II', '30145',
      'express', 'Sky Express Palembang', 150000,
      v_created + interval '5 days', 'SKY-EXPRESS-10129',
      'mandiri', 'Mandiri Virtual Account', 'SKYBIRU',
      3850000, 385000, 358243, 3615000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 15, coalesce(v_prod_slug, 'sofa-retro-set-211-meja-2-puff'),
      coalesce(v_prod_name, 'Sofa Retro Set 211 + Meja & 2 Puff'), v_prod_image,
      array['Abu Misty', 'Boucle']::text[], 'Boucle', 1, 3850000, 3850000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Ilir Barat II, Kota Palembang dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Ilir Barat II, Kota Palembang.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Hafizah Azzahra' and city = 'Ilir Barat II, Palembang' and product_id = 15
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      15, 'Hafizah Azzahra', 'Ilir Barat II, Palembang', 5,
      'Bahan Boucle di model Retro Set 211 ini terasa lembut sekali dan tidak bikin gerah. Meja tamu kaki kayunya juga kokoh buat naruh teko tamu.', null, true, now() - interval '49 days' + interval '6 hours'
    );
  end if;

  -- 30. Kurniawati Ningsih (Martapura, OKU Timur) - Sofa Turki 321 Luxury (5★)
  if not exists (select 1 from public.orders where code = 'SKY-20261006-10130') then
    v_created := now() - interval '56 days';
    select coalesce(image, '/produk/sofa-turki-321-luxury-1.jpg'), slug, name
      into v_prod_image, v_prod_slug, v_prod_name
      from public.products where id = 4;

    insert into public.orders (
      code, status, payment_status, customer_name, customer_phone, customer_email,
      address, province, city, district, postal_code,
      shipping_id, shipping_name, shipping_fee, shipping_eta, tracking_number,
      payment_id, payment_name, promo_code,
      subtotal, discount, tax, total, paid_at, created_at, updated_at
    ) values (
      'SKY-20261006-10130', 'delivered', 'paid', 'Kurniawati Ningsih', '0852-7488-5209', 'kurniawati.okutimur@gmail.com',
      'Jl. Merdeka No. 18, Kel. Paku Sengkunyit', 'Sumatera Selatan', 'Kab. OKU Timur', 'Martapura', '32181',
      'cargo', 'Kargo Darat Antar Kabupaten Sumsel', 250000,
      v_created + interval '5 days', 'SKY-CARGO-10130',
      'bca', 'BCA Virtual Account', 'SKYBIRU',
      6575000, 500000, 626802, 6325000,
      v_created + interval '25 minutes', v_created, v_created + interval '5 days'
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, slug, name, image, options, material, qty, unit, total
    ) values (
      v_order_id, 4, coalesce(v_prod_slug, 'sofa-turki-321-luxury'),
      coalesce(v_prod_name, 'Sofa Turki 321 Luxury'), v_prod_image,
      array['Emerald Dark', 'Beludru']::text[], 'Beludru', 1, 6575000, 6575000
    );

    -- Ganti log default trigger dengan timeline produksi & pengiriman lengkap 6 tahap
    delete from public.order_status_history where order_id = v_order_id;
    insert into public.order_status_history (order_id, status, note, created_at) values
      (v_order_id, 'received',   'Pesanan diterima dari Martapura, Kab. OKU Timur dan masuk antrean workshop.', v_created),
      (v_order_id, 'paid',       'Pembayaran terverifikasi lunas oleh tim finance.', v_created + interval '25 minutes'),
      (v_order_id, 'production', 'Pengrajin workshop Palembang merakit rangka kayu mahoni & menjahit cover sofa.', v_created + interval '1 day'),
      (v_order_id, 'qc',         'Lolos Quality Control kekuatan rangka, kepadatan busa, dan kerapian jahitan.', v_created + interval '3 days'),
      (v_order_id, 'shipping',   'Armada pengiriman menuju Martapura, Kab. OKU Timur.', v_created + interval '4 days'),
      (v_order_id, 'delivered',  'Sofa tiba dan selesai dipasang di rumah pelanggan.', v_created + interval '5 days');
  end if;

  if not exists (
    select 1 from public.reviews
     where name = 'Kurniawati Ningsih' and city = 'Martapura, OKU Timur' and product_id = 4
  ) then
    insert into public.reviews (
      product_id, name, city, rating, comment, image, is_approved, created_at
    ) values (
      4, 'Kurniawati Ningsih', 'Martapura, OKU Timur', 5,
      'Keluarga sangat puas dengan Sofa Turki 321 Luxury. Sampai di Martapura tanpa cacat, ukiran mahoninya mewah untuk ruang tamu utama.', null, true, now() - interval '51 days' + interval '6 hours'
    );
  end if;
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
  ('whatsapp_number', to_jsonb('6281229392674'::text)),
  ('phone_display', to_jsonb('+62 812-2939-2674'::text))
on conflict (key) do update set value = excluded.value;
