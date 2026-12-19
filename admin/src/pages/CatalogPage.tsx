import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Pencil, Plus, RefreshCw, Search } from 'lucide-react';
import { adminApi, ApiError } from '../lib/api';
import { formatCurrency } from '../lib/format';
import type {
  AdminProduct,
  CatalogRefItem,
  ProductStatus,
  UserRole,
  WardrobeCategory,
} from '../lib/types';
import {
  Button,
  ConfirmDialog,
  EmptyState,
  ErrorBanner,
  Modal,
  SkeletonRows,
  StatusBadge,
} from '../components/ui';

const CATEGORIES: WardrobeCategory[] = [
  'TOPS',
  'BOTTOMS',
  'OUTERWEAR',
  'FOOTWEAR',
  'ACCESSORIES',
];

export function CatalogPage({
  token,
  userRole,
  onUnauthorized,
}: {
  token: string;
  userRole: UserRole;
  onUnauthorized: () => void;
}) {
  const canEdit = userRole === 'ADMIN' || userRole === 'CATALOG_MANAGER';
  const [products, setProducts] = useState<AdminProduct[]>([]);
  const [categories, setCategories] = useState<CatalogRefItem[]>([]);
  const [brands, setBrands] = useState<CatalogRefItem[]>([]);
  const [statusFilter, setStatusFilter] = useState<'' | ProductStatus>('');
  const [query, setQuery] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<AdminProduct | null>(null);
  const [saving, setSaving] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [brandId, setBrandId] = useState('');
  const [categoryId, setCategoryId] = useState('');
  const [wardrobeCategory, setWardrobeCategory] =
    useState<WardrobeCategory>('TOPS');
  const [primaryColor, setPrimaryColor] = useState('Ivory');
  const [price, setPrice] = useState('450000');
  const [status, setStatus] = useState<ProductStatus>('DRAFT');
  const [imageUrl, setImageUrl] = useState('');
  const [initialSku, setInitialSku] = useState('');
  const [initialSize, setInitialSize] = useState('M');
  const [initialStock, setInitialStock] = useState('10');

  const [stockTarget, setStockTarget] = useState<AdminProduct | null>(null);
  const [archiveTarget, setArchiveTarget] = useState<AdminProduct | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [prods, cats, brs] = await Promise.all([
        adminApi.listProducts(token, {
          status: statusFilter || undefined,
          q: query,
        }),
        adminApi.listCategories(token),
        adminApi.listBrands(token),
      ]);
      setProducts(prods);
      setCategories(cats);
      setBrands(brs);
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) {
        onUnauthorized();
        return;
      }
      setError(err instanceof Error ? err.message : 'Unable to load catalog.');
    } finally {
      setLoading(false);
    }
  }, [token, statusFilter, query, onUnauthorized]);

  useEffect(() => {
    void load();
  }, [load]);

  function openCreateModal() {
    setEditing(null);
    setName('');
    setDescription('');
    setBrandId(brands[0]?.id ?? '');
    setCategoryId(categories[0]?.id ?? '');
    setWardrobeCategory('TOPS');
    setPrimaryColor('Ivory');
    setPrice('450000');
    setStatus('DRAFT');
    setImageUrl('');
    setInitialSku('');
    setInitialSize('M');
    setInitialStock('10');
    setFormError(null);
    setModalOpen(true);
  }

  function openEditModal(product: AdminProduct) {
    setEditing(product);
    setName(product.name);
    setDescription(product.description);
    setBrandId(product.brandId);
    setCategoryId(product.categoryId);
    setWardrobeCategory(product.wardrobeCategory);
    setPrimaryColor(product.primaryColor);
    setPrice(String(product.price));
    setStatus(product.status);
    setFormError(null);
    setModalOpen(true);
  }

  async function handleSaveProduct(e: FormEvent) {
    e.preventDefault();
    setSaving(true);
    setFormError(null);
    try {
      if (editing) {
        await adminApi.updateProduct(token, editing.id, {
          name,
          description,
          brandId,
          categoryId,
          wardrobeCategory,
          primaryColor,
          price: Number(price),
          status,
        });
      } else {
        await adminApi.createProduct(token, {
          name,
          description,
          brandId,
          categoryId,
          wardrobeCategory,
          primaryColor,
          price: Number(price),
          status,
          imageUrl: imageUrl.trim() || undefined,
          initialSku: initialSku.trim() || undefined,
          initialSize: initialSize.trim() || undefined,
          initialStock: Number(initialStock) || 0,
        });
      }
      setModalOpen(false);
      await load();
    } catch (err) {
      setFormError(
        err instanceof Error ? err.message : 'Unable to save product.',
      );
    } finally {
      setSaving(false);
    }
  }

  async function handleToggleArchive(product: AdminProduct) {
    const nextStatus: ProductStatus =
      product.status === 'ARCHIVED' ? 'PUBLISHED' : 'ARCHIVED';
    try {
      await adminApi.updateProduct(token, product.id, { status: nextStatus });
      setArchiveTarget(null);
      await load();
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Unable to update product status.',
      );
      setArchiveTarget(null);
    }
  }

  async function handleAdjustStock(
    productId: string,
    variantId: string,
    inventoryQuantity: number,
    isAvailable: boolean,
  ) {
    try {
      await adminApi.updateVariant(token, productId, variantId, {
        inventoryQuantity: Math.max(0, inventoryQuantity),
        isAvailable,
      });
      await load();
      setStockTarget((prev) =>
        prev
          ? {
              ...prev,
              variants: prev.variants.map((v) =>
                v.id === variantId
                  ? {
                      ...v,
                      inventoryQuantity: Math.max(0, inventoryQuantity),
                      availableStock: Math.max(
                        0,
                        inventoryQuantity - v.reservedQuantity,
                      ),
                      isAvailable,
                    }
                  : v,
              ),
            }
          : null,
      );
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Unable to update variant stock.',
      );
    }
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4 border-b border-[#DCE2DD] pb-5">
        <div>
          <p className="font-mono-meta text-[10px] uppercase text-[#545B53]">
            Catalog & Inventory
          </p>
          <h1 className="mt-1 text-4xl font-semibold text-[#1C1D1B]">
            Products & Variants
          </h1>
        </div>
        <div className="flex gap-2">
          <Button variant="secondary" size="sm" onClick={() => void load()}>
            <RefreshCw className="w-3.5 h-3.5" />
            Refresh
          </Button>
          {canEdit && (
            <Button size="sm" onClick={openCreateModal}>
              <Plus className="w-3.5 h-3.5" />
              New Product
            </Button>
          )}
        </div>
      </div>

      <div className="flex flex-col md:flex-row gap-3 md:items-center md:justify-between">
        <div className="flex flex-wrap gap-1.5">
          {(['', 'PUBLISHED', 'DRAFT', 'ARCHIVED'] as const).map((s) => (
            <button
              key={s || 'ALL'}
              type="button"
              onClick={() => setStatusFilter(s)}
              className={`px-3 py-1.5 rounded border text-[11px] font-mono-meta uppercase cursor-pointer transition-colors ${
                statusFilter === s
                  ? 'bg-[#233329] text-[#FBF9F5] border-[#233329]'
                  : 'bg-[#F2EFE9] text-[#545B53] border-[#DCE2DD] hover:border-[#838B81]'
              }`}
            >
              {s || 'All'}
            </button>
          ))}
        </div>

        <div className="relative w-full md:w-72">
          <Search className="w-4 h-4 text-[#545B53] absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search name, slug, brand"
            className="w-full pl-9 pr-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm focus:outline-none focus:border-[#233329]"
          />
        </div>
      </div>

      {error && <ErrorBanner message={error} onRetry={() => void load()} />}

      {loading ? (
        <SkeletonRows rows={6} />
      ) : products.length === 0 ? (
        <EmptyState
          title="No Products Found"
          description="Adjust your filters or add a new editorial product to the catalog."
          action={
            canEdit ? (
              <Button onClick={openCreateModal}>Add First Product</Button>
            ) : undefined
          }
        />
      ) : (
        <div className="bg-[#F2EFE9] border border-[#DCE2DD] rounded overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-[#DCE2DD] font-mono-meta text-[10px] uppercase text-[#545B53]">
                <th className="py-3 px-4 font-medium">Product</th>
                <th className="py-3 px-4 font-medium">Brand / Category</th>
                <th className="py-3 px-4 font-medium">Status</th>
                <th className="py-3 px-4 font-medium text-right">Price</th>
                <th className="py-3 px-4 font-medium text-right">Stock</th>
                {canEdit && (
                  <th className="py-3 px-4 font-medium text-right">Actions</th>
                )}
              </tr>
            </thead>
            <tbody className="divide-y divide-[#DCE2DD] text-sm">
              {products.map((product) => {
                const totalAvail = product.variants.reduce(
                  (sum, v) => sum + v.availableStock,
                  0,
                );
                return (
                  <tr key={product.id} className="hover:bg-[#E6ECE8]/45">
                    <td className="py-3.5 px-4">
                      <div className="font-medium text-[#1C1D1B]">
                        {product.name}
                      </div>
                      <div className="font-mono-meta text-[10px] text-[#545B53]">
                        {product.primaryColor} • {product.variants.length}{' '}
                        variant{product.variants.length === 1 ? '' : 's'}
                      </div>
                    </td>
                    <td className="py-3.5 px-4 text-xs text-[#545B53]">
                      <div className="text-[#1C1D1B]">{product.brandName}</div>
                      <div>{product.categoryName}</div>
                    </td>
                    <td className="py-3.5 px-4">
                      <StatusBadge status={product.status} />
                    </td>
                    <td className="py-3.5 px-4 text-right font-mono-meta text-xs text-[#1C1D1B] whitespace-nowrap">
                      {formatCurrency(product.price, product.currency)}
                    </td>
                    <td className="py-3.5 px-4 text-right font-mono-meta text-xs whitespace-nowrap">
                      <span
                        className={
                          totalAvail <= 5 ? 'text-[#7A4B0E] font-medium' : 'text-[#1C1D1B]'
                        }
                      >
                        {totalAvail} avail
                      </span>
                    </td>
                    {canEdit && (
                      <td className="py-3.5 px-4 text-right whitespace-nowrap">
                        <div className="inline-flex gap-1.5">
                          <Button
                            variant="secondary"
                            size="sm"
                            onClick={() => setStockTarget(product)}
                          >
                            Stock
                          </Button>
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => openEditModal(product)}
                          >
                            <Pencil className="w-3.5 h-3.5" />
                          </Button>
                          <Button
                            variant={
                              product.status === 'ARCHIVED' ? 'secondary' : 'danger'
                            }
                            size="sm"
                            onClick={() => setArchiveTarget(product)}
                          >
                            {product.status === 'ARCHIVED' ? 'Publish' : 'Archive'}
                          </Button>
                        </div>
                      </td>
                    )}
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      <Modal
        open={modalOpen}
        title={editing ? 'Edit Product' : 'New Product'}
        subtitle={editing ? editing.slug : 'Create a catalog item with optional initial variant'}
        onClose={() => setModalOpen(false)}
        wide
      >
        <form onSubmit={handleSaveProduct} className="space-y-4">
          {formError && <ErrorBanner message={formError} />}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Product Name
              </label>
              <input
                required
                value={name}
                onChange={(e) => setName(e.target.value)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              />
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Price (IDR)
              </label>
              <input
                required
                type="number"
                min="0"
                value={price}
                onChange={(e) => setPrice(e.target.value)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm font-mono-meta"
              />
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Brand
              </label>
              <select
                required
                value={brandId}
                onChange={(e) => setBrandId(e.target.value)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              >
                {brands.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.name}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Category
              </label>
              <select
                required
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              >
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Wardrobe Slot
              </label>
              <select
                value={wardrobeCategory}
                onChange={(e) =>
                  setWardrobeCategory(e.target.value as WardrobeCategory)
                }
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              >
                {CATEGORIES.map((c) => (
                  <option key={c} value={c}>
                    {c}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Primary Color
              </label>
              <input
                required
                value={primaryColor}
                onChange={(e) => setPrimaryColor(e.target.value)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              />
            </div>
            <div>
              <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                Status
              </label>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value as ProductStatus)}
                className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
              >
                <option value="DRAFT">DRAFT</option>
                <option value="PUBLISHED">PUBLISHED</option>
                <option value="ARCHIVED">ARCHIVED</option>
              </select>
            </div>
            {!editing && (
              <div>
                <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                  Primary Image URL (optional)
                </label>
                <input
                  value={imageUrl}
                  onChange={(e) => setImageUrl(e.target.value)}
                  placeholder="https://..."
                  className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
                />
              </div>
            )}
          </div>

          <div>
            <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
              Description
            </label>
            <textarea
              required
              rows={3}
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
            />
          </div>

          {!editing && (
            <div className="pt-3 border-t border-[#DCE2DD] grid grid-cols-1 md:grid-cols-3 gap-4">
              <div>
                <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                  Initial SKU (optional)
                </label>
                <input
                  value={initialSku}
                  onChange={(e) => setInitialSku(e.target.value)}
                  placeholder="WS-SHIRT-001"
                  className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm font-mono-meta"
                />
              </div>
              <div>
                <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                  Initial Size
                </label>
                <input
                  value={initialSize}
                  onChange={(e) => setInitialSize(e.target.value)}
                  className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm"
                />
              </div>
              <div>
                <label className="block font-mono-meta text-[10px] uppercase text-[#545B53] mb-1">
                  Initial Stock
                </label>
                <input
                  type="number"
                  min="0"
                  value={initialStock}
                  onChange={(e) => setInitialStock(e.target.value)}
                  className="w-full px-3 py-2 rounded bg-[#F2EFE9] border border-[#DCE2DD] text-sm font-mono-meta"
                />
              </div>
            </div>
          )}

          <div className="pt-4 flex justify-end gap-2">
            <Button
              type="button"
              variant="secondary"
              onClick={() => setModalOpen(false)}
            >
              Cancel
            </Button>
            <Button type="submit" disabled={saving}>
              {saving ? 'Saving...' : editing ? 'Save Changes' : 'Create Product'}
            </Button>
          </div>
        </form>
      </Modal>

      <Modal
        open={Boolean(stockTarget)}
        title={stockTarget?.name ?? 'Variant Stock'}
        subtitle="Adjust physical inventory and variant availability"
        onClose={() => setStockTarget(null)}
        wide
      >
        {stockTarget && (
          <div className="space-y-3">
            {stockTarget.variants.length === 0 ? (
              <p className="text-sm text-[#545B53]">No variants configured yet.</p>
            ) : (
              stockTarget.variants.map((variant) => (
                <div
                  key={variant.id}
                  className="p-3.5 rounded bg-[#F2EFE9] border border-[#DCE2DD] flex flex-wrap items-center justify-between gap-3"
                >
                  <div>
                    <div className="font-mono-meta text-xs text-[#1C1D1B]">
                      {variant.sku} • Size {variant.size}
                    </div>
                    <div className="text-xs text-[#545B53]">
                      Reserved: {variant.reservedQuantity} • Available:{' '}
                      {variant.availableStock}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <Button
                      variant="secondary"
                      size="sm"
                      onClick={() =>
                        void handleAdjustStock(
                          stockTarget.id,
                          variant.id,
                          variant.inventoryQuantity - 1,
                          variant.isAvailable,
                        )
                      }
                    >
                      -1
                    </Button>
                    <span className="w-10 text-center font-mono-meta text-xs">
                      {variant.inventoryQuantity}
                    </span>
                    <Button
                      variant="secondary"
                      size="sm"
                      onClick={() =>
                        void handleAdjustStock(
                          stockTarget.id,
                          variant.id,
                          variant.inventoryQuantity + 5,
                          variant.isAvailable,
                        )
                      }
                    >
                      +5
                    </Button>
                    <Button
                      variant={variant.isAvailable ? 'ghost' : 'danger'}
                      size="sm"
                      onClick={() =>
                        void handleAdjustStock(
                          stockTarget.id,
                          variant.id,
                          variant.inventoryQuantity,
                          !variant.isAvailable,
                        )
                      }
                    >
                      {variant.isAvailable ? 'Disable' : 'Enable'}
                    </Button>
                  </div>
                </div>
              ))
            )}
          </div>
        )}
      </Modal>

      <ConfirmDialog
        open={Boolean(archiveTarget)}
        title={
          archiveTarget?.status === 'ARCHIVED'
            ? 'Publish Product?'
            : 'Archive Product?'
        }
        description={
          archiveTarget?.status === 'ARCHIVED'
            ? `Make "${archiveTarget.name}" visible in the storefront catalog again?`
            : `Archive "${archiveTarget?.name}"? It will be hidden from the customer storefront and blocked from new checkouts.`
        }
        confirmLabel={
          archiveTarget?.status === 'ARCHIVED' ? 'Publish' : 'Archive'
        }
        onCancel={() => setArchiveTarget(null)}
        onConfirm={() => {
          if (archiveTarget) {
            void handleToggleArchive(archiveTarget);
          }
        }}
      />
    </div>
  );
}
