export function formatCurrency(amount: number, currency = 'IDR'): string {
  const safe = Number.isFinite(amount) ? Math.round(amount) : 0;
  if (currency.toUpperCase() === 'IDR') {
    return `Rp ${safe.toLocaleString('id-ID')}`;
  }
  return `${currency.toUpperCase()} ${safe.toLocaleString('en-US')}`;
}

export function formatDateTime(iso: string | null | undefined): string {
  if (!iso) return '—';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function formatLabel(raw: string): string {
  return raw
    .trim()
    .split('_')
    .filter(Boolean)
    .map((part) => `${part[0].toUpperCase()}${part.slice(1).toLowerCase()}`)
    .join(' ');
}
