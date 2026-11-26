import { Link } from "react-router-dom";
import { useStoreData } from "../../contexts/StoreDataContext";
import Icon from "../ui/Icon";
import { Reveal } from "../ui/Reveal";
import ProductGrid from "./ProductGrid";

export default function RelatedProducts({ product }) {
  const { products } = useStoreData();
  const sameCat = products.filter((p) => p.id !== product.id && p.category === product.category);
  const accessories = products.filter((p) => p.id !== product.id && p.category === "aksesoris");
  const rest = products.filter((p) => p.id !== product.id);
  const seen = new Set();
  const related = [...accessories.slice(0, 2), ...sameCat, ...rest]
    .filter((p) => (seen.has(p.id) ? false : seen.add(p.id)))
    .slice(0, 4);
  return (
    <section className="mt-20">
      <Reveal className="mb-8 flex items-end justify-between">
        <div>
          <span className="eyebrow">Harmoni Penataan Ruang</span>
          <h2 className="mt-1 font-headline-md text-headline-md text-on-surface">Lengkapi Ruang Tamu Anda</h2>
        </div>
        <Link to="/katalog" className="inline-flex items-center gap-1 text-label-lg font-label-lg text-primary hover:underline">
          Lihat Semua
          <Icon name="arrow_forward" className="text-lg" />
        </Link>
      </Reveal>
      <ProductGrid products={related} layout="compact" />
    </section>
  );
}
