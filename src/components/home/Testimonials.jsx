import { useMemo, useState } from "react";
import { motion } from "framer-motion";
import { useStoreData } from "../../contexts/StoreDataContext";
import Icon from "../ui/Icon";
import { Reveal } from "../ui/Reveal";
import RatingStars from "../product/RatingStars";

const DEFAULT_VISIBLE = 6;

const FILTERS = [
  { id: "all", label: "Semua Wilayah" },
  { id: "palembang", label: "Kota Palembang" },
  { id: "sumsel", label: "Luar Palembang (Sumsel)" },
  { id: "star5", label: "Bintang 5" },
  { id: "star4", label: "Bintang 4" },
];

export default function Testimonials() {
  const { reviews, ratingStats } = useStoreData();
  const [regionFilter, setRegionFilter] = useState("all");
  const [expanded, setExpanded] = useState(false);

  const counts = useMemo(() => {
    const palembang = reviews.filter((r) => r.region === "palembang").length;
    const sumsel = reviews.filter((r) => r.region !== "palembang").length;
    const star5 = reviews.filter((r) => Number(r.rating) === 5).length;
    const star4 = reviews.filter((r) => Number(r.rating) === 4).length;
    return { all: reviews.length, palembang, sumsel, star5, star4 };
  }, [reviews]);

  const filtered = useMemo(() => {
    switch (regionFilter) {
      case "palembang":
        return reviews.filter((r) => r.region === "palembang");
      case "sumsel":
        return reviews.filter((r) => r.region !== "palembang");
      case "star5":
        return reviews.filter((r) => Number(r.rating) === 5);
      case "star4":
        return reviews.filter((r) => Number(r.rating) === 4);
      default:
        return reviews;
    }
  }, [reviews, regionFilter]);

  const visible = expanded ? filtered : filtered.slice(0, DEFAULT_VISIBLE);

  const handleFilterChange = (id) => {
    setRegionFilter(id);
    setExpanded(false);
  };

  return (
    <section className="py-16 lg:py-24">
      <div className="container-page">
        <Reveal className="mb-8 flex flex-col justify-between gap-4 md:flex-row md:items-end">
          <div>
            <span className="eyebrow">Kata Pelanggan</span>
            <h2 className="mt-2 font-headline-lg text-headline-lg text-balance text-on-background sm:text-4xl">
              Dipercaya Keluarga di Sumatera Selatan
            </h2>
            <p className="mt-2 max-w-2xl text-body-md text-on-surface-variant">
              Testimoni langsung dari pembeli terverifikasi di Kota Palembang dan kabupaten/kota sekitar Sumatera Selatan.
            </p>
          </div>
          <div className="flex items-center gap-3 self-start rounded-2xl border border-outline-variant/40 bg-surface-container-lowest px-5 py-3 shadow-soft md:self-auto">
            <span className="font-headline-lg text-4xl font-semibold text-primary">
              {ratingStats.average.toFixed(1)}
            </span>
            <div>
              <RatingStars rating={ratingStats.average} />
              <p className="text-[11px] text-outline">
                dari {ratingStats.total} ulasan terverifikasi
              </p>
            </div>
          </div>
        </Reveal>

        <div className="no-scrollbar mb-8 flex gap-2 overflow-x-auto pb-1" role="tablist" aria-label="Filter ulasan wilayah">
          {FILTERS.map((f) => {
            const count = counts[f.id] ?? 0;
            const active = regionFilter === f.id;
            return (
              <button
                key={f.id}
                type="button"
                role="tab"
                aria-selected={active}
                onClick={() => handleFilterChange(f.id)}
                className={`shrink-0 rounded-full px-4 py-2 text-label-md font-label-md transition-all ${
                  active
                    ? "bg-primary-container text-on-primary shadow-glow"
                    : "border border-outline-variant/60 bg-surface-container-lowest text-on-surface-variant hover:border-primary-container hover:text-primary"
                }`}
              >
                {f.label} ({count})
              </button>
            );
          })}
        </div>

        <div className="grid gap-5 md:grid-cols-2 lg:grid-cols-3">
          {visible.map((r, idx) => (
            <motion.figure
              key={r.id ?? `${r.name}-${idx}`}
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.35, delay: Math.min(idx, 5) * 0.04 }}
              whileHover={{ y: -6 }}
              className="relative flex h-full flex-col gap-3.5 overflow-hidden rounded-2xl border border-outline-variant/40 bg-surface-container-lowest p-6 shadow-soft"
            >
              <Icon name="format_quote" fill className="absolute -right-1 -top-2 text-8xl text-surface-container-high" />
              <div className="relative flex items-center justify-between gap-2">
                <RatingStars rating={r.rating} />
                {r.productName && (
                  <span className="max-w-[65%] truncate rounded-full bg-surface-container px-2.5 py-0.5 text-[10px] font-medium text-on-surface-variant">
                    {r.productName}
                  </span>
                )}
              </div>
              <blockquote className="relative flex-1 text-body-md text-on-surface-variant">&ldquo;{r.comment}&rdquo;</blockquote>
              <figcaption className="flex items-center gap-3 pt-1">
                <span className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-full font-bold ${r.avatarBg} ${r.avatarText}`}>
                  {r.initials}
                </span>
                <span className="min-w-0">
                  <span className="block truncate text-label-lg font-label-lg text-on-surface">{r.name}</span>
                  <span className="flex flex-wrap items-center gap-1 text-[11px] text-outline">
                    <Icon name="location_on" className="text-sm text-primary" />
                    {r.city}
                    <Icon name="verified" fill className="ml-1 text-sm text-success" />
                    Pembeli terverifikasi
                  </span>
                </span>
              </figcaption>
            </motion.figure>
          ))}
        </div>

        {filtered.length > DEFAULT_VISIBLE && (
          <div className="mt-8 text-center">
            <button
              type="button"
              onClick={() => setExpanded((v) => !v)}
              className="btn-secondary"
            >
              <Icon name={expanded ? "expand_less" : "expand_more"} className="text-xl" />
              {expanded ? "Tampilkan Lebih Ringkas" : `Lihat Semua ${filtered.length} Ulasan Sumsel`}
            </button>
          </div>
        )}
      </div>
    </section>
  );
}
