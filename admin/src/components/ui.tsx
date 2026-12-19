import type { ReactNode } from 'react';
import { AlertCircle, X } from 'lucide-react';
import { formatLabel } from '../lib/format';

export function Button({
  children,
  variant = 'primary',
  size = 'md',
  className = '',
  ...props
}: React.ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: 'primary' | 'secondary' | 'danger' | 'ghost';
  size?: 'sm' | 'md';
}) {
  const base =
    'inline-flex items-center justify-center gap-2 rounded font-medium transition-colors disabled:opacity-45 disabled:cursor-not-allowed cursor-pointer';
  const sizing = size === 'sm' ? 'px-3 py-1.5 text-xs' : 'px-4 py-2.5 text-xs font-mono-meta uppercase';
  const styles = {
    primary: 'bg-[#233329] text-[#FBF9F5] hover:bg-[#3B5546] border border-[#233329]',
    secondary: 'bg-transparent text-[#233329] border border-[#838B81] hover:bg-[#E6ECE8]',
    danger: 'bg-[#FBF0EE] text-[#B84234] border border-[#B84234]/40 hover:bg-[#B84234] hover:text-[#FBF9F5]',
    ghost: 'bg-transparent text-[#545B53] hover:text-[#1C1D1B] hover:bg-[#F2EFE9]',
  }[variant];

  return (
    <button className={`${base} ${sizing} ${styles} ${className}`} {...props}>
      {children}
    </button>
  );
}

export function StatusBadge({ status }: { status: string }) {
  const normalized = status.trim().toUpperCase();
  const palette =
    normalized === 'PAID' ||
    normalized === 'DELIVERED' ||
    normalized === 'PUBLISHED' ||
    normalized === 'ACTIVE' ||
    normalized === 'VERIFIED'
      ? 'bg-[#E6ECE8] text-[#233329] border-[#8FA395]/60'
      : normalized === 'PENDING_PAYMENT' ||
          normalized === 'PENDING' ||
          normalized === 'PROCESSING' ||
          normalized === 'PACKED' ||
          normalized === 'SHIPPED' ||
          normalized === 'DRAFT'
        ? 'bg-[#F7EFE2] text-[#7A4B0E] border-[#B57C33]/50'
        : normalized === 'CANCELLED' ||
            normalized === 'FAILED' ||
            normalized === 'REFUNDED' ||
            normalized === 'SUSPENDED' ||
            normalized === 'ARCHIVED'
          ? 'bg-[#FBF0EE] text-[#B84234] border-[#B84234]/40'
          : 'bg-[#F2EFE9] text-[#545B53] border-[#DCE2DD]';

  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded border text-[10px] font-mono-meta uppercase whitespace-nowrap ${palette}`}
    >
      {formatLabel(normalized)}
    </span>
  );
}

export function ErrorBanner({
  message,
  onRetry,
}: {
  message: string;
  onRetry?: () => void;
}) {
  return (
    <div className="flex items-start gap-3 p-4 rounded bg-[#FBF0EE] border border-[#B84234]/35 text-[#B84234]">
      <AlertCircle className="w-4 h-4 shrink-0 mt-0.5" />
      <div className="flex-1 text-sm leading-relaxed">{message}</div>
      {onRetry && (
        <Button variant="danger" size="sm" onClick={onRetry}>
          Retry
        </Button>
      )}
    </div>
  );
}

export function EmptyState({
  title,
  description,
  action,
}: {
  title: string;
  description: string;
  action?: ReactNode;
}) {
  return (
    <div className="flex flex-col items-center justify-center py-16 px-6 text-center rounded bg-[#F2EFE9] border border-[#DCE2DD]">
      <h3 className="text-2xl font-semibold text-[#1C1D1B]">{title}</h3>
      <p className="mt-2 max-w-md text-sm text-[#545B53] leading-relaxed">{description}</p>
      {action && <div className="mt-5">{action}</div>}
    </div>
  );
}

export function SkeletonRows({ rows = 5 }: { rows?: number }) {
  return (
    <div className="space-y-3 animate-pulse">
      {Array.from({ length: rows }).map((_, i) => (
        <div
          key={i}
          className="h-14 rounded bg-[#F2EFE9] border border-[#DCE2DD]"
        />
      ))}
    </div>
  );
}

export function Modal({
  open,
  title,
  subtitle,
  onClose,
  children,
  wide = false,
}: {
  open: boolean;
  title: string;
  subtitle?: string;
  onClose: () => void;
  children: ReactNode;
  wide?: boolean;
}) {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-[#1C1D1B]/35">
      <div
        className={`w-full ${wide ? 'max-w-3xl' : 'max-w-lg'} max-h-[90vh] flex flex-col rounded bg-[#FBF9F5] border border-[#DCE2DD]`}
      >
        <div className="flex items-start justify-between gap-4 px-6 py-5 border-b border-[#DCE2DD]">
          <div>
            <h2 className="text-2xl font-semibold text-[#1C1D1B]">{title}</h2>
            {subtitle && (
              <p className="mt-1 text-xs text-[#545B53]">{subtitle}</p>
            )}
          </div>
          <button
            type="button"
            aria-label="Close modal"
            onClick={onClose}
            className="p-1.5 rounded text-[#545B53] hover:bg-[#F2EFE9] hover:text-[#1C1D1B] cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
        <div className="p-6 overflow-y-auto">{children}</div>
      </div>
    </div>
  );
}

export function Drawer({
  open,
  title,
  subtitle,
  onClose,
  children,
}: {
  open: boolean;
  title: string;
  subtitle?: string;
  onClose: () => void;
  children: ReactNode;
}) {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex justify-end bg-[#1C1D1B]/35">
      <div className="w-full max-w-xl h-full flex flex-col bg-[#FBF9F5] border-l border-[#DCE2DD]">
        <div className="flex items-start justify-between gap-4 px-6 py-5 border-b border-[#DCE2DD]">
          <div>
            <h2 className="text-2xl font-semibold text-[#1C1D1B]">{title}</h2>
            {subtitle && (
              <p className="mt-1 text-xs font-mono-meta text-[#545B53] uppercase">{subtitle}</p>
            )}
          </div>
          <button
            type="button"
            aria-label="Close drawer"
            onClick={onClose}
            className="p-1.5 rounded text-[#545B53] hover:bg-[#F2EFE9] hover:text-[#1C1D1B] cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
        <div className="flex-1 overflow-y-auto p-6">{children}</div>
      </div>
    </div>
  );
}

export function ConfirmDialog({
  open,
  title,
  description,
  confirmLabel = 'Confirm',
  onConfirm,
  onCancel,
}: {
  open: boolean;
  title: string;
  description: string;
  confirmLabel?: string;
  onConfirm: () => void;
  onCancel: () => void;
}) {
  return (
    <Modal open={open} title={title} onClose={onCancel}>
      <p className="text-sm text-[#545B53] leading-relaxed">{description}</p>
      <div className="mt-6 flex items-center justify-end gap-3">
        <Button variant="secondary" onClick={onCancel}>
          Cancel
        </Button>
        <Button variant="danger" onClick={onConfirm}>
          {confirmLabel}
        </Button>
      </div>
    </Modal>
  );
}
