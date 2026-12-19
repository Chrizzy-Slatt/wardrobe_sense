export type UserRole =
  | 'CUSTOMER'
  | 'ADMIN'
  | 'CATALOG_MANAGER'
  | 'FULFILLMENT_MANAGER'
  | 'SUPPORT';

export const ALLOWED_ADMIN_ROLES: readonly UserRole[] = [
  'ADMIN',
  'CATALOG_MANAGER',
  'FULFILLMENT_MANAGER',
  'SUPPORT',
];

export type OrderStatus =
  | 'PENDING_PAYMENT'
  | 'PAID'
  | 'PROCESSING'
  | 'PACKED'
  | 'SHIPPED'
  | 'DELIVERED'
  | 'CANCELLED'
  | 'REFUNDED';

export type ShipmentStatus =
  | 'PENDING'
  | 'PROCESSING'
  | 'PACKED'
  | 'SHIPPED'
  | 'DELIVERED'
  | 'CANCELLED';

export type ProductStatus = 'PUBLISHED' | 'DRAFT' | 'ARCHIVED';

export type WardrobeCategory =
  | 'TOPS'
  | 'BOTTOMS'
  | 'OUTERWEAR'
  | 'FOOTWEAR'
  | 'ACCESSORIES';

export interface AuthUser {
  id: string;
  email: string;
  role: UserRole;
  displayName?: string | null;
}

export interface AuthSession {
  accessToken: string;
  refreshToken: string;
  user: AuthUser;
}

export interface AdminSummary {
  totalOrders: number;
  activeOrdersCount: number;
  simulatedRevenue: number;
  currency: string;
  totalUsers: number;
  lowStockCount: number;
  ordersByStatus: Record<string, number>;
  lowStockVariants: Array<{
    id: string;
    productId: string;
    productName: string;
    sku: string;
    size: string;
    availableStock: number;
    inventoryQuantity: number;
    reservedQuantity: number;
  }>;
  recentOrders: Array<{
    id: string;
    orderNumber: string;
    status: OrderStatus;
    totalAmount: number;
    currency: string;
    createdAt: string;
    customerEmail: string;
    customerName: string;
    shipment: {
      status: ShipmentStatus;
      trackingNumber: string | null;
      isSimulated: boolean;
    } | null;
  }>;
}

export interface SimulatedTrackingEvent {
  status: ShipmentStatus;
  title: string;
  description: string;
  location: string;
  timestamp: string;
  actorId: string;
  actorRole: string;
  isSimulated: boolean;
}

export interface AdminShipment {
  id: string;
  status: ShipmentStatus;
  trackingNumber: string | null;
  isSimulated: boolean;
  etd: string | null;
  trackingEvents: SimulatedTrackingEvent[] | null;
}

export interface AdminOrderListItem {
  id: string;
  orderNumber: string;
  status: OrderStatus;
  currency: string;
  totalAmount: number;
  shippingProvider: string;
  shippingService: string;
  itemsCount: number;
  firstItemName: string;
  customerId: string;
  customerEmail: string;
  customerName: string;
  latestPayment: { status: string; provider: string; paidAt: string | null } | null;
  shipment: AdminShipment | null;
  createdAt: string;
}

export interface AdminOrderDetail {
  id: string;
  orderNumber: string;
  status: OrderStatus;
  currency: string;
  subtotal: number;
  shippingFee: number;
  discountAmount: number;
  totalAmount: number;
  shippingProvider: string;
  shippingService: string;
  shippingEtd: string | null;
  shippingAddressSnapshot: Record<string, unknown> | null;
  notes: string | null;
  createdAt: string;
  user: {
    id: string;
    email: string;
    role: UserRole;
    profile: { displayName: string | null } | null;
  };
  items: Array<{
    id: string;
    productNameSnapshot: string;
    skuSnapshot: string;
    sizeSnapshot: string;
    colorSnapshot: string | null;
    unitPrice: number;
    quantity: number;
    subtotal: number;
    imageUrlSnapshot: string | null;
  }>;
  shipment: AdminShipment | null;
  payments: Array<{
    id: string;
    referenceId: string;
    provider: string;
    status: string;
    amount: number;
    currency: string;
    attemptNumber: number;
    paymentMethod: string | null;
    paidAt: string | null;
    createdAt: string;
  }>;
}

export interface AdminVariant {
  id: string;
  sku: string;
  size: string;
  color: string | null;
  priceOverride: number | null;
  inventoryQuantity: number;
  reservedQuantity: number;
  availableStock: number;
  isAvailable: boolean;
}

export interface AdminProduct {
  id: string;
  name: string;
  slug: string;
  description: string;
  brandId: string;
  brandName: string;
  categoryId: string;
  categoryName: string;
  wardrobeCategory: WardrobeCategory;
  primaryColor: string;
  price: number;
  currency: string;
  status: ProductStatus;
  primaryImageUrl: string | null;
  images: Array<{
    id: string;
    imageUrl: string;
    isPrimary: boolean;
    sortOrder: number;
  }>;
  variants: AdminVariant[];
  createdAt: string;
}

export interface CatalogRefItem {
  id: string;
  name: string;
  slug: string;
}

export interface AdminUser {
  id: string;
  email: string;
  displayName: string | null;
  role: UserRole;
  status: string;
  emailVerified: boolean;
  onboardingCompleted: boolean;
  ordersCount: number;
  wardrobeItemsCount: number;
  createdAt: string;
}
