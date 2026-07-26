import 'package:flutter_network_library/domain.dart';

const String basePath = '/api/v1';

final domains = {
  'auth': Domain(
    path: {
      'register': (_) => '$basePath/auth/register',
      'register-verify-otp': (_) => '$basePath/auth/register/verify-otp',
      'register-resend-otp': (_) => '$basePath/auth/register/resend-otp',
      'login': (_) => '$basePath/auth/login',
      'google-login': (_) => '$basePath/auth/google/login',
      'logout': (_) => '$basePath/auth/logout',
      'forgot-password-request': (_) =>
          '$basePath/auth/forgot-password/request-otp',
      'forgot-password-verify': (_) =>
          '$basePath/auth/forgot-password/verify-otp',
      'forgot-password-reset': (_) => '$basePath/auth/forgot-password/reset',
      'phone-confirmation-request': (_) =>
          '$basePath/auth/phone-confirmation/request-otp',
      'phone-confirmation-verify': (_) =>
          '$basePath/auth/phone-confirmation/verify-otp',

      'truecaller-initiate': (_) => '$basePath/auth/truecaller/initiate',
      'truecaller-callback': (_) => '$basePath/auth/truecaller/callback',
      'truecaller-status': (ids) =>
          '$basePath/auth/truecaller/status/${ids.first}',
      'truecaller-complete-profile': (_) =>
          '$basePath/auth/truecaller/complete-profile',
      'delete-account': (_) => '$basePath/delete-account',
    },
  ),
  'address': Domain(
    path: {
      'index': (_) => '$basePath/me/addresses',
      'store': (_) => '$basePath/me/addresses',
      'show': (ids) => '$basePath/me/addresses/${ids.first}',
      'update': (ids) => '$basePath/me/addresses/${ids.first}',
      'destroy': (ids) => '$basePath/me/addresses/${ids.first}',
      'default': (ids) => '$basePath/me/addresses/${ids.first}/default',
    },
  ),
  'cart': Domain(
    path: {
      'index': (_) => '$basePath/me/cart',
      'items-store': (_) => '$basePath/me/cart/items',
      'items-update': (ids) => '$basePath/me/cart/items/${ids.first}',
      'items-destroy': (ids) => '$basePath/me/cart/items/${ids.first}',
      'quotation': (_) => '$basePath/me/cart/quotation',
      'checkout': (_) => '$basePath/me/cart/checkout',
      'price-correction': (ids) => '$basePath/me/cart/${ids.first}/price-correction',
    },
  ),
  'orders': Domain(
    path: {
      'scrape-product': (_) => '$basePath/orders/scrape-product',
      'index': (_) => '$basePath/me/orders',
      'pending-store': (_) => '$basePath/me/orders/pending',
      'self-order': (_) => '$basePath/me/orders/self-order',
      'show': (ids) => '$basePath/me/orders/${ids.first}',
      'cancel': (ids) => '$basePath/me/orders/${ids.first}/cancel',
      'buy-for-me': (_) => '$basePath/me/orders/buy-for-me',
    },
  ),
  'device': Domain(
    path: {
      'fcm-register': (_) => '$basePath/me/devices/fcm',
      'fcm-destroy': (ids) => '$basePath/me/devices/fcm/${ids.first}',
    },
  ),
  'home': Domain(
    path: {
      'index': (_) => '$basePath/home',
      'partner-stores': (_) => '$basePath/partner-stores',
      'trending-products': (_) => '$basePath/trending-products',
      'customer-stories': (_) => '$basePath/customer-stories',
      'search-keywords': (_) => '$basePath/search-keywords',
    },
  ),
  'calculator': Domain(
    path: {
      'config': (_) => '$basePath/calculator/config',
      'apply-coupon': (_) => '$basePath/calculator/apply-coupon',
    },
  ),
  'user': Domain(
    path: {
      'me': (_) => '$basePath/me',
      'profile-update': (_) => '$basePath/me/profile',
      'change-password': (_) => '$basePath/me/password',
    },
  ),
  'payment': Domain(
    path: {
      'v1.me.checkout.payments.esewa.store': (_) =>
          '$basePath/me/checkout/payments/esewa',
      'v1.me.checkout.payments.esewa.complete': (_) =>
          '$basePath/me/checkout/payments/esewa/complete',
      'v1.me.checkout.payments.khalti.store': (_) =>
          '$basePath/me/checkout/payments/khalti',
      'v1.me.checkout.payments.khalti.verify': (_) =>
          '$basePath/me/checkout/payments/khalti/verify',
      'v1.me.membership.show': (_) => '$basePath/me/membership',
      'v1.me.membership.plans.checkout': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/checkout',
      'v1.me.membership.plans.payments.esewa.store': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/esewa',
      'v1.me.membership.plans.payments.esewa.complete': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/esewa/complete',
      'v1.me.membership.plans.payments.khalti.store': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/khalti',
      'v1.me.membership.plans.payments.khalti.verify': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/khalti/verify',
      'v1.me.checkout.payments.fonepay.store': (_) =>
          '$basePath/me/checkout/payments/fonepay',
      'v1.me.checkout.payments.fonepay.confirm': (_) =>
          '$basePath/me/checkout/payments/fonepay/confirm',
      'v1.me.membership.plans.payments.fonepay.store': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/fonepay',
      'v1.me.membership.plans.payments.fonepay.confirm': (ids) =>
          '$basePath/me/membership/plans/${ids.first}/payments/fonepay/confirm',
    },
  ),
  'region': Domain(
    path: {
      'index': (_) => '$basePath/regions',
    },
  ),
  'city': Domain(
    path: {
      'index': (_) => '$basePath/cities',
    },
  ),
  'area': Domain(
    path: {
      'index': (_) => '$basePath/areas',
    },
  ),
  'referral': Domain(
    path: {
      'index': (_) => '$basePath/me/referrals',
      'code-lookup': (ids) => '$basePath/referrals/code/${ids.first}',
      'claim': (_) => '$basePath/me/referrals/claim',
    },
  ),
  'notifications': Domain(
    path: {
      'index': (_) => '$basePath/me/notifications',
      'mark-read': (ids) => '$basePath/me/notifications/${ids.first}/read',
      'mark-all-read': (_) => '$basePath/me/notifications/read-all',
      'destroy': (ids) => '$basePath/me/notifications/${ids.first}',
    },
  ),
  'warehouse': Domain(
    path: {
      'v1.me.warehouse-address.show': (_) => '$basePath/me/warehouse-address',
    },
  ),
  'settings': Domain(
    path: {
      'show': (_) => '$basePath/settings',
    },
  ),
  'support': Domain(
    path: {
      'tickets-store': (_) => '$basePath/me/support/tickets',
    },
  ),
};
