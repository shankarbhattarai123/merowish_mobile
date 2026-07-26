import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:merowish/utils/order_utils.dart';
import 'package:merowish/core/cart/controller/cart_controller.dart';
import 'package:merowish/core/cart/screens/cart_screen.dart';
import 'package:merowish/core/cart/service/zenrows_service.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/wishlist/controller/wishlist_controller.dart';
import 'package:merowish/core/shipment/controller/order_controller.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/main/controller/main_controller.dart';
import 'package:merowish/core/auth/screens/login_screen.dart' as merowish_login;
import 'package:merowish/core/profile/controller/address_controller.dart';
import 'package:merowish/core/profile/screens/add_edit_address_screen.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final String title;
  final bool isQuickOrder;

  const WebViewScreen({
    super.key,
    required this.url,
    required this.title,
    this.isQuickOrder = true,
    this.isGeneral = false,
  });

  final bool isGeneral;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen>
    with SingleTickerProviderStateMixin {
  late final WebViewController _controller;
  final cartController = Get.put(CartController());
  final wishlistController = Get.put(WishlistController());
  final orderController = Get.put(OrderController());

  bool _isLoading = true;

  // ─── FIX: gate the bottom action bar on this instead of _isLoading ───────
  // _isLoading only tracks whether the page HTML has finished loading, but
  // the CTA-hiding JS (add-to-cart / buy-now hider) runs asynchronously
  // after onPageFinished and needs a bit more time (its own settle passes
  // at 50ms/300ms/1000ms) before the DOM actually reflects hidden native
  // buttons. Previously the bar rendered "Get Quotation" immediately (since
  // _isQuickOrderActive was still false pre-hide), then flashed/morphed
  // into "Add to Cart"/"Buy Now" once the hide-script caught up. Now we
  // hide the whole action bar behind a skeleton loader until this flips
  // true, so the user only ever sees the final correct button state.
  bool _pageContentReady = false;
  Timer? _revealTimer;
  bool _isEasyLoadingShowing = false;

  bool get _isWishlisted => wishlistController.isWishlisted(_currentUrl);
  bool get _isQuickOrderActive =>
      widget.isQuickOrder &&
      (OrderUtils.isQuickOrder(_currentUrl) ||
          OrderUtils.isQuickOrder(widget.title) ||
          OrderUtils.isQuickOrder(widget.url));
  late String _currentUrl;
  final Set<String> _programmaticUrls = {};

  final ZenrowsService _zenrowsService = ZenrowsService(
    apiKey: '8b6c7234f9f6940132e4f84756d4445cae8ef15c',
  );
  Map<String, dynamic>? _scrapedData;
  final bool _isScraping = false;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  // ─── FIX: iOS-aware User-Agent ───────────────────────────────────────────
  // WKWebView on iOS can be fingerprinted by Meesho (and similar sites) using
  // the default UA, causing a blank page or infinite redirect to the App Store.
  // We supply a genuine Mobile Safari UA on iOS and a Chrome Android UA on Android.
  static const String _iosUserAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) '
      'Version/17.0 Mobile/15E148 Safari/604.1';

  static const String _androidUserAgent =
      'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/114.0.0.0 Mobile Safari/537.36';

  String get _userAgent => Platform.isIOS ? _iosUserAgent : _androidUserAgent;

  // ─── FIX: domains that should always stay inside the WebView on iOS ──────
  // iOS Universal Links hand off navigation to the native app before
  // NavigationDelegate fires.  Listing these domains keeps them in-app.
  // (mirrors the WKAppBoundDomains key in Info.plist — both are needed)
  static const List<String> _appBoundDomains = [
    'meesho.com',
    'www.meesho.com',
    // Add other problem domains here if you discover them later
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isQuickOrder && !widget.isGeneral && !_pageContentReady) {
        if (!_isEasyLoadingShowing) {
          EasyLoading.show(status: 'Loading page...');
          _isEasyLoadingShowing = true;
        }
      }
    });
    String sanitizedUrl = widget.url.trim();
    while (sanitizedUrl.startsWith('.')) {
      sanitizedUrl = sanitizedUrl.substring(1);
    }
    final hasScheme = RegExp(
      r'^[a-z0-9.+-]+:',
      caseSensitive: false,
    ).hasMatch(sanitizedUrl);
    if (!hasScheme) {
      sanitizedUrl = 'https://$sanitizedUrl';
    }
    _currentUrl = sanitizedUrl;
    _programmaticUrls.add(Uri.parse(_currentUrl).toString());

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // ─── FIX: platform-correct UA ────────────────────────────────────────
      ..setUserAgent(_userAgent)
      ..addJavaScriptChannel(
        'mwConsole',
        onMessageReceived: (JavaScriptMessage message) {
          debugPrint('WEBVIEW_CONSOLE: ${message.message}');
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (widget.isQuickOrder && !widget.isGeneral) {
              _controller.runJavaScript("""
                (function() {
                  if (!document.getElementById('__mw_hide__')) {
                    const s = document.createElement('style');
                    s.id = '__mw_hide__';
                    s.textContent = `
                      :is(button, a, [role="button"], input)[class*="add-to-bag"],
                      :is(button, a, [role="button"], input)[class*="addtobag"],
                      :is(button, a, [role="button"], input)[class*="add_to_bag"],
                      :is(button, a, [role="button"], input)[class*="add-bag"],
                      :is(button, a, [role="button"], input)[class*="addbag"],
                      :is(button, a, [role="button"], input)[id*="add-to-bag"],
                      :is(button, a, [role="button"], input)[id*="addtobag"],
                      :is(button, a, [role="button"], input)[id*="add-bag"],
                      :is(button, a, [role="button"], input)[id*="addbag"],
                      :is(button, a, [role="button"], input)[class*="add-to-cart"],
                      :is(button, a, [role="button"], input)[class*="addtocart"],
                      :is(button, a, [role="button"], input)[class*="add_to_cart"],
                      :is(button, a, [role="button"], input)[id*="add-to-cart"],
                      :is(button, a, [role="button"], input)[id*="addtocart"],
                      :is(button, a, [role="button"], input)[class*="buy-now"],
                      :is(button, a, [role="button"], input)[class*="buynow"],
                      :is(button, a, [role="button"], input)[class*="buy_now"],
                      :is(button, a, [role="button"], input)[id*="buy-now"],
                      :is(button, a, [role="button"], input)[id*="buynow"],
                      :is(button, a, [role="button"], input)[class*="pdp-cta"],
                      :is(button, a, [role="button"], input)[class*="pdp__cta"],
                      :is(button, a, [role="button"], input)[class*="pdpcta"],
                      [class*="sticky-bar"],[class*="stickybar"],
                      :is(button, a, [role="button"], input)[class*="cart-btn"],
                      :is(button, a, [role="button"], input)[class*="cartbtn"],
                      :is(button, a, [role="button"], input)[class*="buy-bag"],
                      :is(button, a, [role="button"], input)[class*="buybag"],
                      :is(button, a, [role="button"], input)[data-action*="add"],
                      :is(button, a, [role="button"], input)[data-action*="buy"],
                      #add-to-cart-button,#buy-now-button,#buyNow,#one-click-button,
                      .a-button-stack,._2KpZ6l,._3HqJxg,._1LKTO3,._3Ylvlb,
                      ._3PH1BV,._1RLviU,._3wFpmB,
                      .pdp-add-to-bag, .pdp-button, .pdp-add-to-bag-inline,
                      ._2KpZ6l._2U9u47, ._2KpZ6l._2uST64,
                      [class*="login-modal"],[class*="signup-modal"],[class*="login-popup"],[class*="signup-popup"],
                      [class*="newsletter-modal"],[class*="newsletter-popup"],[class*="register-modal"],[class*="register-popup"],
                      [class*="adiclub-modal"],[class*="adiclub-popup"],[class*="login-overlay"],[class*="signup-overlay"],
                      [class*="email-signup"],[class*="email-modal"],[id*="login-modal"],[id*="signup-modal"],
                      [id*="newsletter-modal"],[id*="register-modal"],[id*="login-popup"],[id*="signup-popup"],
                      [class*="gl-modal"],[class*="adiclub-login-modal"],[id*="adiclub-login-modal"],
                      [class*="buynow-btn"],[class*="addtocart-btn"], [class*="add-to-cart-button"], [class*="buy-now-button"],
                      [class*="bottom-nav"],[class*="bottomnav"],[class*="bottom-bar"],[class*="bottombar"],
                      [class*="footer-nav"],[class*="footernav"],[class*="mobile-nav"],[class*="mobilenav"],
                      [class*="mobile-footer"],._2F6NUn,._3gdu8g,._1LKTO3,._2M2ZbR
                      { display:none !important; visibility:hidden !important; pointer-events:none !important; height:0 !important; overflow:hidden !important; }
                    `;
                    (document.head || document.documentElement).appendChild(s);
                  }
                })();
              """);
            }
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _currentUrl = url;
            });
            // Inject console logging bridge as early as possible
            _controller.runJavaScript("""
              (function() {
                try {
                  const originalLog = console.log;
                  console.log = function(...args) {
                    originalLog.apply(console, args);
                    mwConsole.postMessage(args.join(' '));
                  };
                  const originalError = console.error;
                  console.error = function(...args) {
                    originalError.apply(console, args);
                    mwConsole.postMessage('ERROR: ' + args.join(' '));
                  };
                  window.onerror = function(message, source, lineno, colno, error) {
                    mwConsole.postMessage('RUNTIME_ERROR: ' + message + ' at ' + source + ':' + lineno);
                    return false;
                  };
                  window.addEventListener('unhandledrejection', function(event) {
                    mwConsole.postMessage('UNHANDLED_REJECTION: ' + event.reason);
                  });
                } catch(e) {}
              })();
            """);
            // Disable Service Workers and Shared Workers
            _controller.runJavaScript("""
              try {
                delete window.SharedWorker;
                if (navigator.serviceWorker) {
                  navigator.serviceWorker.getRegistrations().then(function(registrations) {
                    for (let registration of registrations) {
                      registration.unregister();
                    }
                  });
                }
              } catch (_) {}
            """);
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
              _currentUrl = url;
            });

            // ─── DEBUG: always log the flags that gate the hide-script ────
            // This fires on every onPageFinished regardless of isQuickOrder/
            // isGeneral, so we can confirm from Dart logs alone whether the
            // hide-script block below is even eligible to run for this URL.
            debugPrint(
              'WEBVIEW_PAGE_FINISHED url=$url '
              'isQuickOrder=${widget.isQuickOrder} '
              'isGeneral=${widget.isGeneral} '
              'willInjectHideScript=${widget.isQuickOrder && !widget.isGeneral}',
            );
            _controller.runJavaScript(
              "if (window.mwConsole) { mwConsole.postMessage('JS_BRIDGE_ALIVE url=' + window.location.href); }",
            );

            // Also clean up Service Workers on page finished
            _controller.runJavaScript("""
              try {
                delete window.SharedWorker;
                if (navigator.serviceWorker) {
                  navigator.serviceWorker.getRegistrations().then(function(registrations) {
                    for (let registration of registrations) {
                      registration.unregister();
                    }
                  });
                }
              } catch (_) {}
            """);
            // Inject the CTA-hiding script for all shopping-mode WebViews
            // (widget.isQuickOrder=true) that are not general/info pages.
            // This covers Meesho, Uniqlo, and any other site opened in
            // shopping mode — hiding their native Add to Cart / Buy Now
            // buttons so users see only the app's Get Quotation or cart flow.
            if (!widget.isGeneral) {
              _controller.runJavaScript("""
              (function() {
                if (!document.getElementById('__mw_hide__')) {
                  const s = document.createElement('style');
                  s.id = '__mw_hide__';
                  s.textContent = `
                    body { padding-bottom: 120px !important; }
                    :is(button, a, [role="button"], input)[class*="add-to-bag"],
                    :is(button, a, [role="button"], input)[class*="addtobag"],
                    :is(button, a, [role="button"], input)[class*="add_to_bag"],
                    :is(button, a, [role="button"], input)[class*="add-bag"],
                    :is(button, a, [role="button"], input)[class*="addbag"],
                    :is(button, a, [role="button"], input)[id*="add-to-bag"],
                    :is(button, a, [role="button"], input)[id*="addtobag"],
                    :is(button, a, [role="button"], input)[id*="add-bag"],
                    :is(button, a, [role="button"], input)[id*="addbag"],
                    :is(button, a, [role="button"], input)[class*="add-to-cart"],
                    :is(button, a, [role="button"], input)[class*="addtocart"],
                    :is(button, a, [role="button"], input)[class*="add_to_cart"],
                    :is(button, a, [role="button"], input)[id*="add-to-cart"],
                    :is(button, a, [role="button"], input)[id*="addtocart"],
                    :is(button, a, [role="button"], input)[class*="buy-now"],
                    :is(button, a, [role="button"], input)[class*="buynow"],
                    :is(button, a, [role="button"], input)[class*="buy_now"],
                    :is(button, a, [role="button"], input)[id*="buy-now"],
                    :is(button, a, [role="button"], input)[id*="buynow"],
                    :is(button, a, [role="button"], input)[class*="pdp-cta"],
                    :is(button, a, [role="button"], input)[class*="pdp__cta"],
                    :is(button, a, [role="button"], input)[class*="pdpcta"],
                    [class*="sticky-bar"],[class*="stickybar"],
                    :is(button, a, [role="button"], input)[class*="cart-btn"],
                    :is(button, a, [role="button"], input)[class*="cartbtn"],
                    :is(button, a, [role="button"], input)[class*="buy-bag"],
                    :is(button, a, [role="button"], input)[class*="buybag"],
                    :is(button, a, [role="button"], input)[data-action*="add"],
                    :is(button, a, [role="button"], input)[data-action*="buy"],
                    #add-to-cart-button,#buy-now-button,#buyNow,#one-click-button,
                    .a-button-stack,._2KpZ6l,._3HqJxg,._1LKTO3,._3Ylvlb,
                    ._3PH1BV,._1RLviU,._3wFpmB,
                    .pdp-add-to-bag, .pdp-button, .pdp-add-to-bag-inline,
                    ._2KpZ6l._2U9u47, ._2KpZ6l._2uST64,
                    [class*="login-modal"],[class*="signup-modal"],[class*="login-popup"],[class*="signup-popup"],
                    [class*="newsletter-modal"],[class*="newsletter-popup"],[class*="register-modal"],[class*="register-popup"],
                    [class*="adiclub-modal"],[class*="adiclub-popup"],[class*="login-overlay"],[class*="signup-overlay"],
                    [class*="email-signup"],[class*="email-modal"],[id*="login-modal"],[id*="signup-modal"],
                    [id*="newsletter-modal"],[id*="register-modal"],[id*="login-popup"],[id*="signup-popup"],
                    [class*="gl-modal"],[class*="adiclub-login-modal"],[id*="adiclub-login-modal"],
                    [class*="buynow-btn"],[class*="addtocart-btn"], [class*="add-to-cart-button"], [class*="buy-now-button"],
                    [class*="bottom-nav"],[class*="bottomnav"],[class*="bottom-bar"],[class*="bottombar"],
                    [class*="footer-nav"],[class*="footernav"],[class*="mobile-nav"],[class*="mobilenav"],
                    [class*="mobile-footer"],._2F6NUn,._3gdu8g,._1LKTO3,._2M2ZbR
                    { display:none !important; visibility:hidden !important; pointer-events:none !important; height:0 !important; overflow:hidden !important; }
                  `;
                  (document.head || document.documentElement).appendChild(s);
                }

                const forbidden = [
                  'add to cart','add to bag','buy now','add to basket','add bag',
                  'add to bundle','proceed to checkout','add to trolley',
                  'view cart','go to cart','buy with EMI','buy at','buy for',
                  'pay later'
                ];

                const popupPhrases = [
                  'log in or sign up', 'sign up or log in', 'login or sign up', 'sign up or login',
                  'login or signup', 'signup or login', 'login/signup', 'login / signup',
                  'login or register', 'login/register', 'login / register',
                  'sign in or sign up', 'sign up or sign in', 'signin or signup', 'signup or signin',
                  'join adiclub', 'subscribe to our newsletter', 'email newsletter', 'member-only access',
                  'exclusive members-only access', 'get 15% off', 'unlock 15% off', 'create an account',
                  'enjoy members-only access', 'sign up to enjoy'
                ];

                function hide(el) {
                  if (!el) return;
                  el.style.setProperty('display','none','important');
                  el.style.setProperty('visibility','hidden','important');
                  el.style.setProperty('pointer-events','none','important');
                }

                // Extract only direct text of an element (ignoring child SVG/icons).
                function directText(el) {
                  let t = '';
                  el.childNodes.forEach(n => {
                    if (n.nodeType === 3) t += n.textContent;
                  });
                  return t.trim().toLowerCase();
                }

                function run() {
                  const els = document.querySelectorAll('button,a,input,[role="button"],[onclick],div,span');
                  els.forEach(el => {
                    try {
                      // Use direct text first (strips icon SVG noise), fallback to innerText
                      const dt = directText(el);
                      const raw = dt || (el.innerText||el.textContent||el.value||'').trim().toLowerCase();
                      if (!raw || raw.length > 100) return;

                      const hasForbidden = forbidden.some(w => raw.includes(w.toLowerCase()));
                      const isStrictAdd = raw==='add'||raw==='+ add'||raw==='add+';
                      const isPriceAction = (raw.includes('₹') || raw.includes('rs.')) && (raw.includes('buy') || raw.includes('add'));
                      
                      if ((hasForbidden || isStrictAdd || isPriceAction) && !raw.includes('pay later') && !raw.includes('address')) {
                        hide(el);
                        let p = el.parentElement;
                        for (let i=0; i<1 && p && p!==document.body; i++) {
                          const pc = (Array.from(p.classList || []).join(' ')+(p.id||'')).toLowerCase();
                          // Avoid hiding structural wrappers/containers or pages/body/sections
                          const isStructural = ['wrapper', 'container', 'layout', 'main', 'content', 'page', 'body', 'root', 'app', 'shell']
                            .some(w => pc.includes(w)) || 
                            ['body', 'html', 'main', 'section', 'article', 'form'].includes(p.tagName.toLowerCase());

                          if (!isStructural) {
                            if (pc.includes('bag') || pc.includes('cart') || pc.includes('sticky') || 
                                pc.includes('cta') || pc.includes('bottom') || pc.includes('emi')) {
                              hide(p); 
                              break;
                            }
                          }
                          p = p.parentElement;
                        }
                      }
                    } catch(e){}
                  });

                  document.querySelectorAll('h1,h2,h3,h4,h5,h6,div,section,p,span').forEach(el => {
                    try {
                      const txt = (el.innerText || el.textContent || '').trim().toLowerCase();
                      if (txt && txt.length < 120 && popupPhrases.some(p => txt.includes(p))) {
                        let p = el;
                        for (let i = 0; i < 10 && p && p !== document.body; i++) {
                          const style = window.getComputedStyle(p);
                          const cs = (Array.from(p.classList || []).join(' ') + (p.id || '')).toLowerCase();
                          if (style.position === 'fixed' || style.position === 'absolute' || 
                              cs.includes('modal') || cs.includes('popup') || cs.includes('overlay') || 
                              cs.includes('dialog') || cs.includes('adiclub') || cs.includes('gl-modal')) {
                            hide(p);
                            document.querySelectorAll('[class*="backdrop"],[class*="overlay"],[class*="shadow"],[class*="dimmer"]').forEach(backdrop => {
                              const bStyle = window.getComputedStyle(backdrop);
                              if (bStyle.position === 'fixed') hide(backdrop);
                            });
                            document.body.style.setProperty('overflow', 'auto', 'important');
                            document.documentElement.style.setProperty('overflow', 'auto', 'important');
                            break;
                          }
                          p = p.parentElement;
                        }
                      }
                    } catch(e){}
                  });

                  // ─── FIX: Hide bottom CTA bars by VIEWPORT POSITION, not CSS
                  // position type. Some sites (e.g. Meesho) pin their Add to
                  // Cart / Buy Now bar to the bottom without using position:
                  // fixed/sticky directly on the outer element (transforms,
                  // nested sticky wrappers, or flex-end layouts), so a pure
                  // CSS-position check was missing it. This checks where the
                  // element actually renders on screen instead.
                  document.querySelectorAll('button,a,[role="button"],input[type="button"],input[type="submit"]').forEach(el => {
                    try {
                      const rect = el.getBoundingClientRect();
                      if (rect.width === 0 || rect.height === 0) return;
                      const nearBottom = rect.bottom >= (window.innerHeight - 140) && rect.top <= window.innerHeight;
                      if (!nearBottom) return;

                      const txt = (el.innerText || el.textContent || el.value || '').trim().toLowerCase();
                      if (!txt) return;

                      if (forbidden.some(w => txt.includes(w.toLowerCase()))) {
                        mwConsole.postMessage('HIDING bottom CTA: "' + txt + '" tag=' + el.tagName + ' class=' + el.className);
                        hide(el);
                        // Walk up a few levels to hide the whole bar container
                        let p = el.parentElement;
                        for (let i = 0; i < 3 && p && p !== document.body; i++) {
                          const pRect = p.getBoundingClientRect();
                          if (pRect.bottom >= (window.innerHeight - 140)) {
                            hide(p);
                          }
                          p = p.parentElement;
                        }
                      }
                    } catch(e){}
                  });

                  // Hide elements that look like mobile bottom navigation bars (Home, Categories, etc)
                  document.querySelectorAll('div,nav,footer,section').forEach(el => {
                    try {
                      const rect = el.getBoundingClientRect();
                      if (rect.width === 0 || rect.height === 0) return;
                      
                      // Check if it's pinned to the bottom of the viewport
                      const isAtBottom = rect.bottom >= (window.innerHeight - 10) && rect.top >= (window.innerHeight - 120);
                      if (!isAtBottom) return;

                      // Check if the class name contains bottom nav keywords
                      const cs = (Array.from(el.classList || []).join(' ') + (el.id || '')).toLowerCase();
                      const hasNavKeyword = cs.includes('bottom-nav') || 
                                           cs.includes('bottomnav') || 
                                           cs.includes('bottom-bar') || 
                                           cs.includes('bottombar') ||
                                           cs.includes('mobile-nav') ||
                                           cs.includes('footer-nav') ||
                                           cs.includes('navigation-bar');
                      
                      // Or check if it contains multiple links/items representing typical mobile footer nav items
                      const txt = (el.innerText || el.textContent || '').trim().toLowerCase();
                      const hasNavItems = (txt.includes('home') || txt.includes('explore') || txt.includes('categories')) && 
                                          (txt.includes('account') || txt.includes('profile') || txt.includes('menu')) &&
                                          (txt.includes('cart') || txt.includes('bag') || txt.includes('wishlist') || txt.includes('search'));

                      if (hasNavKeyword || (hasNavItems && rect.height < 100)) {
                        hide(el);
                      }
                    } catch(e){}
                  });

                  // Prevent and pause video autoplay
                  document.querySelectorAll('video').forEach(video => {
                    try {
                      if (video.autoplay) {
                        video.autoplay = false;
                        video.removeAttribute('autoplay');
                      }

                      if (!video.__mwAutoplayHooked__) {
                        video.__mwAutoplayHooked__ = true;
                        video.setAttribute('preload', 'none');
                        
                        // If user interacts directly with the video, allow it to play
                        const markUserPlaying = () => {
                          video.__userPlaying__ = true;
                        };
                        video.addEventListener('click', markUserPlaying);
                        video.addEventListener('touchstart', markUserPlaying);
                        video.addEventListener('play', () => {
                          const hasUserActivation = navigator.userActivation && navigator.userActivation.isActive;
                          if (hasUserActivation) {
                            video.__userPlaying__ = true;
                          }
                        });

                        const origPlay = video.play;
                        video.play = function() {
                          const hasUserActivation = navigator.userActivation && navigator.userActivation.isActive;
                          if (video.__userPlaying__ || hasUserActivation) {
                            video.__userPlaying__ = true;
                            return origPlay.apply(this, arguments);
                          }
                          // Block programmatic autoplay (e.g. scroll triggered)
                          return Promise.resolve();
                        };
                      }
                      
                      // Pause only if it's playing but NOT marked as user initiated
                      const hasUserActivation = navigator.userActivation && navigator.userActivation.isActive;
                      if (!video.paused && !video.__userPlaying__ && !hasUserActivation) {
                        video.pause();
                      }
                    } catch(e){}
                  });
                }

                run();

                // ─── FIX: Persist the watcher for the whole page session,
                // and react immediately to SPA route changes. ──────────────
                // Meesho (and most modern e-commerce sites) are single-page
                // apps: browsing Home -> Category -> Product happens via
                // history.pushState, which does NOT re-fire Flutter's
                // onPageFinished. Previously the interval/observer were torn
                // down after 90s, so if the user kept browsing past that
                // window, no watcher was left running when they reached a
                // product page — the native Add to Cart / Buy Now buttons
                // would render and never get hidden. We now keep watching
                // for the lifetime of the document and explicitly hook the
                // History API so a route change re-runs the hider right away
                // instead of waiting on a mutation to happen to trigger it.
                if (!window.__mwHideWatcherStarted__) {
                  window.__mwHideWatcherStarted__ = true;

                  setInterval(run, 800);
                  new MutationObserver(run).observe(
                    document.body||document.documentElement,
                    {childList:true, subtree:true}
                  );

                  const _origPushState = history.pushState;
                  const _origReplaceState = history.replaceState;

                  history.pushState = function() {
                    _origPushState.apply(this, arguments);
                    mwConsole.postMessage('SPA pushState detected -> re-running hide script');
                    setTimeout(run, 50);
                    setTimeout(run, 300);
                    setTimeout(run, 1000);
                  };

                  history.replaceState = function() {
                    _origReplaceState.apply(this, arguments);
                    setTimeout(run, 50);
                    setTimeout(run, 300);
                  };

                  window.addEventListener('popstate', function() {
                    setTimeout(run, 50);
                    setTimeout(run, 300);
                  });
                }
              })();
            """);

              // ─── FIX: reveal the action bar only after the hide-script's
              // own settle passes (50ms / 300ms / 1000ms) have had a chance
              // to run. Before this, _pageContentReady would never have
              // existed and the bar rendered immediately off of
              // _isQuickOrderActive, causing the "Get Quotation" -> "Add to
              // Cart"/"Buy Now" flash/morph the user was seeing. A fixed
              // delay is used here for simplicity; if some sites are slower
              // to hydrate, bump this to 1500-2000ms, or better, have the
              // JS itself notify Dart via mwConsole once run() completes
              // its first full pass and flip this flag from that callback
              // instead of a blind timer.
              _revealTimer?.cancel();
              _revealTimer = Timer(const Duration(milliseconds: 1100), () {
                if (mounted) {
                  setState(() => _pageContentReady = true);
                  EasyLoading.dismiss();
                  _isEasyLoadingShowing = false;
                }
              });
            } else {
              // General / non-quick-order pages skip the hide-script wait
              // entirely since no CTA-hiding happens on them.
              _revealTimer?.cancel();
              if (mounted) {
                setState(() => _pageContentReady = true);
                EasyLoading.dismiss();
                _isEasyLoadingShowing = false;
              }
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            final rawUrl = request.url;
            final url = rawUrl.toLowerCase();

            // Block top-level main frame navigations to Amazon CDNs
            final host = _getHostName(rawUrl).toLowerCase();
            if (host.contains('media-amazon') ||
                host.contains('images-amazon')) {
              return NavigationDecision.prevent;
            }

            final externalSchemes = [
              'whatsapp:',
              'messenger:',
              'viber:',
              'tel:',
              'mailto:',
              'instagram:',
              'tiktok:',
              'sms:',
              'fb-messenger:',
              'itms-apps:',
              'itms:',
              'market:',
              'intent:',
            ];

            final externalDomains = [
              'wa.me',
              'm.me',
              'messenger.com',
              'instagram.com',
              'tiktok.com',
              'viber.com',
              'api.whatsapp.com',
              'apps.apple.com',
              'itunes.apple.com',
              'play.google.com',
            ];

            // ─── FIX: Block Meesho (and similar) app-store/deep-link redirects ───
            // On iOS, Meesho redirects WKWebView to its native app or the App Store
            // via HTTPS Universal Links that look like normal navigations.
            // We detect the redirect patterns and load the clean root URL instead,
            // keeping the user inside the WebView.
            if (_isMeeshoAppRedirect(url)) {
              // Reload the clean Meesho homepage (strip all redirect params)
              final target = 'https://www.meesho.com/';
              _programmaticUrls.add(Uri.parse(target).toString());
              _controller.loadRequest(Uri.parse(target));
              return NavigationDecision.prevent;
            }

            if (externalSchemes.any((scheme) => url.startsWith(scheme)) ||
                externalDomains.any((domain) => url.contains(domain))) {
              launchUrl(
                Uri.parse(rawUrl),
                mode: LaunchMode.externalApplication,
              );
              return NavigationDecision.prevent;
            }

            // ─── FIX: Universal Links Bypass on iOS ─────────────────────────
            // On iOS, link clicks to e-commerce store pages (like amazon or meesho)
            // can trigger iOS Universal Links which launch Safari or the native app.
            // We bypass this by loading the URL programmatically and returning prevent.
            if (Platform.isIOS && request.isMainFrame) {
              final destHost = _getHostName(rawUrl).toLowerCase();

              if (_isStoreOrCdn(destHost) &&
                  (url.startsWith('http://') || url.startsWith('https://'))) {
                final currentHost = _getHostName(_currentUrl).toLowerCase();

                // If we are navigating within the same base domain, iOS Universal Links
                // are not triggered. We can allow the webview to navigate directly.
                if (_areDomainsSame(currentHost, destHost)) {
                  return NavigationDecision.navigate;
                }

                final normalizedRawUrl = Uri.parse(rawUrl).toString();
                final alternativeUrl = normalizedRawUrl.endsWith('/')
                    ? normalizedRawUrl.substring(0, normalizedRawUrl.length - 1)
                    : '$normalizedRawUrl/';

                if (_programmaticUrls.contains(normalizedRawUrl)) {
                  _programmaticUrls.remove(normalizedRawUrl);
                  return NavigationDecision.navigate;
                } else if (_programmaticUrls.contains(alternativeUrl)) {
                  _programmaticUrls.remove(alternativeUrl);
                  return NavigationDecision.navigate;
                }

                // If not programmatic, we bypass Universal Links by doing loadRequest
                _programmaticUrls.add(normalizedRawUrl);
                // Load the request asynchronously in the next microtask to let the
                // native navigation delegate handler complete and return first.
                // This prevents native state crashes on iOS WKWebView.
                Future.microtask(() {
                  _controller.loadRequest(Uri.parse(rawUrl));
                });
                return NavigationDecision.prevent;
              }
            }

            return NavigationDecision.navigate;
          },

          // ─── FIX: Handle HTTP errors (e.g. 403 bot-detection on first load) ──
          onWebResourceError: (WebResourceError error) {
            debugPrint(
              'WebResourceError: ${error.errorCode} ${error.description} '
              'url=${error.url} isMain=${error.isForMainFrame}',
            );
            EasyLoading.dismiss();
            _isEasyLoadingShowing = false;

            // On iOS, a -999 (NSURLErrorCancelled) often means a Universal Link
            // was intercepted by the OS.  Retry the URL after a short delay.
            if (Platform.isIOS &&
                error.isForMainFrame == true &&
                (error.errorCode == -999 || error.errorCode == -1002)) {
              Future.delayed(const Duration(milliseconds: 600), () {
                if (mounted) {
                  _programmaticUrls.add(Uri.parse(_currentUrl).toString());
                  _controller.loadRequest(Uri.parse(_currentUrl));
                }
              });
            }
          },

          onHttpError: (HttpResponseError error) {
            debugPrint(
              'HTTP error: ${error.response?.statusCode} url=${error.request?.uri}',
            );
            EasyLoading.dismiss();
            _isEasyLoadingShowing = false;
          },
        ),
      )
      ..loadRequest(Uri.parse(_currentUrl));

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
  }

  // ─── FIX helper: detect Meesho app/store redirect URLs ──────────────────
  // Meesho uses these patterns to push users to the native app on iOS:
  //   • app.meesho.com  (subdomain redirect)
  //   • meesho.com/app  (path-based)
  //   • meesho.com?...af_redirect=...  (AppsFlyer deep-link)
  //   • meesho.com?...redirect=app...
  //   • meesho.onelink.me / meesho.page.link  (Firebase/AppsFlyer short links)
  bool _isMeeshoAppRedirect(String url) {
    if (!url.contains('meesho')) return false;

    final redirectPatterns = [
      'app.meesho.com',
      'meesho.com/app',
      'meesho.onelink.me',
      'meesho.page.link',
      'af_redirect',
      'deep_link_value=meesho',
      'redirect=app',
      'redirect_to_app',
    ];
    return redirectPatterns.any((p) => url.contains(p));
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _animController.dispose();
    EasyLoading.dismiss();
    super.dispose();
  }

  Future<Map<String, String>> _getMetadataViaJS() async {
    try {
      final data =
          await _controller.runJavaScriptReturningResult("""
        (function() {
          var getMeta = function(props) {
            for (var i = 0; i < props.length; i++) {
              var el = document.querySelector('meta[property="' + props[i] + '"]') || 
                       document.querySelector('meta[name="' + props[i] + '"]');
              if (el && el.content) return el.content;
            }
            return '';
          };

          var getTitle = function() {
            var titleSel = [
              // PDP Title & Name classes (Myntra/Ajio/etc)
              '.pdp-title',
              '.pdp-name',
              '.pdp-title-name',
              '.product-title',
              '.product-name',
              'h1.title',
              'h1.name',
              'h1[class*="title"]',
              'h1[class*="name"]',
              '.fn',
              'h1',
              'h1[data-testid]',
              'h1[itemprop="name"]',
              'span[class*="product-title"]',
              'span[class*="product-name"]'
            ];
            for (var j = 0; j < titleSel.length; j++) {
              var el = document.querySelector(titleSel[j]);
              if (el) {
                var txt = (el.innerText || el.textContent || '').trim();
                if (txt.length > 0) return txt;
              }
            }
            return getMeta(['og:title', 'twitter:title']) || document.title;
          };

          return JSON.stringify({
            'title': getTitle(),
            'image': getMeta(['og:image', 'twitter:image', 'thumbnail']),
            'price': getMeta(['product:price:amount', 'og:price:amount', 'price'])
          });
        })()
      """)
              as String;

      final Map<String, dynamic> decoded = jsonDecode(
        data.startsWith('"') ? jsonDecode(data) : data,
      );
      return decoded.map(
        (key, value) => MapEntry(key, value.toString().replaceAll('"', '')),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _toggleWishlist() async {
    if (!Get.find<AuthController>().isLoggedIn.value) {
      Get.toNamed('/login', arguments: {'redirectBack': true}) ??
          Get.to(
            () => const merowish_login.LoginScreen(),
            arguments: {'redirectBack': true},
          );
      return;
    }

    // FIX: Query the WebViewController for the actual live URL instead of
    // relying on _currentUrl, which goes stale on SPA sites (e.g. Meesho)
    // that navigate via history.pushState without firing onPageFinished.
    final liveUrl = await _controller.currentUrl() ?? _currentUrl;

    if (_scrapedData == null && _isLoading) {
      Get.snackbar(
        'Fetching details...',
        'Product information is being processed',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: ThemeColor.primary.withOpacity(0.9),
        colorText: Colors.white,
      );
    }

    final jsMetadata = await _getMetadataViaJS();

    wishlistController.toggleWishlist(
      title:
          _scrapedData?['title'] ??
          (jsMetadata['title']?.isNotEmpty == true
              ? jsMetadata['title']!
              : _getHostName(liveUrl)),
      imageUrl:
          (_scrapedData?['images'] != null &&
              _scrapedData!['images'].isNotEmpty)
          ? _scrapedData!['images'][0]
          : (jsMetadata['image']?.isNotEmpty == true
                ? jsMetadata['image']!
                : ''),
      price:
          _scrapedData?['price']?.toString() ??
          (jsMetadata['price']?.isNotEmpty == true
              ? jsMetadata['price']!
              : 'TBD'),
      originalPrice: _scrapedData?['original_price']?.toString(),
      discount: _scrapedData?['discount']?.toString(),
      productUrl: liveUrl, // <-- was _currentUrl
    );

    // Keep the cached field in sync now that we know the real URL
    if (mounted) setState(() => _currentUrl = liveUrl);

    _animController.forward().then((_) => _animController.reverse());
    setState(() {});
  }

  Future<void> _showQuotationDialog() async {
    try {
      _controller.runJavaScript(
        "document.querySelectorAll('video').forEach(v => v.pause());",
      );
    } catch (_) {}

    if (!Get.find<AuthController>().isLoggedIn.value) {
      Get.toNamed('/login', arguments: {'redirectBack': true}) ??
          Get.to(
            () => const merowish_login.LoginScreen(),
            arguments: {'redirectBack': true},
          );
      return;
    }

    // ── Address guard ────────────────────────────────────────────────────────
    // If the user has no saved address, take them to Add Address first.
    // Once saved, automatically re-trigger this same action.
    final addressController = Get.isRegistered<AddressController>()
        ? Get.find<AddressController>()
        : Get.put(AddressController());
    await addressController.fetchAddresses();
    if (addressController.addresses.isEmpty) {
      Get.to(() => AddEditAddressScreen(onSaved: () => _showQuotationDialog()));
      return;
    }
    // ── End address guard ────────────────────────────────────────────────────

    final TextEditingController commentController = TextEditingController();
    final TextEditingController priceController = TextEditingController();
    int quantity = 1;

    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: ThemeColor.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text('Request Quotation', style: header2),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please mention Size, Color, Version / Model etc.:',
                      style: header7.copyWith(color: ThemeColor.slate600),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: commentController,
                      maxLines: 2,
                      style: header6,
                      decoration: InputDecoration(
                        hintText: 'e.g. Size: L, Color: Red, Model: 2025',
                        hintStyle: hintStyle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: ThemeColor.slate50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Item Price (₹):',
                      style: header7.copyWith(color: ThemeColor.slate600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: header6,
                      decoration: InputDecoration(
                        hintText: 'e.g. 599',
                        hintStyle: hintStyle,
                        prefixText: '₹',
                        prefixStyle: header6,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: ThemeColor.slate50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Quantity:',
                      style: header7.copyWith(color: ThemeColor.slate600),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: ThemeColor.slate50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () {
                              if (quantity > 1) {
                                setState(() => quantity--);
                              }
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                            color: ThemeColor.primary,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              '$quantity',
                              style: header5.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() => quantity++);
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            color: ThemeColor.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: header7.copyWith(color: ThemeColor.slate500),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final comment = commentController.text.trim();
                    final priceText = priceController.text.trim();

                    if (comment.isEmpty) {
                      Get.snackbar(
                        'Error',
                        'Please enter some details (size, color, etc.)',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: Colors.redAccent,
                        colorText: Colors.white,
                      );
                      return;
                    }

                    final cleanedPriceText = priceText.replaceAll(
                      RegExp(r'[^0-9.]'),
                      '',
                    );
                    final price = double.tryParse(cleanedPriceText) ?? 0.0;

                    if (price <= 0) {
                      Get.snackbar(
                        'Invalid Price',
                        'Please enter a valid numeric item price greater than 0.',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: Colors.redAccent,
                        colorText: Colors.white,
                      );
                      return;
                    }

                    final productUrl =
                        await _controller.currentUrl() ?? _currentUrl;
                    Navigator.pop(context);
                    final metadata = await _getMetadataViaJS();

                    await orderController.createBuyForMeOrder(
                      productLink: productUrl,
                      productName:
                          metadata['title'] ?? _getHostName(productUrl),
                      priceInr: price,
                      quantity: quantity,
                      comment: comment,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Done',
                    style: header7.copyWith(color: ThemeColor.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showCommentDialog({required String action}) async {
    try {
      _controller.runJavaScript(
        "document.querySelectorAll('video').forEach(v => v.pause());",
      );
    } catch (_) {}

    if (!Get.find<AuthController>().isLoggedIn.value) {
      Get.toNamed('/login', arguments: {'redirectBack': true}) ??
          Get.to(
            () => const merowish_login.LoginScreen(),
            arguments: {'redirectBack': true},
          );
      return;
    }

    // ── Address guard ────────────────────────────────────────────────────────
    // If the user has no saved address, take them to Add Address first.
    // Once saved, automatically re-trigger this same action.
    final addressController = Get.isRegistered<AddressController>()
        ? Get.find<AddressController>()
        : Get.put(AddressController());
    await addressController.fetchAddresses();
    if (addressController.addresses.isEmpty) {
      Get.to(
        () => AddEditAddressScreen(
          onSaved: () => _showCommentDialog(action: action),
        ),
      );
      return;
    }
    // ── End address guard ────────────────────────────────────────────────────

    final TextEditingController commentController = TextEditingController();
    int quantity = 1;

    final bool isAddToCart = action == 'add_to_cart';
    final currentUrl = await _controller.currentUrl() ?? widget.url;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: ThemeColor.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              title: Row(
                children: [
                  Icon(
                    isAddToCart
                        ? Icons.shopping_cart_outlined
                        : Icons.bolt_rounded,
                    color: ThemeColor.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(isAddToCart ? 'Add to Cart' : 'Buy Now', style: header3),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please mention Size, Color, Version / Model etc.:',
                      style: header7.copyWith(color: ThemeColor.slate600),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: commentController,
                      maxLines: 3,
                      style: header6,
                      decoration: InputDecoration(
                        hintText: 'e.g. Size: L, Color: Red, Model: 2025',
                        hintStyle: hintStyle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        filled: true,
                        fillColor: ThemeColor.slate50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Quantity:',
                      style: header7.copyWith(color: ThemeColor.slate600),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: ThemeColor.slate50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () {
                              if (quantity > 1) {
                                setDialogState(() => quantity--);
                              }
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                            color: ThemeColor.primary,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              '$quantity',
                              style: header5.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setDialogState(() => quantity++);
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            color: ThemeColor.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: Obx(() {
                    final isLoading = cartController.isLoading.value;
                    return ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              final comment = commentController.text.trim();

                              if (comment.isEmpty) {
                                Get.snackbar(
                                  'Required Field',
                                  'Please mention Size, Color, Version / Model etc.',
                                  snackPosition: SnackPosition.BOTTOM,
                                  backgroundColor: Colors.redAccent,
                                  colorText: Colors.white,
                                );
                                return;
                              }

                              final metadata = await _getMetadataViaJS();
                              final productName =
                                  metadata['title'] ?? _getHostName(currentUrl);

                              final success = await cartController.addItem(
                                productLink: currentUrl,
                                comment: comment,
                                productName: productName,
                                quantity: quantity,
                              );

                              if (success && mounted) {
                                Navigator.pop(context);
                                Get.to(
                                  () => const CartScreen(
                                    advanceAmount: 0.0,
                                    currency: 'NPR',
                                  ),
                                );
                              } else if (!success && mounted) {
                                Navigator.pop(context);
                                _showManualEntryDialog(
                                  action: action,
                                  initialComment: comment,
                                  initialQuantity: quantity,
                                  productUrl: currentUrl,
                                  productName: productName,
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isAddToCart
                            ? ThemeColor.primary
                            : ThemeColor.black,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: isLoading
                          ? Text(
                              isAddToCart ? 'Adding...' : 'Buying...',
                              style: const TextStyle(color: Colors.white70),
                            )
                          : Text(isAddToCart ? 'Confirm Add' : 'Confirm Buy'),
                    );
                  }),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showManualEntryDialog({
    required String action,
    required String initialComment,
    required int initialQuantity,
    required String productUrl,
    required String productName,
  }) async {
    final TextEditingController commentController =
        TextEditingController(text: initialComment);
    final TextEditingController priceController = TextEditingController();
    int quantity = initialQuantity;
    final bool isAddToCart = action == 'add_to_cart';

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: ThemeColor.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 20, 20, 0),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      color: ThemeColor.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isAddToCart ? 'Add to Cart' : 'Buy For Me',
                    style: header3.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 22),
                    color: ThemeColor.slate500,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    // ── Yellow Warning Banner ──────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFEF3C7),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFD97706),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Unable to auto-fetch details',
                                  style: header6.copyWith(
                                    color: const Color(0xFFB45309),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Please enter the price manually to place a Buy For Me order.',
                                  style: header7.copyWith(
                                    color: const Color(0xFFD97706),
                                    fontSize: 11.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Field 1: Details / Comments ────────────────────────────
                    Text(
                      'Please mention Size, Color, Version / Model etc.:',
                      style: header7.copyWith(
                        color: ThemeColor.slate600,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: commentController,
                      maxLines: 2,
                      style: header6.copyWith(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'e.g. Size: L, Color: Red, Model: 2025',
                        hintStyle: hintStyle.copyWith(fontSize: 12.5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.primary),
                        ),
                        filled: true,
                        fillColor: ThemeColor.slate50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Field 2: Item Price ─────────────────────────────────────
                    Text(
                      'Item Price (₹):',
                      style: header7.copyWith(
                        color: ThemeColor.slate600,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: header6.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. 599',
                        hintStyle: hintStyle.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.normal,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.slate200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: ThemeColor.primary),
                        ),
                        filled: true,
                        fillColor: ThemeColor.slate50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Field 3: Quantity Stepper ──────────────────────────────
                    Text(
                      'Quantity:',
                      style: header7.copyWith(
                        color: ThemeColor.slate600,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: ThemeColor.slate50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ThemeColor.slate200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () {
                              if (quantity > 1) {
                                setDialogState(() => quantity--);
                              }
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                            color: ThemeColor.primary,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              '$quantity',
                              style: header5.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setDialogState(() => quantity++);
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            color: ThemeColor.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final comment = commentController.text.trim();
                      final priceText = priceController.text.trim();

                      if (comment.isEmpty) {
                        Get.snackbar(
                          'Required Field',
                          'Please mention Size, Color, Version / Model etc.',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.redAccent,
                          colorText: Colors.white,
                        );
                        return;
                      }

                      final cleanedPriceText = priceText.replaceAll(
                        RegExp(r'[^0-9.]'),
                        '',
                      );
                      final price = double.tryParse(cleanedPriceText) ?? 0.0;

                      if (price <= 0) {
                        Get.snackbar(
                          'Invalid Price',
                          'Please enter a valid numeric item price greater than 0.',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.redAccent,
                          colorText: Colors.white,
                        );
                        return;
                      }

                      Navigator.pop(context);

                      await orderController.createBuyForMeOrder(
                        productLink: productUrl,
                        productName: productName,
                        priceInr: price,
                        quantity: quantity,
                        comment: comment,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThemeColor.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isAddToCart ? 'Confirm Add' : 'Confirm Buy',
                      style: header5.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getHostName(String url) {
    try {
      String cleanUrl = url.trim();
      while (cleanUrl.startsWith('.')) {
        cleanUrl = cleanUrl.substring(1);
      }
      final hasScheme = RegExp(
        r'^[a-z0-9.+-]+:',
        caseSensitive: false,
      ).hasMatch(cleanUrl);
      if (!hasScheme) {
        cleanUrl = 'https://$cleanUrl';
      }
      final uri = Uri.parse(cleanUrl);
      String host = uri.host;
      while (host.startsWith('.')) {
        host = host.substring(1);
      }
      return host.isNotEmpty ? host : cleanUrl;
    } catch (_) {
      String host = url;
      while (host.startsWith('.')) {
        host = host.substring(1);
      }
      return host;
    }
  }

  bool _isStoreOrCdn(String host) {
    return host.contains('amazon') ||
        host.contains('meesho') ||
        host.contains('flipkart') ||
        host.contains('myntra') ||
        host.contains('ajio') ||
        host.contains('nykaa') ||
        host.contains('tatacliq') ||
        host.contains('zara') ||
        host.contains('hm.com');
  }

  bool _areDomainsSame(String host1, String host2) {
    if (host1 == host2) return true;
    if (host1.endsWith('.$host2') || host2.endsWith('.$host1')) return true;
    return false;
  }

  Future<bool> _handleWillPop() async {
    try {
      final canGoBack = await _controller.canGoBack();
      if (canGoBack) {
        await _controller.goBack();
        return false;
      }
    } catch (_) {
      // Ignore if controller isn't ready or history unavailable.
    }
    return true;
  }

  bool get _shouldShowShoppingFeatures {
    if (widget.isGeneral) return false;

    final host = _getHostName(_currentUrl).toLowerCase();

    final nonShoppingKeywords = [
      'gov.',
      'edu.',
      'org.',
      'mil.',
      'customs',
      'department',
      'agency',
      'official',
      'nepal.gov',
      'india.gov',
      'google',
      'facebook',
      'twitter',
      'linkedin',
      'wikipedia',
      'wiki',
    ];

    if (nonShoppingKeywords.any((k) => host.contains(k))) return false;

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final showShopping = _shouldShowShoppingFeatures;

    return PopScope(
      canPop: false, // Always intercept back
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final canGoBack = await _controller.canGoBack();
        if (canGoBack) {
          await _controller.goBack();
        } else {
          // WebView has no more history — let Flutter pop the route
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: ThemeColor.slate50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 1,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: ThemeColor.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: widget.isGeneral
              ? Text(widget.title, style: header4)
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ThemeColor.slate100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getHostName(_currentUrl),
                    style: header7.copyWith(color: ThemeColor.slate700),
                  ),
                ),
          actions: [
            if (!widget.isGeneral)
              IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: ThemeColor.black,
                ),
                onPressed: () => _controller.reload(),
              ),
            if (showShopping && _isQuickOrderActive)
              Obx(
                () => Stack(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.shopping_cart_outlined,
                        color: ThemeColor.black,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        Get.to(
                          () => const CartScreen(
                            advanceAmount: 0.0,
                            currency: 'NPR',
                          ),
                        );
                      },
                    ),
                    if (cartController.cartItems.isNotEmpty)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: ThemeColor.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            cartController.cartItems.length.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            // Share icon — always visible on non-general WebViews
            if (!widget.isGeneral)
              IconButton(
                icon: const Icon(Icons.share_outlined, color: ThemeColor.black),
                onPressed: () async {
                  final liveUrl = await _controller.currentUrl() ?? _currentUrl;
                  Share.share(liveUrl);
                },
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading && !(widget.isQuickOrder && !widget.isGeneral))
              const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(ThemeColor.primary),
                ),
              ),
            // Floating Action Bar overlaying the web view at bottom
            if (showShopping && !widget.isGeneral)
              Align(
                alignment: Alignment.bottomCenter,
                child: !_pageContentReady
                    ? _buildSkeletonActionBar()
                    : _buildFloatingActionBar(),
              ),
          ],
        ),
        bottomNavigationBar: null,
      ),
    );
  }

  Widget _buildFloatingActionBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.zero, // Zero margin to sit flat/flush at the bottom
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        30,
      ), // Safe area bottom padding
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(16), // Rounded top only
        ),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
            blurRadius: 15,
            offset: const Offset(0, -4), // Shadow going upwards
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _toggleWishlist,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                height: 55,
                width: 55,
                decoration: BoxDecoration(
                  color: _isWishlisted
                      ? ThemeColor.primary.withOpacity(0.1)
                      : (isDark ? Colors.white10 : ThemeColor.slate100),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isWishlisted
                        ? ThemeColor.primary
                        : (isDark ? Colors.white24 : ThemeColor.slate200),
                  ),
                ),
                child: Icon(
                  _isWishlisted ? Icons.favorite : Icons.favorite_border,
                  color: _isWishlisted
                      ? ThemeColor.primary
                      : (isDark ? Colors.white70 : ThemeColor.slate600),
                  size: 26,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (_isQuickOrderActive) ...[
            Expanded(
              child: _buildActionButton(
                text: 'Add to Cart',
                onPressed: () => _showCommentDialog(action: 'add_to_cart'),
                gradient: const LinearGradient(
                  colors: [ThemeColor.deepPurple, ThemeColor.deepPurple],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                text: 'Buy Now',
                onPressed: () => _showCommentDialog(action: 'buy_now'),
                color: isDark ? Colors.white : ThemeColor.black,
                textColor: isDark ? Colors.black : Colors.white,
              ),
            ),
          ] else
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildActionButton(
                    text: 'Get Quotation',
                    onPressed: _showQuotationDialog,
                    gradient: const LinearGradient(
                      colors: [Colors.lightGreen, Colors.green],
                    ),
                    shadowColor: Colors.green,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Click here, To Get Final Pricing Quotation',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white70 : Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeletonActionBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Skeletonizer(
      enabled: true,
      child: Container(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
              blurRadius: 15,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 55,
              width: 55,
              decoration: const BoxDecoration(
                color: ThemeColor.slate100,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 55,
                decoration: BoxDecoration(
                  color: ThemeColor.slate100,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String text,
    required VoidCallback onPressed,
    LinearGradient? gradient,
    Color? color,
    Color? shadowColor,
    Color? textColor,
  }) {
    return Container(
      height: 55,
      width: double.infinity,
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (shadowColor ?? color ?? ThemeColor.primary).withOpacity(
              0.3,
            ),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor ?? Colors.white,
          ),
        ),
      ),
    );
  }
}
