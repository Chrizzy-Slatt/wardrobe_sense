import { useCallback, useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { adminApi, ApiError } from '../lib/api';
import { formatCurrency, formatDateTime, formatLabel } from '../lib/format';
import type { AdminSummary } from '../lib/types';
import {
  Button,
  EmptyState,
  ErrorBanner,
  SkeletonRows,
  StatusBadge,
} from '../components/ui';

export function OverviewPage({
  token,
  onUnauthorized,
  onOpenOrder,
}: {
  token: string;
  onUnauthorized: () => void;
  onOpenOrder: (orderId: string) => void;
}) {
  const [summary, setSummary] = useState<AdminSummary | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminApi.getSummary(token);
      setSummary(data);
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) {
        onUnauthorized();
        return;
      }
      setError(err instanceof Error ? err.message : 'Unable to load summary.');
    } finally {
      setLoading(false);
    }
  }, [token, onUnauthorized]);

  useEffect(() => {
    void load();
  }, [load]);

  return (
    <div className="space-y-8">
      <div className="flex flex-wrap items-end justify-between gap-4 border-b border-[#DCE2DD] pb-5">
        <div>
          <p className="font-mono-meta text-[10px] uppercase text-[#545B53]">
            Overview
          </p>
          <h1 className="mt-1 text-4xl font-semibold text-[#1C1D1B]">
            Atelier Summary
          </h1>
        </div>
        <Button variant="secondary" size="sm" onClick={() => void load()}>
          <RefreshCw className="w-3.5 h-3.5" />
          Refresh
        </Button>
      </div>

      {error && <ErrorBanner message={error} onRetry={() => void load()} />}

      {loading ? (
        <SkeletonRows rows={6} />
      ) : summary ? (
        <>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            <KpiCard
              label="Simulated Revenue"
              value={formatCurrency(summary.simulatedRevenue, summary.currency)}
              hint="Paid & fulfilled orders"
            />
            <KpiCard
              label="Active Orders"
              value={String(summary.activeOrdersCount)}
              hint={`${summary.totalOrders} total orders`}
            />
            <KpiCard
              label="Low Stock Alerts"
              value={String(summary.lowStockCount)}
              hint="Available stock ≤ 5 units"
            />
            <KpiCard
              label="Registered Users"
              value={String(summary.totalUsers)}
              hint="All account roles"
            />
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
            <section className="lg:col-span-2 bg-[#F2EFE9] border border-[#DCE2DD] rounded p-6">
              <div className="flex items-center justify-between mb-4">
                <h2 className="text-2xl font-semibold text-[#1C1D1B]">
                  Recent Orders
                </h2>
                <span className="font-mono-meta text-[10px] uppercase text-[#545B53]">
                  Latest {summary.recentOrders.length}
                </span>
              </div>
              {summary.recentOrders.length === 0 ? (
                <EmptyState
                  title="No Orders Yet"
                  description="Completed and pending customer orders will appear here."
                />
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse">
                    <thead>
                      <tr className="border-b border-[#DCE2DD] font-mono-meta text-[10px] uppercase text-[#545B53]">
                        <th className="py-2.5 pr-4 font-medium">Order</th>
                        <th className="py-2.5 pr-4 font-medium">Customer</th>
                        <th className="py-2.5 pr-4 font-medium">Status</th>
                        <th className="py-2.5 pr-4 font-medium text-right">Amount</th>
                        <th className="py-2.5 font-medium text-right">Created</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[#DCE2DD] text-sm">
                      {summary.recentOrders.map((order) => (
                        <tr
                          key={order.id}
                          onClick={() => onOpenOrder(order.id)}
                          className="hover:bg-[#E6ECE8]/55 cursor-pointer transition-colors"
                        >
                          <td className="py-3 pr-4 font-mono-meta text-xs text-[#1C1D1B]">
                            {order.orderNumber}
                          </td>
                          <td className="py-3 pr-4">
                            <div className="font-medium text-[#1C1D1B]">
                              {order.customerName}
                            </div>
                            <div className="text-xs text-[#545B53]">
                              {order.customerEmail}
                            </div>
                          </td>
                          <td className="py-3 pr-4">
                            <StatusBadge status={order.status} />
                          </td>
                          <td className="py-3 pr-4 text-right font-mono-meta text-xs text-[#1C1D1B] whitespace-nowrap">
                            {formatCurrency(order.totalAmount, order.currency)}
                          </td>
                          <td className="py-3 text-right text-xs text-[#545B53] whitespace-nowrap">
                            {formatDateTime(order.createdAt)}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>

            <section className="space-y-6">
              <div className="bg-[#F2EFE9] border border-[#DCE2DD] rounded p-6">
                <h2 className="text-2xl font-semibold text-[#1C1D1B] mb-4">
                  Orders by Status
                </h2>
                {Object.keys(summary.ordersByStatus).length === 0 ? (
                  <p className="text-xs text-[#545B53]">No status data yet.</p>
                ) : (
                  <div className="space-y-3">
                    {Object.entries(summary.ordersByStatus)
                      .sort((a, b) => b[1] - a[1])
                      .map(([status, count]) => {
                        const pct =
                          summary.totalOrders > 0
                            ? Math.round((count / summary.totalOrders) * 100)
                            : 0;
                        return (
                          <div key={status}>
                            <div className="flex items-center justify-between text-xs mb-1">
                              <span className="text-[#1C1D1B] font-medium">
                                {formatLabel(status)}
                              </span>
                              <span className="font-mono-meta text-[#545B53]">
                                {count} ({pct}%)
                              </span>
                            </div>
                            <div className="h-1.5 rounded bg-[#FBF9F5] overflow-hidden">
                              <div
                                className="h-full bg-[#233329]"
                                style={{ width: `${pct}%` }}
                              />
                            </div>
                          </div>
                        );
                      })}
                  </div>
                )}
              </div>

              <div className="bg-[#F2EFE9] border border-[#DCE2DD] rounded p-6">
                <h2 className="text-2xl font-semibold text-[#1C1D1B] mb-4">
                  Low Stock Watchlist
                </h2>
                {summary.lowStockVariants.length === 0 ? (
                  <p className="text-xs text-[#545B53]">
                    All published variants have healthy inventory.
                  </p>
                ) : (
                  <ul className="divide-y divide-[#DCE2DD] text-xs">
                    {summary.lowStockVariants.map((variant) => (
                      <li
                        key={variant.id}
                        className="py-2.5 flex items-center justify-between gap-2"
                      >
                        <div className="min-w-0">
                          <div className="font-medium text-[#1C1D1B] truncate">
                            {variant.productName}
                          </div>
                          <div className="font-mono-meta text-[10px] text-[#545B53]">
                            {variant.sku} • Size {variant.size}
                          </div>
                        </div>
                        <span className="px-2 py-0.5 rounded bg-[#F7EFE2] border border-[#B57C33]/40 font-mono-meta text-[10px] text-[#7A4B0E] whitespace-nowrap">
                          {variant.availableStock} left
                        </span>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
            </section>
          </div>
        </>
      ) : null}
    </div>
  );
}

function KpiCard({
  label,
  value,
  hint,
}: {
  label: string;
  value: string;
  hint: string;
}) {
  return (
    <div className="bg-[#F2EFE9] border border-[#DCE2DD] rounded p-5">
      <p className="font-mono-meta text-[10px] uppercase text-[#545B53]">
        {label}
      </p>
      <p className="mt-2 font-display text-3xl font-semibold text-[#1C1D1B]">
        {value}
      </p>
      <p className="mt-1 text-xs text-[#545B53]">{hint}</p>
    </div>
  );
}
