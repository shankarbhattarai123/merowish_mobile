/* Extracted browser Blade scripts. Dynamic server data is read from data attributes or JSON script tags. */

(function () {
    const notificationConfigTemplate = document.querySelector('[data-merowish-notification-config]');

    if (notificationConfigTemplate) {
        try {
            const jsonText = notificationConfigTemplate.content?.textContent || notificationConfigTemplate.innerHTML || '{}';
            window.merowishNotificationConfig = JSON.parse(jsonText);
        } catch (error) {
            window.merowishNotificationConfig = {};
        }
    }

    const storageKey = 'merowish-theme';
    const normalizeSelectedTheme = (theme) => ['light', 'dark'].includes(theme) ? theme : 'light';
    const selectedTheme = normalizeSelectedTheme(localStorage.getItem(storageKey));

    localStorage.setItem(storageKey, selectedTheme);
    document.documentElement.dataset.theme = selectedTheme;
    document.documentElement.classList.toggle('dark', selectedTheme === 'dark');
    document.documentElement.style.colorScheme = selectedTheme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', selectedTheme === 'dark' ? '#020617' : '#ffffff');

    document.addEventListener('DOMContentLoaded', function () {
        document.querySelectorAll('[data-merowish-flash-toast]').forEach((toast) => {
            const message = toast.dataset.message || '';

            if (toast.dataset.type === 'success' && typeof successToast === 'function') {
                successToast(message);
            }

            if (toast.dataset.type === 'error' && typeof errorToast === 'function') {
                errorToast(message);
            }
        });

        const notificationConfig = window.merowishNotificationConfig || {};
        const isJustLoggedIn = document.body?.dataset.merowishSyncBrowserNotifications === 'true';
        const currentUserId = String(notificationConfig.userId || '');
        const syncedUserId = localStorage.getItem('merowish-fcm-synced-user-id');

        const needsSync = isJustLoggedIn || (notificationConfig.isAuthenticated && currentUserId !== syncedUserId);

        if (! needsSync) {
            return;
        }

        (async function () {
            try {
                const waitForPwa = async () => new Promise((resolve) => {
                    if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                        resolve();
                        return;
                    }

                    const interval = setInterval(() => {
                        if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                            clearInterval(interval);
                            resolve();
                        }
                    }, 100);
                });

                await waitForPwa();

                if (Notification.permission === 'granted') {
                    await window.merowishPwa.syncFirebaseTokenForBrowser();
                    localStorage.setItem('merowish-fcm-synced-user-id', currentUserId);
                } else if (Notification.permission === 'default') {
                    await window.merowishPwa.requestNotificationPermission();
                    localStorage.setItem('merowish-fcm-synced-user-id', currentUserId);
                }
            } catch (error) {
                // Ignore notification sync failures during page boot.
            }
        })();
    });

    document.addEventListener('DOMContentLoaded', function () {
        document.querySelectorAll('[data-progress-percentage]').forEach((progress) => {
            const percentage = Number(progress.dataset.progressPercentage || 0);
            progress.style.width = `${Math.min(100, Math.max(0, percentage))}%`;
        });

        document.querySelectorAll('[data-copy-current-url]').forEach((button) => {
            button.addEventListener('click', () => {
                navigator.clipboard.writeText(window.location.href)
                    .then(() => successToast('Link Copied'))
                    .catch(() => successToast('Link Copied'));
            });
        });
    });
})();

function homepageSlider(config) {
    return {
        slide: 0,
        slideCount: Number(config.slideCount || 1),
        storeSheetOpen: false,
        init() {
            this.updateBannerTransform();

            this.$watch('slide', () => this.updateBannerTransform());

            if (this.slideCount > 1) {
                setInterval(() => {
                    this.slide = (this.slide + 1) % this.slideCount;
                }, 5000);
            }
        },
        updateBannerTransform() {
            if (this.$refs.bannerContainer) {
                this.$refs.bannerContainer.style.transform = `translateX(-${this.slide * 100}%)`;
            }
        },
    };
}

/* resources/views/account/addresses/index.blade.php script 1 */
document.addEventListener('DOMContentLoaded', () => {
            document.querySelectorAll('[data-address-delete-form]').forEach((form) => {
                form.addEventListener('submit', async (event) => {
                    event.preventDefault();

                    const result = await window.merowishConfirm({
                        confirmButtonColor: '#e11d48',
                        confirmButtonText: 'Delete Address',
                        text: 'Remove this address from your saved address book?',
                        title: 'Delete address?',
                    });

                    if (result.isConfirmed) {
                        form.submit();
                    }
                });
            });
        });

/* resources/views/account/calculator.blade.php script 1 */
function calculatorPage(categories, settings, referenceLink) {
            return {
                breakdownOpen: false,
                categories,
                discountApplied: false,
                height: 0,
                length: 0,
                priceInr: 0,
                referenceLink,
                result: {
                    additional_discount_amount: 0,
                    additional_discount_percent: 0,
                    base_discount_amount: 0,
                    discount_amount: 0,
                    excise_duty: 0,
                    excise_percent: 0,
                    gross_total: 0,
                    import_duty: 0,
                    import_percent: 0,
                    item_price_npr: 0,
                    service_fee: 0,
                    service_fee_percent: 0,
                    shipping_charge: 0,
                    total_payable: 0,
                    vat: 0,
                    vat_percent: 0,
                },
                selectedCategoryId: '',
                selectedSubcategoryId: '',
                settings,
                categorySearch: '',
                categoryDropdownOpen: false,
                subcategorySearch: '',
                subcategoryDropdownOpen: false,
                userWeight: 0.5,
                weight: 0.5,
                width: 0,
                init() {
                    this.resetCategorySearch();
                    this.resetSubcategorySearch();
                    this.refreshEstimate();
                },
                selectCategory(category) {
                    this.selectedCategoryId = String(category.id);
                    this.categorySearch = category.name;
                    this.categoryDropdownOpen = false;
                    this.handleCategoryChange();
                },
                resetCategorySearch() {
                    const cat = this.selectedCategory();
                    this.categorySearch = cat ? cat.name : '';
                },
                filteredCategories() {
                    const search = (this.categorySearch || '').toLowerCase().trim();
                    if (! search || this.selectedCategory()?.name === this.categorySearch) {
                        return this.categories;
                    }

                    return this.categories.filter((item) =>
                        item.name.toLowerCase().includes(search)
                    );
                },
                handleCategoryChange() {
                    const subcategories = this.selectedSubcategories();
                    const isValid = subcategories.some((item) => String(item.id) === String(this.selectedSubcategoryId));

                    if (! isValid) {
                        this.selectedSubcategoryId = '';
                        this.subcategorySearch = '';
                    } else {
                        this.subcategorySearch = this.selectedSubcategory()?.name || '';
                    }

                    this.discountApplied = false;
                    this.refreshEstimate();
                },
                openBreakdown() {
                    if (! this.selectedSubcategory()) {
                        errorToast('Please select a category and subcategory.');
                        return;
                    }

                    this.refreshEstimate();
                    this.breakdownOpen = true;
                },
                closeBreakdown() {
                    this.breakdownOpen = false;
                },
                normalizeNumber(value, fallback = 0) {
                    const numericValue = Number(value);

                    return Number.isFinite(numericValue) ? numericValue : fallback;
                },
                normalizeWeight(value) {
                    return Math.max(0.5, this.normalizeNumber(value, 0.5));
                },
                selectedCategory() {
                    return this.categories.find((item) => String(item.id) === String(this.selectedCategoryId)) || null;
                },
                selectedSubcategory() {
                    return this.selectedSubcategories().find((item) => String(item.id) === String(this.selectedSubcategoryId)) || null;
                },
                selectedSubcategories() {
                    const category = this.selectedCategory();

                    return category ? category.subcategories : [];
                },
                volumetricWeight() {
                    if (this.width <= 0 || this.height <= 0 || this.length <= 0) {
                        return 0;
                    }

                    return this.round((this.width * this.height * this.length) / 4000);
                },
                effectiveWeight() {
                    return this.round(Math.max(this.weight, this.volumetricWeight()));
                },
                dimensionalWeightApplied() {
                    return this.volumetricWeight() > this.userWeight + 0.001;
                },
                setUserWeight(value) {
                    this.userWeight = this.normalizeWeight(value);
                    this.weight = this.round(this.userWeight);
                    this.refreshEstimate();
                },
                adjustWeight(delta) {
                    this.setUserWeight(this.weight + delta);
                },
                currentDiscountPercent() {
                    const category = this.selectedCategory();
                    const subcategory = this.selectedSubcategory();

                    if (subcategory && Number(subcategory.discount_percent || 0) > 0) {
                        return Number(subcategory.discount_percent || 0);
                    }

                    return Number(category?.discount_percent || 0);
                },
                hasDiamondExtraDiscount() {
                    return Number(this.result.additional_discount_amount || 0) > 0;
                },
                diamondDiscountLabel() {
                    if (! this.hasDiamondExtraDiscount()) {
                        return '';
                    }

                    return this.discountApplied
                        ? 'Extra 1% diamond discount applied'
                        : 'Extra 1% diamond discount available';
                },
                toggleDiscount() {
                    if (this.result.discount_amount <= 0) {
                        return;
                    }

                    this.discountApplied = ! this.discountApplied;
                    this.refreshEstimate();
                },
                filteredSubcategories() {
                    const search = (this.subcategorySearch || '').toLowerCase().trim();
                    const subcategories = this.selectedSubcategories();

                    if (! search || this.selectedSubcategory()?.name === this.subcategorySearch) {
                        return subcategories;
                    }

                    return subcategories.filter((item) =>
                        item.name.toLowerCase().includes(search)
                    );
                },
                selectSubcategory(subcategory) {
                    this.selectedSubcategoryId = String(subcategory.id);
                    this.subcategorySearch = subcategory.name;
                    this.subcategoryDropdownOpen = false;
                    this.refreshEstimate();
                },
                resetSubcategorySearch() {
                    const sub = this.selectedSubcategory();
                    this.subcategorySearch = sub ? sub.name : '';
                },
                shippingCharge(weight) {
                    const baseCost = Number(this.settings.base_cost || 0);
                    const additionalWeightPrice = Number(this.settings.additional_weight_price || 0);

                    if (weight <= 0) {
                        return 0;
                    }

                    const roundedWeight = Math.max(0.5, Math.ceil(weight * 2) / 2);

                    if (roundedWeight === 0.5) {
                        return baseCost;
                    }

                    return baseCost + (Math.max(0, (roundedWeight - 0.5) * 2) * additionalWeightPrice);
                },
                round(value) {
                    return Math.round((Number(value || 0) + Number.EPSILON) * 100) / 100;
                },
                currencyFormatter() {
                    return new Intl.NumberFormat('en-IN', {
                        minimumFractionDigits: 2,
                        maximumFractionDigits: 2,
                    });
                },
                compactFormatter() {
                    return new Intl.NumberFormat('en-IN', {
                        minimumFractionDigits: 0,
                        maximumFractionDigits: 2,
                    });
                },
                formatWeight(value, fallback = 0.1) {
                    const numericValue = Number(value);
                    const weight = Number.isFinite(numericValue) && numericValue >= 0 ? numericValue : fallback;

                    return this.round(weight).toFixed(2).replace(/\.?0+$/, '');
                },
                shippingLabel(weight) {
                    return `Shipping(${this.formatWeight(weight)}kg)`;
                },
                refreshEstimate() {
                    const subcategory = this.selectedSubcategory();
                    this.weight = this.round(this.normalizeWeight(this.userWeight));

                    const itemTotalInr = Math.max(0, this.normalizeNumber(this.priceInr));
                    const itemPriceNpr = this.round(itemTotalInr * Number(this.settings.inr_rate || 1.6015));
                    const serviceFeePercent = Number(this.settings.service_fee_percent || 0);
                    const importPercent = Number(subcategory?.import_duty || 0);
                    const excisePercent = Number(subcategory?.excise_duty || 0);
                    const vatPercent = Number(subcategory?.vat || 0);
                    const baseDiscountAmount = this.round(itemPriceNpr * (this.currentDiscountPercent() / 100));
                    const additionalDiscountAmount = this.round(itemPriceNpr * Number(this.settings.additional_discount_percent || 0) / 100);
                    const discountAmount = this.round(baseDiscountAmount + additionalDiscountAmount);
                    const importDuty = this.round(itemPriceNpr * (importPercent / 100));
                    const exciseDuty = this.round(itemPriceNpr * (excisePercent / 100));
                    const serviceFee = this.round((itemPriceNpr + importDuty + exciseDuty) * (serviceFeePercent / 100));
                    const appliedDiscountAmount = this.discountApplied ? discountAmount : 0;
                    const vatableBase = Math.max(itemPriceNpr + importDuty + exciseDuty + serviceFee - appliedDiscountAmount, 0);
                    const vat = this.round(vatableBase * (vatPercent / 100));
                    const subtotal = this.round(itemPriceNpr + importDuty + exciseDuty + serviceFee + vat);
                    const shippingCharge = this.round(this.shippingCharge(this.effectiveWeight()));
                    const grossTotal = this.round(subtotal + shippingCharge);

                    if (discountAmount <= 0) {
                        this.discountApplied = false;
                    }

                    this.result = {
                        discount_percent: this.currentDiscountPercent(),
                        additional_discount_amount: additionalDiscountAmount,
                        additional_discount_percent: Number(this.settings.additional_discount_percent || 0),
                        base_discount_amount: baseDiscountAmount,
                        discount_amount: discountAmount,
                        excise_duty: exciseDuty,
                        excise_percent: excisePercent,
                        gross_total: grossTotal,
                        import_duty: importDuty,
                        import_percent: importPercent,
                        item_price_inr: itemTotalInr,
                        item_price_npr: itemPriceNpr,
                        service_fee: serviceFee,
                        service_fee_percent: serviceFeePercent,
                        shipping_charge: shippingCharge,
                        subtotal,
                        total_payable: grossTotal,
                        vat,
                        vat_percent: vatPercent,
                    };
                },
                formatInr(amount) {
                    return `₹${this.currencyFormatter().format(Number(amount || 0))}`;
                },
                formatNpr(amount) {
                    return `NPR ${this.currencyFormatter().format(Number(amount || 0))}`;
                },
                formatCompactNpr(amount) {
                    return `रु. ${this.compactFormatter().format(Number(amount || 0))}`;
                },
            };
        }

/* resources/views/account/cart.blade.php script 1 */
function cartPage(config) {
            return {
                animatedFrames: {},
                animatedTargets: {},
                animatedValues: {},
                animationDuration: 420,
                breakdownOpen: false,
                checkoutUrl: config.checkoutUrl,
                currency: 'NPR',
                discountApplied: false,
                inrRate: Number(config.pricingSettings?.inr_rate || 1.6),
                items: [],
                removeUrl: config.removeUrl,
                selectedItem: null,
                token: config.token,
                updateUrl: config.updateUrl,
                init() {
                    this.items = this.hydrateItems(config.items || []);
                    this.syncAnimatedTargets(true);
                },
                hydrateItems(items) {
                    return items
                        .filter((item) => item.order_flow === 'QUICK')
                        .map((item) => ({ ...item }));
                },
                round(value) {
                    return Math.round((Number(value || 0) + Number.EPSILON) * 100) / 100;
                },
                formatter() {
                    return new Intl.NumberFormat('en-IN', {
                        minimumFractionDigits: 2,
                        maximumFractionDigits: 2,
                    });
                },
                formatInr(amount) {
                    return `₹${this.formatter().format(Number(amount || 0))}`;
                },
                convertAmount(amount) {
                    const numericAmount = Number(amount || 0);

                    if (this.currency === 'INR') {
                        return this.inrRate > 0 ? numericAmount / this.inrRate : numericAmount;
                    }

                    return numericAmount;
                },
                formatMoney(amount) {
                    const numericAmount = this.convertAmount(amount);

                    if (this.currency === 'INR') {
                        return `₹${this.formatter().format(numericAmount)}`;
                    }

                    return `रु ${this.formatter().format(numericAmount)}`;
                },
                formatWeight(value, fallback = 0.5) {
                    const numericValue = Number(value);
                    const weight = Number.isFinite(numericValue) && numericValue >= 0 ? numericValue : fallback;

                    return this.round(weight).toFixed(2).replace(/\.?0+$/, '');
                },
                shippingLabel(weight) {
                    return `Shipping(${this.formatWeight(weight)}kg)`;
                },
                deliveryOriginalAmount() {
                    return this.currency === 'INR'
                        ? `₹${this.formatter().format(110 / this.inrRate)}`
                        : `रु ${this.formatter().format(110)}`;
                },
                lineItemTotalInr(item) {
                    return this.round(Number(item.price_inr || 0) * Number(item.quantity || 1));
                },
                animatedValue(key, target, instant = false) {
                    const normalizedTarget = this.round(target);
                    const currentTarget = this.animatedTargets[key];

                    if (currentTarget === undefined || Math.abs(currentTarget - normalizedTarget) > 0.009) {
                        this.animatedTargets[key] = normalizedTarget;
                        this.startValueAnimation(key, normalizedTarget, instant);
                    }

                    if (this.animatedValues[key] === undefined) {
                        this.animatedValues[key] = normalizedTarget;
                    }

                    return this.animatedValues[key];
                },
                animatedMoney(key, target, instant = false) {
                    return this.formatMoney(this.animatedValue(key, target, instant));
                },
                animatedInr(key, target, instant = false) {
                    return this.formatInr(this.animatedValue(key, target, instant));
                },
                startValueAnimation(key, target, instant = false) {
                    const activeFrame = this.animatedFrames[key];

                    if (activeFrame) {
                        cancelAnimationFrame(activeFrame);
                    }

                    if (instant) {
                        this.animatedValues[key] = target;
                        delete this.animatedFrames[key];

                        return;
                    }

                    const startValue = this.animatedValues[key] ?? target;

                    if (Math.abs(startValue - target) <= 0.009) {
                        this.animatedValues[key] = target;
                        delete this.animatedFrames[key];

                        return;
                    }

                    const startedAt = performance.now();
                    const step = (timestamp) => {
                        const progress = Math.min((timestamp - startedAt) / this.animationDuration, 1);
                        const easedProgress = 1 - Math.pow(1 - progress, 3);
                        const nextValue = startValue + ((target - startValue) * easedProgress);

                        this.animatedValues[key] = this.round(nextValue);

                        if (progress < 1) {
                            this.animatedFrames[key] = requestAnimationFrame(step);

                            return;
                        }

                        this.animatedValues[key] = target;
                        delete this.animatedFrames[key];
                    };

                    this.animatedFrames[key] = requestAnimationFrame(step);
                },
                syncAnimatedTargets(instant = false) {
                    const summary = this.visibleSummary();

                    this.animatedValue('summary.gross_total', summary.gross_total, instant);
                    this.animatedValue('summary.discount_amount', summary.discount_amount, instant);
                    this.animatedValue('summary.grand_total', summary.grand_total, instant);
                    this.animatedValue('summary.advance_payment', summary.advance_payment, instant);
                    this.animatedValue('summary.pending_payment', summary.pending_payment, instant);
                    this.animatedValue('summary.pay_bar_advance', summary.advance_payment, instant);

                    this.items.forEach((item) => {
                        this.animatedValue(`item.${item.item_key}.line_item_inr`, this.lineItemTotalInr(item), instant);
                        this.animatedValue(`item.${item.item_key}.gross_total`, this.visibleItemTotal(item), instant);
                    });

                    if (this.selectedItem) {
                        this.syncSelectedItemAnimations(this.selectedItem, instant);
                    }
                },
                syncSelectedItemAnimations(item, instant = false) {
                    this.animatedValue(`selected.${item.item_key}.line_item_inr`, this.lineItemTotalInr(item), instant);
                    this.animatedValue(`selected.${item.item_key}.price_npr`, item.breakdown.price_npr, instant);
                    this.animatedValue(`selected.${item.item_key}.service_fee`, item.breakdown.service_fee, instant);
                    this.animatedValue(`selected.${item.item_key}.import_duty`, item.breakdown.import_duty, instant);
                    this.animatedValue(`selected.${item.item_key}.vat`, this.visibleItemVat(item), instant);
                    this.animatedValue(`selected.${item.item_key}.subtotal`, this.visibleItemSubtotal(item), instant);
                    this.animatedValue(`selected.${item.item_key}.shipping_charge`, item.breakdown.shipping_charge, instant);
                    this.animatedValue(`selected.${item.item_key}.gross_total`, this.visibleItemTotal(item), instant);
                },
                quickDiscountAmount() {
                    return this.items.reduce((total, item) => {
                        return total + Number(item.breakdown.discount_amount || 0);
                    }, 0);
                },
                quickAdditionalDiscountAmount() {
                    return this.items.reduce((total, item) => {
                        return total + Number(item.breakdown.additional_discount_amount || 0);
                    }, 0);
                },
                hasDiamondExtraDiscount() {
                    return this.quickAdditionalDiscountAmount() > 0;
                },
                quickDiscountAmountLabel() {
                    const amount = this.quickDiscountAmount();

                    if (amount <= 0) {
                        return 'Discount unavailable';
                    }

                    return `${this.formatMoney(amount)} off`;
                },
                applySelectedDiscount() {
                    this.discountApplied = this.quickDiscountAmount() > 0;
                    this.syncAnimatedTargets();
                },
                removeDiscount() {
                    this.discountApplied = false;
                    this.syncAnimatedTargets();
                },
                checkoutItemKeys() {
                    return this.items
                        .filter((item) => item.payable)
                        .map((item) => item.item_key);
                },
                summary() {
                    return this.items.reduce((summary, item) => {
                        const grossTotal = Number(item.breakdown.gross_total || item.breakdown.grand_total || 0);
                        const discountAmount = this.discountApplied ? Number(item.breakdown.discount_amount || 0) : 0;
                        const finalTotal = Math.max(grossTotal - discountAmount, 0);

                        summary.discount_amount += discountAmount;
                        summary.gross_total += grossTotal;
                        summary.grand_total += finalTotal;
                        summary.advance_payment += finalTotal * 0.25;
                        summary.pending_payment += finalTotal * 0.75;

                        return summary;
                    }, {
                        advance_payment: 0,
                        discount_amount: 0,
                        grand_total: 0,
                        gross_total: 0,
                        pending_payment: 0,
                    });
                },
                visibleSummary() {
                    return this.items.reduce((summary, item) => {
                        const visibleGrossTotal = this.visibleItemTotal(item);
                        const discountAmount = this.discountApplied ? Number(item.breakdown.discount_amount || 0) : 0;

                        summary.discount_amount += discountAmount;
                        summary.gross_total += visibleGrossTotal;
                        summary.grand_total += visibleGrossTotal;
                        summary.advance_payment += visibleGrossTotal * 0.25;
                        summary.pending_payment += visibleGrossTotal * 0.75;

                        return summary;
                    }, {
                        advance_payment: 0,
                        discount_amount: 0,
                        grand_total: 0,
                        gross_total: 0,
                        pending_payment: 0,
                    });
                },
                visibleDiscountAmount(item) {
                    return this.discountApplied ? Number(item.breakdown.discount_amount || 0) : 0;
                },
                visibleItemVatBase(item) {
                    return Math.max(
                        Number(item.breakdown.price_npr || 0)
                        + Number(item.breakdown.import_duty || 0)
                        + Number(item.breakdown.excise_duty || 0)
                        + Number(item.breakdown.service_fee || 0)
                        - this.visibleDiscountAmount(item),
                        0,
                    );
                },
                visibleItemVat(item) {
                    if (this.discountApplied) {
                        return Number(item.breakdown.vat || 0);
                    }

                    return this.round(
                        this.visibleItemVatBase(item) * (Number(item.breakdown.vat_percent || 0) / 100),
                    );
                },
                visibleItemSubtotal(item) {
                    if (this.discountApplied) {
                        return this.itemSubtotal(item);
                    }

                    return this.round(
                        Number(item.breakdown.price_npr || 0)
                        + Number(item.breakdown.import_duty || 0)
                        + Number(item.breakdown.excise_duty || 0)
                        + Number(item.breakdown.service_fee || 0)
                        + this.visibleItemVat(item),
                    );
                },
                visibleItemTotal(item) {
                    if (this.discountApplied) {
                        return this.itemFinalTotal(item);
                    }

                    return this.round(this.visibleItemSubtotal(item) + Number(item.breakdown.shipping_charge || 0));
                },
                itemSubtotal(item) {
                    const grossTotal = this.itemFinalTotal(item);
                    const shippingCharge = Number(item.breakdown.shipping_charge || 0);

                    return Math.max(grossTotal - shippingCharge, 0);
                },
                itemFinalTotal(item) {
                    const grossTotal = Number(item.breakdown.gross_total || item.breakdown.grand_total || 0);
                    const discountAmount = this.discountApplied ? Number(item.breakdown.discount_amount || 0) : 0;

                    return Math.max(grossTotal - discountAmount, 0);
                },
                openBreakdown(item) {
                    this.selectedItem = item;
                    this.syncSelectedItemAnimations(item, true);
                    this.breakdownOpen = true;
                },
                closeBreakdown() {
                    this.breakdownOpen = false;
                },
                async changeQuantity(item, delta) {
                    const nextQuantity = Math.max(1, Number(item.quantity || 1) + delta);
                    const response = await fetch(this.updateUrl, {
                        method: 'POST',
                        headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'X-CSRF-TOKEN': this.token,
                        },
                        body: JSON.stringify({
                            item_key: item.item_key,
                            quantity: nextQuantity,
                        }),
                    });
                    const payload = await response.json();

                    if (payload.success) {
                        this.items = this.hydrateItems(payload.items || []);
                        this.removeDiscount();

                        if (this.selectedItem && this.selectedItem.item_key === item.item_key) {
                            this.selectedItem = this.items.find((entry) => entry.item_key === item.item_key) || null;
                        }

                        this.syncAnimatedTargets();
                    }
                },
                async removeItem(itemKey) {
                    const result = await window.merowishConfirm({
                        confirmButtonColor: '#e11d48',
                        confirmButtonText: 'Delete Item',
                        text: 'Remove this item from your cart?',
                        title: 'Delete item?',
                    });

                    if (! result.isConfirmed) {
                        return;
                    }

                    const response = await fetch(this.removeUrl, {
                        method: 'POST',
                        headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'X-CSRF-TOKEN': this.token,
                        },
                        body: JSON.stringify({
                            item_key: itemKey,
                        }),
                    });
                    const payload = await response.json();

                    if (payload.success) {
                        this.items = this.hydrateItems(payload.items || []);
                        this.removeDiscount();

                        if (this.selectedItem && this.selectedItem.item_key === itemKey) {
                            this.closeBreakdown();
                            this.selectedItem = null;
                        }

                        this.syncAnimatedTargets();
                    }
                },
            };
        }

/* resources/views/account/myshipments.blade.php script 1 */
function shipmentsPage(config) {
            return {
                activeStatus: 'All',
                breakdownOpen: false,
                breakdownOrder: null,
                breakdownCurrency: 'NPR',
                inrRate: Number(config.pricingSettings?.inr_rate || 1.6),
                trackingOpen: false,
                trackingOrder: null,
                visibleCount: 10,
                orders: config.orders ?? [],
                statusOptions: config.statusOptions ?? [],
                iconMap: {
                    'All': 'fa-list',
                    'Order Created': 'fa-clipboard-list',
                    'Quotation Received': 'fa-file-invoice',
                    'Order Approved': 'fa-check-circle',
                    'Order Cancelled': 'fa-ban',
                    'Incoming Shipment': 'fa-truck',
                    'Arrived at India Warehouse': 'fa-warehouse',
                    'Arrived at Nepal Warehouse': 'fa-warehouse',
                    'Custom Clearance': 'fa-passport',
                    'Shipped': 'fa-shipping-fast',
                    'Delivered': 'fa-box-open',
                    'Wrong Product Received': 'fa-exclamation-triangle',
                    'Return to Seller': 'fa-undo-alt',
                    'Delivery Delayed': 'fa-clock',
                    'Delivery Failed': 'fa-times-circle',
                    'Undelivered Returning': 'fa-rotate-left',
                    'Custom Hold': 'fa-pause-circle',
                    'Return Requested': 'fa-question-circle',
                    'Return Received': 'fa-check-double',
                },
                statusFilters() {
                    const unique = [];

                    this.statusOptions.forEach((label) => {
                        if (!unique.includes(label)) {
                            unique.push(label);
                        }
                    });

                    return [{
                        label: 'All',
                        icon: this.statusIcon('All')
                    }, ...unique.map((label) => ({
                        label,
                        icon: this.statusIcon(label),
                    }))];
                },
                formatMoney(amount) {
                    const numericAmount = Number(amount || 0);

                    return `NPR ${numericAmount.toFixed(2)}`;
                },
                convertBreakdownAmount(amount) {
                    const numericAmount = Number(amount || 0);

                    if (this.breakdownCurrency === 'INR') {
                        return this.inrRate > 0 ? numericAmount / this.inrRate : numericAmount;
                    }

                    return numericAmount;
                },
                formatBreakdownMoney(amount) {
                    const numericAmount = this.convertBreakdownAmount(amount);

                    return `${this.breakdownCurrency} ${numericAmount.toFixed(2)}`;
                },
                formatInrBreakdownMoney(amount) {
                    return Number(amount || 0).toFixed(2);
                },
                itemTotalInInr(order) {
                    const directInrAmount = Number(order?.breakdown?.price_inr || 0);

                    if (directInrAmount > 0) {
                        return directInrAmount;
                    }

                    const nprAmount = Number(order?.breakdown?.price_npr || 0);

                    if (nprAmount > 0 && this.inrRate > 0) {
                        return nprAmount / this.inrRate;
                    }

                    return 0;
                },
                formatNprBreakdownMoney(amount) {
                    const numericAmount = Number(amount || 0);

                    return `NPR ${numericAmount.toFixed(2)}`;
                },
                round(value) {
                    return Math.round((Number(value || 0) + Number.EPSILON) * 100) / 100;
                },
                formatWeight(value, fallback = 0.5) {
                    const numericValue = Number(value);
                    const weight = Number.isFinite(numericValue) && numericValue >= 0 ? numericValue : fallback;

                    return this.round(weight).toFixed(2).replace(/\.?0+$/, '');
                },
                shippingLabel(weight, fallback = 0.5) {
                    return `Shipping(${this.formatWeight(weight, fallback)}kg)`;
                },
                breakdownSubtotal(order) {
                    return Math.max(
                        Number(order.breakdown.final_amount || order.breakdown.grand_total || 0) -
                        Number(order.breakdown.shipping_charge || 0),
                        0,
                    );
                },
                statusIcon(label) {
                    return this.iconMap[label] ?? 'fa-circle-info';
                },
                setStatus(label) {
                    this.activeStatus = label;
                    this.visibleCount = 10;
                },
                filteredOrders() {
                    if (this.activeStatus === 'All') {
                        return this.orders;
                    }

                    return this.orders.filter((order) => order.status_label === this.activeStatus);
                },
                visibleOrders() {
                    return this.filteredOrders().slice(0, this.visibleCount);
                },
                canLoadMore() {
                    return this.visibleCount < this.filteredOrders().length;
                },
                loadMore() {
                    this.visibleCount += 10;
                },
                openTrackSheet(order) {
                    this.trackingOrder = order;
                    this.breakdownOrder = null;
                    this.breakdownOpen = false;
                    this.trackingOpen = true;
                },
                openBreakdown(order) {
                    this.breakdownOrder = order;
                    this.trackingOrder = null;
                    this.trackingOpen = false;
                    this.breakdownOpen = true;
                },
                closeAllSheets() {
                    this.breakdownOpen = false;
                    this.breakdownOrder = null;
                    this.trackingOpen = false;
                    this.trackingOrder = null;
                },
                closeTrackSheet() {
                    this.trackingOpen = false;
                    this.trackingOrder = null;
                },
                async confirmCancel(event) {
                    const result = await window.merowishConfirm({
                        confirmButtonText: 'Cancel Order',
                        text: 'Are you sure you want to cancel this order?',
                        title: 'Cancel this order?',
                    });

                    if (result.isConfirmed) {
                        event.target.submit();
                    }
                },
                trackingItemsLabel(order) {
                    const items = Array.isArray(order.display_item_names) && order.display_item_names.length > 0 ?
                        order.display_item_names.join(', ') :
                        order.display_product_name;

                    return `Items: ${items}`;
                },
                timelineFor(order) {
                    if (Array.isArray(order.history) && order.history.length > 0) {
                        return order.history.map((item, index) => {
                            const isLatest = index === order.history.length - 1;
                            return {
                                current: isLatest,
                                date: item.date,
                                icon: this.statusIcon(item.label),
                                key: `history-${index}`,
                                label: item.label,
                            };
                        });
                    }

                    const latestStatusLabel = order.status_label || 'Order Update';
                    const latestStep = {
                        current: true,
                        date: order.subtitle,
                        icon: this.statusIcon(latestStatusLabel),
                        key: 'latest',
                        label: latestStatusLabel,
                    };
                    const createdStep = {
                        current: latestStatusLabel === 'Order Created',
                        date: order.order_date,
                        icon: this.statusIcon('Order Created'),
                        key: 'created',
                        label: 'Order Created',
                    };

                    if (latestStatusLabel === 'Order Created') {
                        return [createdStep];
                    }

                    return [createdStep, latestStep];
                },
            };
        }

/* resources/views/account/referrals.blade.php script 1 */
function referralDashboard(referralLink, referralCode) {
            return {
                emailUrl: `mailto:?subject=${encodeURIComponent('Join Merowish with my referral code')}&body=${encodeURIComponent(`Use my code ${referralCode} and sign up here: ${referralLink}`)}`,
                facebookUrl: `https://www.facebook.com/sharer/sharer.php?u=${encodeURIComponent(referralLink)}`,
                messengerUrl: `https://www.facebook.com/dialog/send?link=${encodeURIComponent(referralLink)}&app_id=87741124305&redirect_uri=${encodeURIComponent(referralLink)}`,
                referralCode,
                referralLink,
                async copyCode() {
                    await this.copy(this.referralCode, 'Referral code copied.');
                },
                async copyLink() {
                    await this.copy(this.referralLink, 'Referral link copied.');
                },
                async copy(value, successMessage) {
                    try {
                        await navigator.clipboard.writeText(value);
                        successToast(successMessage);
                    } catch (error) {
                        errorToast('Unable to copy right now.');
                    }
                },
                async nativeShare() {
                    if (navigator.share) {
                        try {
                            await navigator.share({
                                text: `Use my Merowish referral code ${this.referralCode}`,
                                title: 'Join Merowish',
                                url: this.referralLink,
                            });
                        } catch (error) {
                        }

                        return;
                    }

                    await this.copyLink();
                },
            };
        }

/* resources/views/account/userprofile.blade.php script 1 */
function profilePage(config) {
            return {
                activeSheet: null,
                addressForm: {},
                addressSaving: false,
                addresses: config.addresses,
                areas: config.areas,
                areaOptionsByRegion: {},
                cities: config.cities,
                countries: config.countries,
                csrfToken: config.csrfToken,
                defaultCountryId: config.defaultCountryId,
                editingAddressId: null,
                initialLocation: config.initialLocation,
                regions: config.regions,
                resolvedTheme: window.merowishTheme.current(),
                routes: config.routes,
                userDefaults: config.userDefaults,
                validationErrors: {},

                boot() {
                    this.resetAddressForm();

                    window.addEventListener('merowish-theme-changed', (event) => {
                        this.resolvedTheme = event.detail.resolvedTheme;
                    });
                },

                addressDisplayLine(address) {
                    return [address.profile_location_line, address.address_line_2, address.landmark]
                        .filter((value) => value !== null && String(value).trim() !== '')
                        .join(', ');
                },

                addressIcon(label) {
                    const normalizedLabel = String(label || '').toLowerCase();

                    if (normalizedLabel.includes('work')) {
                        return 'fas fa-briefcase';
                    }

                    if (normalizedLabel.includes('other')) {
                        return 'fas fa-location-dot';
                    }

                    return 'fas fa-home';
                },

                addressUrl(addressId) {
                    return `${this.routes.addressBase}/${addressId}`;
                },

                async backToAddressList() {
                    this.validationErrors = {};
                    this.activeSheet = 'addresses';
                    this.addressSaving = false;
                },

                closeActiveSheet() {
                    this.activeSheet = null;
                    this.validationErrors = {};
                    this.addressSaving = false;
                },

                copyField(value) {
                    navigator.clipboard.writeText(String(value || '')).then(() => {
                        this.toast('success', 'Copied to clipboard.');
                    }).catch(() => {
                        this.toast('error', 'Unable to copy right now.');
                    });
                },

                defaultAddress() {
                    return this.addresses.find((address) => address.is_default) || this.addresses[0] || null;
                },

                filteredCities() {
                    return this.cities.filter((city) => city.region_id === this.addressForm.region_id);
                },

                filteredAreas() {
                    if (this.addressForm.areaLoading) {
                        return [];
                    }

                    const regionId = Number(this.addressForm.region_id || 0);
                    const query = this.normalizeAreaSearch(this.addressForm.areaSearch);

                    return this.areas
                        .filter((area) => Number(area.region_id || 0) === regionId)
                        .filter((area) => query === '' || this.normalizeAreaSearch(area.search || area.label || '').includes(query))
                        .slice(0, 50);
                },

                filteredRegions() {
                    return this.regions.filter((region) => region.country_id === this.defaultCountryId);
                },

                flattenedValidationErrors() {
                    return Object.values(this.validationErrors).flat();
                },

                heroLocation() {
                    const address = this.defaultAddress();

                    if (! address) {
                        return this.initialLocation;
                    }

                    return String(address.profile_location_line || '').trim() || this.initialLocation;
                },

                openAddressForm(addressId = null) {
                    this.validationErrors = {};
                    this.editingAddressId = addressId;

                    if (addressId === null) {
                        this.resetAddressForm();
                    } else {
                        const selectedAddress = this.addresses.find((address) => Number(address.id) === Number(addressId));

                        if (! selectedAddress) {
                            this.toast('error', 'Address not found.');

                            return;
                        }

                        this.addressForm = {
                            addressType: selectedAddress.label.toUpperCase() === 'WORK PLACE' ? 'WORK PLACE' : (selectedAddress.label.toUpperCase() === 'OTHER' ? 'OTHER' : 'HOME'),
                            address_line_1: selectedAddress.address_line_1,
                            address_line_2: selectedAddress.address_line_2,
                            areaDropdownOpen: false,
                            areaLoadFailed: false,
                            areaLoading: false,
                            areaSearch: selectedAddress.city_area_name || selectedAddress.city_name || '',
                            area_id: selectedAddress.area_id,
                            city: Number(selectedAddress.city),
                            country: this.defaultCountryId,
                            default_address: Boolean(selectedAddress.is_default),
                            landmark: selectedAddress.landmark,
                            name: selectedAddress.name,
                            phone_number: selectedAddress.phone,
                            region_id: Number(selectedAddress.region_id),
                        };
                    }

                    this.activeSheet = 'address-form';
                },

                openAddressSheet() {
                    this.validationErrors = {};
                    this.activeSheet = 'addresses';
                },

                normalizeAreaSearch(value) {
                    return String(value || '')
                        .toLowerCase()
                        .replace(/[^a-z0-9]+/g, ' ')
                        .trim();
                },

                async loadAddressAreaOptions({ resetSelection = true } = {}) {
                    const regionId = Number(this.addressForm.region_id || 0);

                    if (resetSelection) {
                        this.addressForm.city = 0;
                        this.addressForm.area_id = null;
                        this.addressForm.areaSearch = '';
                    }

                    this.addressForm.areaDropdownOpen = true;
                    this.addressForm.areaLoadFailed = false;

                    if (regionId <= 0) {
                        this.areas = [];
                        this.addressForm.areaLoading = false;

                        return;
                    }

                    if (this.areaOptionsByRegion[regionId]) {
                        this.areas = this.areaOptionsByRegion[regionId];
                        this.addressForm.areaLoading = false;

                        return;
                    }

                    this.addressForm.areaLoading = true;

                    try {
                        const url = new URL(this.routes.cityAreas, window.location.origin);
                        url.searchParams.set('region_id', String(regionId));

                        const response = await fetch(url.toString(), {
                            headers: {
                                Accept: 'application/json',
                                'X-Requested-With': 'XMLHttpRequest',
                            },
                        });

                        if (! response.ok) {
                            throw new Error('Unable to load city / area.');
                        }

                        const payload = await response.json();
                        const options = Array.isArray(payload.data) ? payload.data : [];

                        this.areaOptionsByRegion[regionId] = options;
                        this.areas = options;
                        this.addressForm.areaLoading = false;
                    } catch (error) {
                        this.areas = [];
                        this.addressForm.areaLoading = false;
                        this.addressForm.areaLoadFailed = true;
                    }
                },

                openAddressAreaDropdown() {
                    this.addressForm.areaDropdownOpen = true;

                    if (! this.addressForm.areaLoading) {
                        this.loadAddressAreaOptions({ resetSelection: false });
                    }
                },

                searchAddressAreas() {
                    this.addressForm.areaDropdownOpen = true;
                    this.addressForm.city = 0;
                    this.addressForm.area_id = null;

                    if (! this.addressForm.areaLoading) {
                        this.loadAddressAreaOptions({ resetSelection: false });
                    }
                },

                async removeAddress(addressId) {
                    const result = await window.merowishConfirm({
                        confirmButtonColor: '#e11d48',
                        confirmButtonText: 'Delete Address',
                        text: 'Remove this address from your saved address book?',
                        title: 'Delete address?',
                    });

                    if (! result.isConfirmed) {
                        return;
                    }

                    const formData = new FormData();
                    formData.append('_method', 'DELETE');

                    try {
                        const payload = await this.sendAddressRequest(this.addressUrl(addressId), formData);
                        this.updateAddresses(payload.addresses || []);
                        this.toast('success', payload.message || 'Address removed successfully.');
                    } catch (error) {
                        this.toast('error', error.message || 'Unable to remove the address.');
                    }
                },

                previewAddresses() {
                    return this.addresses.slice(0, 2);
                },

                resetAddressForm() {
                    this.editingAddressId = null;
                    this.addressForm = {
                        addressType: 'HOME',
                        address_line_1: '',
                        address_line_2: '',
                        areaDropdownOpen: false,
                        areaLoadFailed: false,
                        areaLoading: false,
                        areaSearch: '',
                        area_id: null,
                        city: 0,
                        country: this.defaultCountryId,
                        default_address: this.addresses.length === 0,
                        landmark: '',
                        name: this.userDefaults.name,
                        phone_number: this.userDefaults.mobileNumber,
                        region_id: 0,
                    };
                },

                selectedAreaLabel() {
                    if (String(this.addressForm.areaSearch || '').trim() !== '') {
                        return this.addressForm.areaSearch;
                    }

                    const selectedArea = this.addressForm.area_id
                        ? this.areas.find((area) => Number(area.area_id || area.id || 0) === Number(this.addressForm.area_id))
                        : this.areas.find((area) => area.city_only && Number(area.city_id) === Number(this.addressForm.city));

                    return selectedArea ? selectedArea.label : '';
                },

                selectArea(area) {
                    this.addressForm.area_id = area.area_id ? Number(area.area_id) : null;
                    this.addressForm.city = Number(area.city_id);
                    this.addressForm.areaSearch = area.label;
                    this.addressForm.areaDropdownOpen = false;
                    this.addressForm.areaLoading = false;
                },

                async saveAddress() {
                    this.addressSaving = true;
                    this.validationErrors = {};
                    const isEditing = this.editingAddressId !== null;

                    const formData = new FormData();
                    formData.append('addressType', this.addressForm.addressType);
                    formData.append('name', this.addressForm.name);
                    formData.append('phone_number', this.addressForm.phone_number);
                    formData.append('address_line_1', this.addressForm.address_line_1);
                    formData.append('address_line_2', this.addressForm.address_line_2);
                    formData.append('country', String(this.addressForm.country));
                    formData.append('region_id', String(this.addressForm.region_id));
                    formData.append('city', String(this.addressForm.city));
                    formData.append('area_id', this.addressForm.area_id ? String(this.addressForm.area_id) : '');
                    formData.append('landmark', this.addressForm.landmark);

                    if (this.addressForm.default_address) {
                        formData.append('default_address', '1');
                    }

                    let url = this.routes.addressBase;

                    if (this.editingAddressId !== null) {
                        formData.append('_method', 'PUT');
                        url = this.addressUrl(this.editingAddressId);
                    }

                    try {
                        const payload = await this.sendAddressRequest(url, formData);
                        this.updateAddresses(payload.addresses || []);
                        this.addressSaving = false;
                        this.validationErrors = {};
                        this.activeSheet = 'addresses';
                        this.resetAddressForm();
                        this.toast('success', payload.message || (isEditing ? 'Address updated successfully.' : 'Address saved successfully.'));
                    } catch (error) {
                        this.addressSaving = false;

                        if (error.validationErrors) {
                            this.validationErrors = error.validationErrors;

                            return;
                        }

                        this.toast('error', error.message || 'Unable to save the address.');
                    }
                },

                async sendAddressRequest(url, formData) {
                    const response = await fetch(url, {
                        body: formData,
                        headers: {
                            Accept: 'application/json',
                            'X-CSRF-TOKEN': this.csrfToken,
                            'X-Requested-With': 'XMLHttpRequest',
                        },
                        method: 'POST',
                    });
                    const payload = await response.json().catch(() => ({}));

                    if (! response.ok) {
                        if (response.status === 422) {
                            throw {
                                message: payload.message || 'Please fix the highlighted fields.',
                                validationErrors: payload.errors || {},
                            };
                        }

                        throw new Error(payload.message || 'Request failed.');
                    }

                    return payload;
                },

                async setDefaultAddress(addressId) {
                    const payload = await this.sendAddressRequest(`${this.addressUrl(addressId)}/default`, new FormData()).catch((error) => {
                        this.toast('error', error.message || 'Unable to update the default address.');

                        return null;
                    });

                    if (! payload) {
                        return;
                    }

                    this.updateAddresses(payload.addresses || []);
                    this.toast('success', payload.message || 'Default address updated.');
                },

                toast(type, message) {
                    if (type === 'success' && typeof successToast === 'function') {
                        successToast(message);

                        return;
                    }

                    if (type === 'error' && typeof errorToast === 'function') {
                        errorToast(message);
                    }
                },

                toggleProfileDarkMode() {
                    window.merowishTheme.apply(this.resolvedTheme === 'dark' ? 'light' : 'dark');
                },

                updateAddresses(addresses) {
                    this.addresses = addresses;

                    if (this.addresses.length === 0) {
                        this.resetAddressForm();
                    }
                },
            };
        }

/* resources/views/components/merowish/main-header.blade.php script 1 */
document.addEventListener('DOMContentLoaded', function () {
                document.querySelectorAll('[data-merowish-back-link]').forEach(function (backLink) {
                    const previousPage = sessionStorage.getItem('previousPage');
                    const fallbackUrl = backLink.getAttribute('href');

                    if (document.referrer && history.length > 1 && previousPage !== window.location.href) {
                        backLink.setAttribute('href', 'javascript:history.back()');
                    } else {
                        backLink.setAttribute('href', fallbackUrl);
                    }

                    sessionStorage.setItem('previousPage', window.location.href);
                });
            });

/* resources/views/layouts/merowish-redesign.blade.php script 2 */
document.addEventListener('DOMContentLoaded', function () {
                (async function () {
                    try {
                        const waitForPwa = async () => new Promise((resolve) => {
                            if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                                resolve();
                                return;
                            }
                            const iv = setInterval(() => {
                                if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                                    clearInterval(iv);
                                    resolve();
                                }
                            }, 100);
                        });

                        await waitForPwa();

                        if (Notification.permission === 'granted') {
                            await window.merowishPwa.syncFirebaseTokenForBrowser();
                        } else if (Notification.permission === 'default') {
                            await window.merowishPwa.requestNotificationPermission();
                        }
                    } catch (e) {
                        // ignore
                    }
                })();
            });

/* resources/views/layouts/merowish-redesign.blade.php script 3 */
(function () {
            const storageKey = 'merowish-theme';

            function normalizeSelectedTheme(theme) {
                return ['light', 'dark'].includes(theme) ? theme : 'light';
            }

            const selectedTheme = normalizeSelectedTheme(localStorage.getItem('merowish-theme'));

            localStorage.setItem(storageKey, selectedTheme);
            document.documentElement.dataset.theme = selectedTheme;
            document.documentElement.classList.toggle('dark', selectedTheme === 'dark');
            document.documentElement.style.colorScheme = selectedTheme;
            document.querySelector('meta[name="theme-color"]')?.setAttribute('content', selectedTheme === 'dark' ? '#020617' : '#ffffff');
        }());

/* resources/views/layouts/merowish.blade.php script 2 */
document.addEventListener('DOMContentLoaded', function () {
                (async function () {
                    try {
                        const waitForPwa = async () => new Promise((resolve) => {
                            if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                                resolve();
                                return;
                            }
                            const iv = setInterval(() => {
                                if (typeof window.merowishPwa?.syncFirebaseTokenForBrowser === 'function') {
                                    clearInterval(iv);
                                    resolve();
                                }
                            }, 100);
                        });

                        await waitForPwa();

                        if (Notification.permission === 'granted') {
                            await window.merowishPwa.syncFirebaseTokenForBrowser();
                        } else if (Notification.permission === 'default') {
                            await window.merowishPwa.requestNotificationPermission();
                        }
                    } catch (e) {
                        // ignore
                    }
                })();
            });

/* resources/views/layouts/merowish.blade.php script 5 */
function googleTranslateElementInit() {
            new google.translate.TranslateElement({
                pageLanguage: 'en',
                includedLanguages: 'en,ne',
                autoDisplay: false
            }, 'google_translate_element');
        }

        document.addEventListener('DOMContentLoaded', function () {
            const selectedLanguage = localStorage.getItem('selectedLanguage') || 'en';

            function applyStoredLanguage() {
                const languageSelect = document.querySelector('select.goog-te-combo');

                if (languageSelect) {
                    languageSelect.value = selectedLanguage;
                    languageSelect.dispatchEvent(new Event('change'));
                } else {
                    setTimeout(applyStoredLanguage, 500);
                }
            }

            applyStoredLanguage();
        });

/* resources/views/pages/live-chat.blade.php script 2 */
const menuIcon = document.getElementById('menuIcon');
    const backdrop = document.getElementById('backdrop');
    const contactContainer = document.getElementById('contact-container');

    function toggleContactContainer() {
        contactContainer.classList.toggle('show');
        backdrop.classList.toggle('show');
        menuIcon.classList.toggle('open');
    }

    function openZapierChat() {
        const chatbot = document.querySelector('zapier-interfaces-chatbot-embed');
        if (chatbot && chatbot.shadowRoot) {
            const button = chatbot.shadowRoot.querySelector('button');
            if (button) {
                button.click();
                return;
            }
        }
        console.log('Zapier chatbot is loading...');
    }

    menuIcon?.addEventListener('click', toggleContactContainer);
    backdrop?.addEventListener('click', toggleContactContainer);
    document.querySelectorAll('[data-live-chat-toggle-contact]').forEach((trigger) => {
        trigger.addEventListener('click', toggleContactContainer);
    });
    document.querySelectorAll('[data-hide-on-error]').forEach((image) => {
        image.addEventListener('error', () => {
            image.style.opacity = '0';
            image.style.visibility = 'hidden';
        });
    });

/* resources/views/layouts/merowish-redesign.blade.php layout shell */
window.merowishTheme = (() => {
            const storageKey = 'merowish-theme';

            function normalizeSelectedTheme(theme) {
                return ['light', 'dark'].includes(theme) ? theme : 'light';
            }

            function currentSelection() {
                return normalizeSelectedTheme(localStorage.getItem(storageKey));
            }

            function current() {
                return currentSelection();
            }

            function state() {
                const selectedTheme = currentSelection();

                return {
                    resolvedTheme: selectedTheme,
                    selectedTheme,
                };
            }

            function apply(theme) {
                const selectedTheme = normalizeSelectedTheme(theme);
                document.documentElement.dataset.theme = selectedTheme;
                document.documentElement.classList.toggle('dark', selectedTheme === 'dark');
                document.documentElement.style.colorScheme = selectedTheme;
                localStorage.setItem(storageKey, selectedTheme);
                document.querySelector('meta[name="theme-color"]')?.setAttribute('content', selectedTheme === 'dark' ? '#020617' : '#ffffff');
                window.dispatchEvent(new CustomEvent('merowish-theme-changed', {
                    detail: {
                        resolvedTheme: selectedTheme,
                        selectedTheme,
                    },
                }));
            }

            function toggle() {
                apply(currentSelection() === 'dark' ? 'light' : 'dark');
            }

            function iconFor(theme) {
                return theme === 'dark' ? 'fa-moon' : 'fa-sun';
            }

            function labelFor(theme) {
                return theme === 'dark' ? 'Dark' : 'Light';
            }

            return {
                apply,
                current,
                currentSelection,
                iconFor,
                labelFor,
                state,
                toggle,
            };
        })();

        window.merowishPip = (() => {
            const pipContainer = document.getElementById('merowishPipContainer');
            const closeButton = document.getElementById('merowishPipClose');

            if (! pipContainer || ! closeButton) {
                return {};
            }

            let isDragging = false;
            let offsetX = 0;
            let offsetY = 0;

            function pointerPosition(event) {
                const source = event.touches?.[0] || event;

                return {
                    x: source.clientX,
                    y: source.clientY,
                };
            }

            function startDrag(event) {
                if (event.target === closeButton) {
                    return;
                }

                const pointer = pointerPosition(event);
                const rect = pipContainer.getBoundingClientRect();
                isDragging = true;
                offsetX = pointer.x - rect.left;
                offsetY = pointer.y - rect.top;
                pipContainer.style.cursor = 'grabbing';
            }

            function drag(event) {
                if (! isDragging) {
                    return;
                }

                event.preventDefault();
                const pointer = pointerPosition(event);
                pipContainer.style.left = `${pointer.x - offsetX}px`;
                pipContainer.style.top = `${pointer.y - offsetY}px`;
                pipContainer.style.bottom = 'auto';
            }

            function stopDrag() {
                isDragging = false;
                pipContainer.style.cursor = 'grab';
            }

            function close() {
                pipContainer.classList.add('is-closing');
                setTimeout(() => {
                    pipContainer.style.display = 'none';
                }, 1000);
            }

            pipContainer.addEventListener('mousedown', startDrag);
            pipContainer.addEventListener('touchstart', startDrag, { passive: true });
            document.addEventListener('mousemove', drag);
            document.addEventListener('touchmove', drag, { passive: false });
            document.addEventListener('mouseup', stopDrag);
            document.addEventListener('touchend', stopDrag);
            closeButton.addEventListener('click', close);

            setTimeout(() => {
                pipContainer.classList.add('visible', 'slide-in');
            }, 3000);

            setTimeout(close, 30000);

            return { close };
        })();
            window.merowishConfirm = function merowishConfirm(options = {}) {
                return Swal.fire({
                    background: document.documentElement.dataset.theme === 'dark' ? '#0f172a' : '#ffffff',
                    cancelButtonColor: '#cbd5e1',
                    cancelButtonText: options.cancelButtonText || 'Cancel',
                    confirmButtonColor: options.confirmButtonColor || '#4f46e5',
                    confirmButtonText: options.confirmButtonText || 'Confirm',
                    customClass: {
                        actions: 'gap-2',
                        cancelButton: '!rounded-full !px-4 !py-2 !text-sm !font-black !text-slate-700',
                        confirmButton: '!rounded-full !px-4 !py-2 !text-sm !font-black',
                        icon: '!scale-75 md:!scale-90',
                        popup: '!w-[min(92vw,24rem)] !rounded-[24px] !px-5 !py-5 !shadow-[0_24px_60px_rgba(15,23,42,0.18)]',
                        title: '!text-lg !font-black md:!text-xl',
                    },
                    icon: options.icon || 'warning',
                    reverseButtons: true,
                    showCancelButton: true,
                    text: options.text || '',
                    title: options.title || 'Please confirm',
                });
            };

        function merowishLayoutShell() {
            return {
                appPromotionPlatform: 'desktop',
                appPromotionVisible: false,
                createOrderMenuOpen: false,
                notificationPermission: 'default',
                notificationSheetOpen: false,
                notificationsEnabled: false,
                notificationsSupported: false,
                pwaInstallState: {
                    installMethod: 'hidden',
                    installStatus: 'hidden',
                    isInstalled: false,
                    canInstall: false,
                    isIos: false,
                    isIosSafari: false,
                    isPromptOpen: false,
                    isSnoozed: false,
                    manualInstallOnly: false,
                    supportsServiceWorker: false,
                },
                resolvedTheme: 'light',
                selectedTheme: 'light',
                boot() {
                    this.syncTheme(window.merowishTheme.state());
                    this.syncAppPromotion();
                    this.syncNotificationState();
                    this.syncPwaInstallState(window.merowishPwa?.getState?.() ?? null);
                    this.syncPageScrollLock();

                    window.addEventListener('merowish-theme-changed', (event) => {
                        this.syncTheme(event.detail);
                    });

                    window.addEventListener('merowish-pwa-state-changed', (event) => {
                        this.syncPwaInstallState(event.detail);
                    });

                    window.addEventListener('merowish-notification-state-changed', () => {
                        this.syncNotificationState();
                    });

                    window.addEventListener('merowish-open-notifications', () => {
                        this.openNotificationSheet();
                    });

                    window.addEventListener('keydown', (event) => {
                        if (event.key === 'Escape') {
                            this.closeCreateOrderMenu();
                        }
                    });

                    window.addEventListener('resize', () => {
                        if (window.innerWidth >= 1024) {
                            this.closeCreateOrderMenu();
                        }

                        this.syncPageScrollLock();
                    });
                },
                closeCreateOrderMenu() {
                    this.createOrderMenuOpen = false;
                    this.syncPageScrollLock();
                },
                detectAppPromotionPlatform() {
                    const userAgent = navigator.userAgent || '';
                    const platform = navigator.userAgentData?.platform || navigator.platform || '';
                    const isModernIpad = /Mac/i.test(platform) && navigator.maxTouchPoints > 1;

                    if (/android/i.test(userAgent)) {
                        return 'android';
                    }

                    if (/iPad|iPhone|iPod/i.test(userAgent) || isModernIpad) {
                        return 'ios';
                    }

                    if (/Mobi|Mobile|Tablet/i.test(userAgent)) {
                        return 'mobile';
                    }

                    return 'desktop';
                },
                dismissAppPromotion() {
                    this.appPromotionVisible = false;

                    try {
                        sessionStorage.setItem('merowish-app-promotion-dismissed', 'true');
                    } catch (error) {
                        // The promotion remains dismissed for the current page when storage is unavailable.
                    }
                },
                closeNotificationSheet() {
                    this.notificationSheetOpen = false;
                    this.syncPageScrollLock();
                },
                openCreateOrderMenu() {
                    this.closeNotificationSheet();
                    this.createOrderMenuOpen = true;
                    this.syncPageScrollLock();
                },
                dismissInstallPromptForDay() {
                    window.merowishPwa?.dismissForDay?.();
                    this.toast('success', 'Install reminder paused for 24 hours.');
                },
                async handleNotificationAction() {
                    if (! this.notificationsSupported) {
                        return;
                    }

                    if (this.notificationPermission === 'default') {
                        await this.requestNotificationPermission();

                        return;
                    }

                    if (this.notificationPermission === 'granted') {
                        const nextEnabledState = ! this.notificationsEnabled;

                        if (window.merowishPwa?.setNotificationsEnabled) {
                            await window.merowishPwa.setNotificationsEnabled(nextEnabledState);
                            this.syncNotificationState();
                        } else {
                            this.notificationsEnabled = nextEnabledState;
                            localStorage.setItem('merowish-browser-notifications-enabled', nextEnabledState ? 'enabled' : 'disabled');
                        }

                        this.toast('success', nextEnabledState ? 'Notifications enabled for this browser.' : 'Notifications muted for this browser.');
                    }
                },
                async handleInstallAction() {
                    if (this.pwaInstallState.isInstalled) {
                        return;
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        const installHint = this.pwaInstallHint();

                        if (installHint !== '') {
                            this.toast('success', installHint);
                        }

                        return;
                    }

                    if (this.pwaInstallState.installMethod !== 'native') {

                        return;
                    }

                    const installed = await window.merowishPwa?.promptInstall?.();

                    if (installed === true) {
                        this.toast('success', 'Merowish was installed on this device.');
                    }
                },
                installActionDisabled() {
                    return this.pwaInstallState.isInstalled || ! this.showInstallAction();
                },
                installActionLabel() {
                    if (this.pwaInstallState.isInstalled) {
                        return 'Installed';
                    }

                    if (this.pwaInstallState.installMethod === 'native') {
                        return 'Install';
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        return this.pwaInstallState.isIosSafari ? 'Add to Home Screen' : 'Use browser menu';
                    }

                    return '';
                },
                notificationActionDisabled() {
                    return ! this.notificationsSupported || this.notificationPermission === 'denied';
                },
                notificationActionLabel() {
                    if (! this.notificationsSupported) {
                        return 'Close';
                    }

                    if (this.notificationPermission === 'default') {
                        return 'Enable Notifications';
                    }

                    if (this.notificationPermission === 'granted') {
                        return this.notificationsEnabled ? 'Disable Notifications' : 'Enable Notifications';
                    }

                    return 'Close';
                },
                notificationBadgeClass() {
                    if (! this.notificationsSupported) {
                        return 'bg-slate-200 text-slate-700 dark:bg-slate-700 dark:text-slate-200';
                    }

                    if (this.notificationPermission === 'granted') {
                        return this.notificationsEnabled
                            ? 'bg-emerald-100 text-emerald-700 dark:bg-emerald-500/10 dark:text-emerald-300'
                            : 'bg-amber-100 text-amber-700 dark:bg-amber-500/10 dark:text-amber-300';
                    }

                    if (this.notificationPermission === 'denied') {
                        return 'bg-rose-100 text-rose-700 dark:bg-rose-500/10 dark:text-rose-300';
                    }

                    return 'bg-indigo-100 text-indigo-700 dark:bg-indigo-500/10 dark:text-indigo-300';
                },
                notificationBadgeText() {
                    if (! this.notificationsSupported) {
                        return 'Unsupported';
                    }

                    if (this.notificationPermission === 'granted') {
                        return this.notificationsEnabled ? 'Enabled' : 'Muted';
                    }

                    if (this.notificationPermission === 'denied') {
                        return 'Blocked';
                    }

                    return 'Pending';
                },
                notificationDescription() {
                    if (! this.notificationsSupported) {
                        return 'This browser does not support notifications.';
                    }

                    if (this.notificationPermission === 'granted') {
                        return this.notificationsEnabled
                            ? 'Notifications are enabled for this browser.'
                            : 'Browser permission is allowed, but Merowish notifications are muted on this device.';
                    }

                    if (this.notificationPermission === 'denied') {
                        return 'Notifications are blocked in your browser settings.';
                    }

                    return 'Allow browser notifications for order and delivery updates.';
                },
                get notificationIndicatorClass() {
                    if (this.notificationPermission === 'granted' && this.notificationsEnabled) {
                        return 'bg-emerald-400';
                    }

                    return 'bg-pink-500';
                },
                notificationPermissionLabel() {
                    if (! this.notificationsSupported) {
                        return 'unsupported';
                    }

                    return this.notificationPermission;
                },
                notificationRowLabel() {
                    if (! this.notificationsSupported) {
                        return 'Not supported on this browser';
                    }

                    if (this.notificationPermission === 'granted') {
                        return this.notificationsEnabled ? 'Enabled on this device' : 'Muted on this device';
                    }

                    if (this.notificationPermission === 'denied') {
                        return 'Blocked in browser settings';
                    }

                    return 'Tap to enable';
                },
                pwaInstallBadgeClass() {
                    if (this.pwaInstallState.isInstalled) {
                        return 'bg-emerald-100 text-emerald-700 dark:bg-emerald-500/10 dark:text-emerald-300';
                    }

                    if (this.pwaInstallState.installMethod === 'native') {
                        return 'bg-indigo-100 text-indigo-700 dark:bg-indigo-500/10 dark:text-indigo-300';
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        return 'bg-amber-100 text-amber-700 dark:bg-amber-500/10 dark:text-amber-300';
                    }

                    if (this.pwaInstallState.installMethod === 'unsupported') {
                        return 'bg-rose-100 text-rose-700 dark:bg-rose-500/10 dark:text-rose-300';
                    }

                    return 'bg-slate-200 text-slate-700 dark:bg-slate-700 dark:text-slate-200';
                },
                pwaInstallBadgeText() {
                    if (this.pwaInstallState.isInstalled) {
                        return 'Installed';
                    }

                    if (this.pwaInstallState.installMethod === 'native') {
                        return this.pwaInstallState.isSnoozed ? 'Snoozed' : 'Ready';
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        return 'Manual';
                    }

                    if (this.pwaInstallState.installMethod === 'unsupported') {
                        return 'Unsupported';
                    }

                    return 'Browser';
                },
                pwaInstallDescription() {
                    if (this.pwaInstallState.isInstalled) {
                        return 'Merowish is already installed on this device and can launch like a standalone app.';
                    }

                    if (this.pwaInstallState.installMethod === 'native') {
                        return this.pwaInstallState.isSnoozed
                            ? 'The install reminder is paused for 24 hours, but you can still install Merowish right now from here.'
                            : 'Install Merowish for faster access, an app-style launch experience, and better offline support.';
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        return this.pwaInstallState.isIosSafari
                            ? 'Install Merowish from Safari using Share, then Add to Home Screen.'
                            : 'Install Merowish from your browser menu when the browser exposes an Add to Home Screen or Install App action.';
                    }

                    if (this.pwaInstallState.installMethod === 'unsupported') {
                        return 'This browser does not support the required PWA features for installation.';
                    }

                    return 'Merowish will stay available in your browser on this device.';
                },
                pwaInstallHint() {
                    if (this.pwaInstallState.installMethod === 'manual') {
                        return this.pwaInstallState.isIosSafari
                            ? 'Open Share and tap Add to Home Screen.'
                            : 'Open your browser menu and look for Install App or Add to Home Screen.';
                    }

                    if (this.pwaInstallState.installMethod === 'native' && this.pwaInstallState.isSnoozed) {
                        return 'Choosing Later pauses the launch reminder for 24 hours on this browser.';
                    }

                    return '';
                },
                pwaInstallTitle() {
                    if (this.pwaInstallState.isInstalled) {
                        return 'Installed on this device';
                    }

                    if (this.pwaInstallState.installMethod === 'native') {
                        return 'Install Merowish';
                    }

                    if (this.pwaInstallState.installMethod === 'manual') {
                        return this.pwaInstallState.isIosSafari ? 'Use Add to Home Screen' : 'Use browser install menu';
                    }

                    if (this.pwaInstallState.installMethod === 'unsupported') {
                        return 'Installation unavailable';
                    }

                    return 'Use in browser';
                },
                openNotificationSheet() {
                    this.closeCreateOrderMenu();
                    this.syncNotificationState();
                    this.syncPwaInstallState(window.merowishPwa?.getState?.() ?? null);
                    this.notificationSheetOpen = true;
                    this.syncPageScrollLock();
                },
                async requestNotificationPermission() {
                    if (window.merowishPwa?.requestNotificationPermission) {
                        const permission = await window.merowishPwa.requestNotificationPermission();
                        this.syncNotificationState();

                        if (permission === 'granted') {
                            this.toast('success', 'Notifications enabled for this browser.');
                        } else if (permission === 'denied') {
                            this.toast('error', 'Notifications were blocked in the browser.');
                        }

                        return;
                    }

                    try {
                        const permission = await Notification.requestPermission();
                        this.notificationPermission = permission;

                        if (permission === 'granted') {
                            this.notificationsEnabled = true;
                            localStorage.setItem('merowish-browser-notifications-enabled', 'enabled');
                            this.toast('success', 'Notifications enabled for this browser.');
                        } else if (permission === 'denied') {
                            localStorage.setItem('merowish-browser-notifications-enabled', 'disabled');
                            this.notificationsEnabled = false;
                            this.toast('error', 'Notifications were blocked in the browser.');
                        }
                    } catch (error) {
                        this.toast('error', 'Unable to request notification permission.');
                    }
                },
                get showNotificationIndicator() {
                    return this.notificationPermission !== 'unsupported';
                },
                syncTheme(detail) {
                    this.selectedTheme = detail.selectedTheme;
                    this.resolvedTheme = detail.resolvedTheme;
                },
                syncNotificationState() {
                    this.notificationsSupported = 'Notification' in window;

                    if (! this.notificationsSupported) {
                        this.notificationPermission = 'unsupported';
                        this.notificationsEnabled = false;
                        window.merowishLayoutNotifications = {
                            rowLabel: this.notificationRowLabel(),
                        };

                        return;
                    }

                    this.notificationPermission = Notification.permission;
                    this.notificationsEnabled = localStorage.getItem('merowish-browser-notifications-enabled') !== 'disabled' && this.notificationPermission === 'granted';
                    window.merowishLayoutNotifications = {
                        rowLabel: this.notificationRowLabel(),
                    };
                },
                syncAppPromotion() {
                    const promotion = document.querySelector('[data-app-promotion]');

                    if (! promotion) {
                        return;
                    }

                    try {
                        if (sessionStorage.getItem('merowish-app-promotion-dismissed') === 'true') {
                            return;
                        }
                    } catch (error) {
                        // Storage restrictions should not prevent the promotion from being displayed.
                    }

                    this.appPromotionPlatform = this.detectAppPromotionPlatform();

                    const hasAppStore = promotion.dataset.hasAppStore === 'true';
                    const hasPlayStore = promotion.dataset.hasPlayStore === 'true';
                    const hasPlatformStore = this.appPromotionPlatform === 'ios'
                        ? hasAppStore
                        : this.appPromotionPlatform === 'android'
                            ? hasPlayStore
                            : hasAppStore || hasPlayStore;

                    this.appPromotionVisible = hasPlatformStore;
                },
                showInstallLaterAction() {
                    return this.pwaInstallState.installMethod === 'native';
                },
                showInstallAction() {
                    return ['installed', 'manual', 'native'].includes(this.pwaInstallState.installMethod);
                },
                syncPwaInstallState(detail) {
                    if (! detail || typeof detail !== 'object') {
                        return;
                    }

                    this.pwaInstallState = {
                        ...this.pwaInstallState,
                        ...detail,
                    };
                },
                syncPageScrollLock() {
                    const shouldLockScroll = window.innerWidth < 1024 && (this.createOrderMenuOpen || this.notificationSheetOpen);

                    document.documentElement.style.overflow = shouldLockScroll ? 'hidden' : '';
                    document.body.style.overflow = shouldLockScroll ? 'hidden' : '';
                    document.body.style.touchAction = shouldLockScroll ? 'none' : '';
                },
                toast(type, message) {
                    if (type === 'success' && typeof successToast === 'function') {
                        successToast(message);

                        return;
                    }

                    if (type === 'error' && typeof errorToast === 'function') {
                        errorToast(message);
                    }
                },
                get themeIcon() {
                    return window.merowishTheme.iconFor(this.selectedTheme);
                },
                get themeLabel() {
                    return window.merowishTheme.labelFor(this.selectedTheme);
                },
                toggleTheme() {
                    window.merowishTheme.toggle();
                },
                toggleCreateOrderMenu() {
                    if (this.createOrderMenuOpen) {
                        this.closeCreateOrderMenu();

                        return;
                    }

                    this.openCreateOrderMenu();
                },
            };
        }

/* resources/views/account/checkout.blade.php */
function checkoutPaymentPage(config) {
            return {
                selected: 'esewa',
                fonepayEnabled: config.fonepayEnabled,
                fonepayInitiateUrl: config.fonepayInitiateUrl,
                fonepayVerifyUrl: config.fonepayVerifyUrl,
                gatewayChargeAmounts: config.gatewayChargeAmounts,
                isMembershipCheckout: config.isMembershipCheckout,
                membershipPlanId: config.membershipPlanId,
                membershipReference: config.membershipReference,
                orderId: config.orderId,
                paymentTestMode: config.paymentTestMode,
                csrfToken: config.csrfToken,
                fonepayError: '',
                fonepaySocket: null,
                fonepayCountdownSeconds: 300,
                fonepayExpiresAt: '',
                fonepayQrExpired: false,
                fonepayLoading: false,
                fonepayManualChecking: false,
                fonepayModalOpen: false,
                fonepayPaymentPending: true,
                fonepayDownloadUrl: '',
                fonepayPrn: '',
                fonepayQrMessage: '',
                fonepayStatusText: 'Preparing your payment QR...',
                fonepayWebsocketUrl: '',
                fonepayCountdownInterval: null,
                handleFonepayPageShow: null,
                handleFonepayVisibilityChange: null,
                init() {
                    this.$watch('fonepayModalOpen', (isOpen) => {
                        document.documentElement.classList.toggle('overflow-hidden', isOpen);
                        document.body.classList.toggle('overflow-hidden', isOpen);

                        if (!isOpen) {
                            this.closeFonepaySocket();
                        }
                    });

                    this.handleFonepayVisibilityChange = () => {
                        if (document.visibilityState === 'visible') {
                            this.resumeFonepayAfterBackground();
                            return;
                        }

                        this.pauseFonepayLiveUpdates();
                    };
                    this.handleFonepayPageShow = () => this.resumeFonepayAfterBackground();

                    document.addEventListener('visibilitychange', this.handleFonepayVisibilityChange);
                    window.addEventListener('pageshow', this.handleFonepayPageShow);
                },
                get fonepayCountdownText() {
                    const seconds = Math.max(0, Number(this.fonepayCountdownSeconds || 0));
                    const minutes = String(Math.floor(seconds / 60)).padStart(2, '0');
                    const remainder = String(seconds % 60).padStart(2, '0');

                    return `${minutes}:${remainder}`;
                },
                selectedGatewayLabel() {
                    if (this.selected === 'khalti') {
                        return 'Khalti';
                    }

                    if (this.selected === 'fonepay') {
                        return 'Fonepay';
                    }

                    return 'eSewa';
                },
                selectedGatewayChargeLabel() {
                    const amount = this.gatewayChargeAmounts?.[this.selected] ?? '0.00';

                    return `NPR ${amount}`;
                },
                async startFonepayPayment() {
                    if (!this.fonepayEnabled) {
                        return;
                    }

                    if (!this.isMembershipCheckout && !this.orderId) {
                        return;
                    }

                    if (this.isMembershipCheckout && !this.membershipPlanId) {
                        return;
                    }

                    this.fonepayLoading = true;
                    this.fonepayError = '';
                    this.resetFonepayState();

                    try {
                        const payload = this.isMembershipCheckout ? {
                            planId: this.membershipPlanId,
                            reference: this.membershipReference,
                        } : {
                            orderId: this.orderId,
                        };
                        const response = await this.postJson(this.fonepayInitiateUrl, payload);

                        if (!response.success) {
                            this.fonepayError = response.message || 'Unable to start Fonepay payment right now.';
                            return;
                        }

                        this.fonepayPrn = response.prn || '';
                        this.fonepayDownloadUrl = response.download_url || '';
                        this.fonepayExpiresAt = response.expires_at || new Date(Date.now() + 300000).toISOString();
                        this.fonepayQrMessage = response.qr_message || '';
                        this.fonepayStatusText = response.message || 'Please scan the QR code to make the payment.';
                        this.fonepayWebsocketUrl = response.websocket_url || '';
                        this.fonepayQrExpired = false;
                        this.fonepayPaymentPending = true;
                        this.fonepayModalOpen = true;
                        this.startFonepayCountdown();
                        this.connectFonepaySocket();
                    } catch (error) {
                        this.fonepayError = error.message || 'Unable to start Fonepay payment right now.';
                    } finally {
                        this.fonepayLoading = false;
                    }
                },
                connectFonepaySocket() {
                    this.closeFonepaySocket();

                    if (!this.fonepayWebsocketUrl) {
                        return;
                    }

                    try {
                        const socket = new WebSocket(this.fonepayWebsocketUrl);
                        this.fonepaySocket = socket;
                        socket.onopen = () => {
                            this.fonepayStatusText = 'Connected to payment gateway. Waiting for QR scan...';
                        };
                        socket.onmessage = (event) => this.handleFonepaySocketMessage(event.data);
                        socket.onerror = () => {
                            if (document.visibilityState !== 'visible') {
                                return;
                            }

                            this.fonepayStatusText =
                                'Live updates paused. Return here after payment to verify.';
                        };
                        socket.onclose = () => {
                            if (this.fonepaySocket === socket) {
                                this.fonepaySocket = null;
                            }
                        };
                    } catch (error) {
                        this.fonepayStatusText =
                            'Live updates unavailable. Please use "Verify Payment" button after completing payment.';
                    }
                },
                async handleFonepaySocketMessage(payload) {
                    const text = typeof payload === 'string' ? payload : '';
                    let decoded = {};

                    if (text !== '') {
                        try {
                            decoded = JSON.parse(text);
                        } catch (error) {
                            decoded = {};
                        }
                    }

                    const normalized = [
                        text,
                        decoded.event,
                        decoded.message,
                        decoded.paymentStatus,
                        decoded.status,
                    ].filter(Boolean).join(' ').toLowerCase();

                    if (normalized.includes('scan')) {
                        this.fonepayStatusText = 'QR scanned successfully. Processing payment...';
                        return;
                    }

                    if (normalized.includes('success') || normalized.includes('completed') || normalized.includes(
                            'paid')) {
                        this.fonepayStatusText = 'Payment confirmed. Verifying with Fonepay...';
                        await this.verifyFonepayPayment(true);
                        return;
                    }

                    if (normalized.includes('fail') || normalized.includes('cancel') || normalized.includes('expire')) {
                        this.fonepayPaymentPending = false;
                        this.fonepayStatusText =
                            'Payment failed. Please close this modal and try again with a new QR code.';
                    }
                },
                async verifyFonepayPayment(fromSocket = false) {
                    if (!this.fonepayPrn || this.fonepayManualChecking) {
                        return;
                    }

                    if (this.fonepayQrExpired || this.refreshFonepayCountdown() <= 0) {
                        this.expireFonepayQr();
                        return;
                    }

                    this.fonepayManualChecking = true;
                    this.fonepayStatusText = fromSocket ?
                        'Payment confirmed. Verifying with Fonepay...' :
                        'Verifying your payment status with Fonepay...';

                    // Add a small delay before first manual verification to allow Fonepay to process
                    if (!fromSocket && !this.hasAttemptedVerification) {
                        this.hasAttemptedVerification = true;
                        await new Promise(resolve => setTimeout(resolve, 2000));
                    }

                    try {
                        const payload = this.isMembershipCheckout ? {
                            planId: this.membershipPlanId,
                            prn: this.fonepayPrn,
                        } : {
                            orderId: this.orderId,
                            prn: this.fonepayPrn,
                        };
                        const response = await this.postJson(this.fonepayVerifyUrl, payload);

                        if (response.status === 'success' && response.redirect_url) {
                            this.fonepayPaymentPending = false;
                            this.fonepayStatusText = 'Payment verified! Redirecting to your account...';
                            window.setTimeout(() => window.location.assign(response.redirect_url), 1000);
                            return;
                        }

                        if (response.status === 'failed') {
                            this.fonepayPaymentPending = false;
                            this.fonepayStatusText = response.message || 'Payment verification failed. Please try again.';
                            return;
                        }

                        this.fonepayPaymentPending = true;
                        this.fonepayStatusText = response.message ||
                            'Payment still pending. Please check if the payment was completed from your wallet/bank.';
                    } catch (error) {
                        this.fonepayStatusText = error.message ||
                            'Unable to verify payment. Please try again or contact support.';
                    } finally {
                        this.fonepayManualChecking = false;
                    }
                },
                async closeFonepayModal() {
                    if (!await this.shouldCloseFonepayModal()) {
                        return;
                    }

                    this.closeFonepaySocket();
                    this.stopFonepayCountdown();
                    this.resetFonepayState();
                },
                async shouldCloseFonepayModal() {
                    if (!this.fonepayModalOpen || !this.fonepayPaymentPending) {
                        return true;
                    }

                    const text = 'Your payment will not be registered if closed before payment.';

                    if (typeof window.merowishConfirm === 'function') {
                        const result = await window.merowishConfirm({
                            cancelButtonText: 'Keep Open',
                            confirmButtonText: 'Close Anyway',
                            text,
                            title: 'Close payment window?',
                        });

                        return !!result?.isConfirmed;
                    }

                    return window.confirm(`Close payment window?\n\n${text}`);
                },
                resetFonepayState() {
                    this.fonepayManualChecking = false;
                    this.fonepayModalOpen = false;
                    this.fonepayPaymentPending = true;
                    this.fonepayCountdownSeconds = 300;
                    this.fonepayExpiresAt = '';
                    this.fonepayQrExpired = false;
                    this.fonepayDownloadUrl = '';
                    this.fonepayPrn = '';
                    this.fonepayQrMessage = '';
                    this.fonepayStatusText = 'Preparing your payment QR...';
                    this.fonepayWebsocketUrl = '';
                },
                closeFonepaySocket() {
                    if (this.fonepaySocket instanceof WebSocket) {
                        this.fonepaySocket.close();
                    }

                    this.fonepaySocket = null;
                },
                downloadFonepayQr() {
                    if (!this.fonepayDownloadUrl) {
                        alert('QR download URL not available. Please try generating a new QR code.');
                        return;
                    }

                    if (this.fonepayQrExpired || this.refreshFonepayCountdown() <= 0) {
                        this.expireFonepayQr();
                        return;
                    }

                    fetch(this.fonepayDownloadUrl)
                        .then(response => {
                            if (!response.ok) {
                                throw new Error('QR download failed. Please try again.');
                            }
                            return response.blob();
                        })
                        .then(blob => {
                            const link = document.createElement('a');
                            link.href = URL.createObjectURL(blob);
                            link.download = `merowish-fonepay-${this.fonepayPrn}.png`;
                            document.body.appendChild(link);
                            link.click();
                            URL.revokeObjectURL(link.href);
                            link.remove();
                        })
                        .catch(error => {
                            this.fonepayStatusText = 'QR download failed. Please scan the QR code displayed above instead.';
                        });
                },
                startFonepayCountdown() {
                    this.stopFonepayCountdown();
                    this.refreshFonepayCountdown();
                    this.fonepayCountdownInterval = window.setInterval(() => {
                        if (this.refreshFonepayCountdown() <= 0) {
                            this.expireFonepayQr();
                            return;
                        }
                    }, 1000);
                },
                stopFonepayCountdown() {
                    if (this.fonepayCountdownInterval) {
                        window.clearInterval(this.fonepayCountdownInterval);
                    }

                    this.fonepayCountdownInterval = null;
                },
                fonepayRemainingSeconds() {
                    if (!this.fonepayExpiresAt) {
                        return Math.max(0, Number(this.fonepayCountdownSeconds || 0));
                    }

                    const expiresAt = Date.parse(this.fonepayExpiresAt);

                    if (Number.isNaN(expiresAt)) {
                        return Math.max(0, Number(this.fonepayCountdownSeconds || 0));
                    }

                    return Math.max(0, Math.ceil((expiresAt - Date.now()) / 1000));
                },
                refreshFonepayCountdown() {
                    this.fonepayCountdownSeconds = this.fonepayRemainingSeconds();

                    return this.fonepayCountdownSeconds;
                },
                expireFonepayQr() {
                    this.stopFonepayCountdown();
                    this.closeFonepaySocket();
                    this.fonepayCountdownSeconds = 0;
                    this.fonepayPaymentPending = false;
                    this.fonepayQrExpired = true;
                    this.fonepayStatusText = 'Payment QR expired. Please generate a new QR and try again.';
                },
                pauseFonepayLiveUpdates() {
                    if (!this.fonepayModalOpen || !this.fonepayPrn || this.fonepayQrExpired) {
                        return;
                    }

                    this.closeFonepaySocket();
                    this.fonepayStatusText = 'Live updates paused. Return here after payment to verify.';
                },
                resumeFonepayAfterBackground() {
                    if (!this.fonepayModalOpen || !this.fonepayPrn || this.fonepayQrExpired) {
                        return;
                    }

                    if (this.refreshFonepayCountdown() <= 0) {
                        this.expireFonepayQr();
                        return;
                    }

                    this.startFonepayCountdown();

                    if (this.fonepayWebsocketUrl && !(this.fonepaySocket instanceof WebSocket)) {
                        this.connectFonepaySocket();
                    }

                    this.fonepayStatusText = 'Back online. Complete payment, then verify here.';
                },
                async postJson(url, payload) {
                    const response = await fetch(url, {
                        method: 'POST',
                        headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'X-CSRF-TOKEN': this.csrfToken,
                        },
                        body: JSON.stringify(payload),
                    });
                    const body = await response.json().catch(() => ({}));

                    if (!response.ok && !body.message) {
                        throw new Error('Something went wrong. Please try again.');
                    }

                    return body;
                },
            };
        }

/* resources/views/account/create-order.blade.php */
function orderEntryPage(config) {
            return {
                activeFlow: config.initialFlow || 'BUY_FOR_ME',
                canUseSelfOrder: config.canUseSelfOrder,
                hasWindowLoaded: document.readyState === 'complete',
                isSubmitting: false,
                loadingMessage: 'Please Wait ...',
                buyForMeProductLink: config.buyForMeProductLink || '',
                quickProductLink: config.initialQuickProductLink || '',
                selfOrderProductLink: config.selfOrderProductLink || '',
                supportedManualLabels: config.supportedManualLabels || [],
                supportedManualWebsiteDomains: config.supportedManualWebsiteDomains || [],
                supportedQuickOrderDomains: config.supportedQuickOrderDomains || [],
                supportedQuickOrderLabels: config.supportedQuickOrderLabels || [],
                counterState(initialValue, minimumValue, stepValue = 1) {
                    const numericInitialValue = Number(initialValue);
                    const numericMinimumValue = Number(minimumValue);
                    const numericStepValue = Number(stepValue);

                    return {
                        minimumValue: Number.isFinite(numericMinimumValue) ? numericMinimumValue : 1,
                        stepValue: Number.isFinite(numericStepValue) && numericStepValue > 0 ? numericStepValue : 1,
                        value: Number.isFinite(numericInitialValue)
                            ? Math.max(Number.isFinite(numericMinimumValue) ? numericMinimumValue : 1, numericInitialValue)
                            : (Number.isFinite(numericMinimumValue) ? numericMinimumValue : 1),
                        init() {
                            this.value = Math.max(this.minimumValue, this.snapToStep(this.value));
                        },
                        decrement() {
                            this.value = Math.max(this.minimumValue, this.snapToStep(this.value - this.stepValue));
                        },
                        increment() {
                            this.value = Math.max(this.minimumValue, this.snapToStep(this.value + this.stepValue));
                        },
                        snapToStep(value) {
                            const snapped = Math.round(value / this.stepValue) * this.stepValue;

                            return Number(snapped.toFixed(2));
                        },
                    };
                },
                init() {
                    if (document.readyState === 'complete') {
                        this.hasWindowLoaded = true;
                        return;
                    }

                    window.addEventListener('load', () => {
                        this.hasWindowLoaded = true;
                    }, {
                        once: true,
                    });
                },
                activeFlowHeading() {
                    return {
                        BUY_FOR_ME: 'Buy For Me',
                        QUICK: 'Quick Order',
                        SELF_ORDER: 'Self Order',
                    }[this.activeFlow] || 'Buy For Me';
                },
                cardClass(flow) {
                    if (this.activeFlow === flow) {
                        return 'border-indigo-500 bg-[linear-gradient(135deg,#eef2ff,#fdf2f8)] shadow-[0_24px_42px_rgba(99,102,241,0.12)]';
                    }

                    return '';
                },
                normalizedQuickHost() {
                    return this.normalizedHostFor(this.quickProductLink);
                },
                normalizedHostFor(value) {
                    value = (value || '').trim();

                    if (value === '') {
                        return '';
                    }

                    try {
                        const candidate = /^https?:\/\//i.test(value) ? value : `https://${value}`;

                        return new URL(candidate).hostname.toLowerCase();
                    } catch (error) {
                        return '';
                    }
                },
                manualWebsiteState(value) {
                    value = (value || '').trim();

                    if (value === '') {
                        return 'idle';
                    }

                    const host = this.normalizedHostFor(value);

                    if (host === '') {
                        return 'pending';
                    }

                    return this.supportedManualWebsiteDomains.some((domain) => host === domain || host.endsWith(`.${domain}`))
                        ? 'supported'
                        : 'unsupported';
                },
                quickWebsiteState() {
                    const value = (this.quickProductLink || '').trim();

                    if (value === '') {
                        return 'idle';
                    }

                    const host = this.normalizedQuickHost();

                    if (host === '') {
                        return 'pending';
                    }

                    return this.supportedQuickOrderDomains.some((domain) => host === domain || host.endsWith(`.${domain}`))
                        ? 'supported'
                        : 'unsupported';
                },
                quickHelpLink() {
                    return this.helpLinkFor(this.quickProductLink);
                },
                quickFallbackMessage() {
                    return 'Please order from Buy For Me';
                },
                quickUnsupportedMessage() {
                    return this.manualWebsiteState(this.quickProductLink) === 'supported'
                        ? ''
                        : 'We do not operate for this website.';
                },
                buyForMeFromQuickOrderLink() {
                    const url = new URL(config.createOrderUrl || window.location.href, window.location.origin);

                    url.searchParams.set('flow', 'BUY_FOR_ME');

                    return url.toString();
                },
                manualSupportedLabelsDisplay() {
                    if (!this.supportedManualLabels.length) {
                        return 'No supported websites configured yet.';
                    }

                    return this.supportedManualLabels.join(', ');
                },
                helpLinkFor(url) {
                    url = (url || '').trim();
                    const message = `Hi, I need help regarding this 3rd party website not listed: ${url}`;

                    return `https://wa.me/9779845925880?text=${encodeURIComponent(message)}`;
                },
                isQuickOrderBlocked() {
                    return this.activeFlow === 'QUICK' && this.quickWebsiteState() === 'unsupported';
                },
                showLoadingOverlay() {
                    return !this.hasWindowLoaded || this.isSubmitting;
                },
                startSubmit(flow) {
                    this.isSubmitting = true;
                    this.loadingMessage = 'Please Wait ...';
                },
                switchFlow(flow) {
                    if (flow === 'SELF_ORDER' && !this.canUseSelfOrder) {
                        this.activeFlow = 'SELF_ORDER';
                        return;
                    }

                    this.activeFlow = flow;
                },
            };
        }

/* resources/views/order/review.blade.php */
function reviewPage() {
            const root = document.querySelector('[data-review-page]');

            return {
                rating: Number(root?.dataset.rating || 0),
                previewUrl: root?.dataset.previewUrl || null,
                clearPreview() {
                    this.previewUrl = null;
                    this.$refs.reviewPhoto.value = '';
                },
                setRating(star) {
                    this.rating = star;
                },
                updatePreview(event) {
                    const [file] = event.target.files;

                    if (!file) {
                        this.previewUrl = null;
                        return;
                    }

                    this.previewUrl = URL.createObjectURL(file);
                },
            };
        }

/* resources/views/pages/help-center.blade.php */
function helpCenterPage() {
            const root = document.querySelector('[data-help-center-page]');
            const faqsTemplate = document.querySelector('[data-help-center-faqs]');
            let faqs = [];

            try {
                faqs = JSON.parse(faqsTemplate?.textContent || '[]');
            } catch (error) {
                faqs = [];
            }

            return {
                openFaqIds: [],
                search: '',
                ticketModalOpen: root?.dataset.ticketModalOpen === 'true',
                faqs,
                get filteredFaqs() {
                    const query = this.search.trim().toLowerCase();

                    if (query === '') {
                        return this.faqs;
                    }

                    return this.faqs.filter((faq) => {
                        return faq.question.toLowerCase().includes(query) || faq.answer.toLowerCase().includes(query);
                    });
                },
                matchesFaq(question, answer) {
                    const query = this.search.trim().toLowerCase();

                    if (query === '') {
                        return true;
                    }

                    return question.toLowerCase().includes(query) || answer.toLowerCase().includes(query);
                },
                toggle(id) {
                    this.openFaqIds = this.isOpen(id)
                        ? this.openFaqIds.filter((openId) => openId !== id)
                        : [...this.openFaqIds, id];
                },
                isOpen(id) {
                    return this.openFaqIds.includes(id);
                },
                openTicketModal() {
                    this.ticketModalOpen = true;
                    document.body.style.overflow = 'hidden';
                },
                closeTicketModal() {
                    this.ticketModalOpen = false;
                    document.body.style.overflow = 'auto';
                },
            };
        }

/* resources/views/account/addresses/form.blade.php */
document.addEventListener('DOMContentLoaded', () => {
            const regionSelect = document.getElementById('address-region-select');
            const cityInput = document.getElementById('address-city-select');
            const areaInput = document.getElementById('address-area-select');
            const areaSearch = document.getElementById('address-area-search');
            const areaResults = document.getElementById('address-area-results');
            const picker = document.querySelector('[data-address-area-picker]');
            const endpoint = picker?.dataset.cityAreasUrl || '';
            const optionsByRegion = new Map();
            let activeAreas = [];
            let renderRequestId = 0;

            if (! regionSelect || ! cityInput || ! areaInput || ! areaSearch || ! areaResults || ! endpoint) {
                return;
            }

            const matchingAreas = () => {
                const regionId = Number(regionSelect.value || 0);
                const query = normalizeAreaSearch(areaSearch.value);

                return activeAreas
                    .filter((area) => Number(area.region_id || 0) === regionId)
                    .filter((area) => query === '' || normalizeAreaSearch(area.search || area.label || '').includes(query))
                    .slice(0, 50);
            };

            const normalizeAreaSearch = (value) => String(value || '')
                .toLowerCase()
                .replace(/[^a-z0-9]+/g, ' ')
                .trim();

            const selectArea = (area) => {
                cityInput.value = String(area.city_id);
                areaInput.value = area.area_id ? String(area.area_id) : '';
                areaSearch.value = area.label;
                areaResults.classList.add('hidden');
            };

            const renderLoading = () => {
                areaResults.innerHTML = '';
                const loading = document.createElement('div');
                loading.className = 'flex w-full items-center gap-3 px-5 py-3 text-left text-sm font-semibold text-slate-500';

                const spinner = document.createElement('span');
                spinner.className = 'h-4 w-4 animate-spin rounded-full border-2 border-slate-300 border-t-indigo-500';

                const label = document.createElement('span');
                label.textContent = 'Loading city / area...';

                loading.appendChild(spinner);
                loading.appendChild(label);
                areaResults.appendChild(loading);
                areaResults.classList.remove('hidden');
            };

            const renderLoadFailure = () => {
                areaResults.innerHTML = '';
                const failure = document.createElement('button');
                failure.type = 'button';
                failure.disabled = true;
                failure.className = 'block w-full px-5 py-3 text-left text-sm font-semibold text-rose-600';
                failure.textContent = 'Unable to load city / area. Please try again.';
                areaResults.appendChild(failure);
                areaResults.classList.remove('hidden');
            };

            const renderAreaOptions = () => {
                areaResults.innerHTML = '';

                matchingAreas().forEach((area) => {
                    const option = document.createElement('button');
                    option.type = 'button';
                    option.className = 'block w-full px-5 py-3 text-left text-sm font-semibold text-slate-700 transition hover:bg-slate-100';
                    option.textContent = area.label;
                    option.addEventListener('click', () => selectArea(area));
                    areaResults.appendChild(option);
                });

                if (areaResults.children.length === 0) {
                    const empty = document.createElement('button');
                    empty.type = 'button';
                    empty.disabled = true;
                    empty.className = 'block w-full px-5 py-3 text-left text-sm font-semibold text-slate-500';
                    empty.textContent = 'No city / area found';
                    areaResults.appendChild(empty);
                }

                areaResults.classList.remove('hidden');
            };

            const fetchAreasForRegion = async (regionId) => {
                if (regionId <= 0) {
                    activeAreas = [];

                    return;
                }

                if (optionsByRegion.has(regionId)) {
                    activeAreas = optionsByRegion.get(regionId);

                    return;
                }

                const url = new URL(endpoint, window.location.origin);
                url.searchParams.set('region_id', String(regionId));

                const response = await fetch(url.toString(), {
                    headers: {
                        Accept: 'application/json',
                        'X-Requested-With': 'XMLHttpRequest',
                    },
                });

                if (! response.ok) {
                    throw new Error('Unable to load city / area.');
                }

                const payload = await response.json();
                const options = Array.isArray(payload.data) ? payload.data : [];

                optionsByRegion.set(regionId, options);
                activeAreas = options;
            };

            const renderAreas = async () => {
                const regionId = Number(regionSelect.value || 0);
                const requestId = ++renderRequestId;

                renderLoading();

                try {
                    await fetchAreasForRegion(regionId);

                    if (requestId !== renderRequestId) {
                        return;
                    }

                    renderAreaOptions();
                } catch (error) {
                    if (requestId !== renderRequestId) {
                        return;
                    }

                    activeAreas = [];
                    renderLoadFailure();
                }
            };

            regionSelect.addEventListener('change', () => {
                cityInput.value = '0';
                areaInput.value = '';
                areaSearch.value = '';
                renderAreas();
            });

            areaSearch.addEventListener('focus', renderAreas);
            areaSearch.addEventListener('input', () => {
                cityInput.value = '0';
                areaInput.value = '';
                renderAreas();
            });
            document.addEventListener('click', (event) => {
                if (! areaResults.contains(event.target) && event.target !== areaSearch) {
                    areaResults.classList.add('hidden');
                }
            });
        });

/* resources/views/components/merowish/google-identity-login.blade.php */
document.addEventListener('DOMContentLoaded', function () {
    document.querySelectorAll('[data-google-identity-root]').forEach(function (root) {
        const button = document.getElementById(root.dataset.buttonId || '');
        const form = document.getElementById(root.dataset.formId || '');
        const clientId = root.dataset.clientId || '';
        let pollAttempts = 0;

        if (!root || !button || !form || clientId === '') {
            return;
        }

        const submitCredential = function (response) {
            const credentialInput = form.querySelector('[data-google-credential]');
            const rememberInput = form.querySelector('[data-google-remember]');
            const rememberCheckbox = document.querySelector('input[name="remember"]');

            if (!credentialInput || !rememberInput || !response.credential) {
                return;
            }

            credentialInput.value = response.credential;
            rememberInput.value = rememberCheckbox && rememberCheckbox.checked ? '1' : '0';
            form.submit();
        };

        const initializeGoogleIdentity = function () {
            if (!window.google || !window.google.accounts || !window.google.accounts.id) {
                pollAttempts += 1;

                if (pollAttempts < 50) {
                    window.setTimeout(initializeGoogleIdentity, 100);
                }

                return;
            }

            const buttonWidth = Math.max(Math.floor(button.getBoundingClientRect().width || root.getBoundingClientRect().width), 260);

            google.accounts.id.initialize({
                client_id: clientId,
                callback: submitCredential,
            });

            google.accounts.id.renderButton(button, {
                theme: 'outline',
                size: 'large',
                text: 'continue_with',
                shape: 'pill',
                logo_alignment: 'center',
                width: buttonWidth,
            });

            google.accounts.id.prompt();
        };

        if (root.dataset.googleIdentityReady === 'true') {
            return;
        }

        root.dataset.googleIdentityReady = 'true';
        initializeGoogleIdentity();
    });
});

/* resources/views/components/merowish/truecaller-login.blade.php */
document.addEventListener('DOMContentLoaded', function () {
                document.querySelectorAll('[data-truecaller-root]').forEach(function (root) {
                const trigger = root.querySelector('[data-truecaller-trigger]');
                const label = root.querySelector('[data-truecaller-label]');
                const statusText = root.querySelector('[data-truecaller-status]');

                const setBusy = function (busy, text) {
                    trigger.disabled = busy;
                    trigger.classList.toggle('opacity-70', busy);
                    trigger.classList.toggle('cursor-not-allowed', busy);
                    label.textContent = text;
                };

                const setMessage = function (message, isError = true) {
                    if (!message) {
                        statusText.classList.add('hidden');
                        statusText.textContent = '';
                        statusText.classList.remove('text-red-500', 'text-slate-500');
                        return;
                    }

                    statusText.textContent = message;
                    statusText.classList.remove('hidden');
                    statusText.classList.toggle('text-red-500', isError);
                    statusText.classList.toggle('text-slate-500', !isError);
                };

                const statusUrl = function (nonce) {
                    return root.dataset.statusUrlTemplate.replace('__NONCE__', encodeURIComponent(nonce));
                };

                const currentRememberValue = function () {
                    const rememberCheckbox = document.querySelector('input[name="remember"]');

                    return rememberCheckbox && rememberCheckbox.checked ? 1 : 0;
                };

                const pollStatus = function (nonce, attemptsLeft) {
                    fetch(statusUrl(nonce), {
                        headers: {
                            'Accept': 'application/json',
                        },
                        credentials: 'same-origin',
                    }).then(async function (response) {
                        const payload = await response.json().catch(function () {
                            return {};
                        });

                        if (!response.ok) {
                            throw new Error(payload.message || 'Unable to verify your Truecaller login right now.');
                        }

                        if (payload.redirect) {
                            window.location.href = payload.redirect;

                            return;
                        }

                        if (payload.status === 'pending' && attemptsLeft > 0) {
                            window.setTimeout(function () {
                                pollStatus(nonce, attemptsLeft - 1);
                            }, 3000);

                            return;
                        }

                        if (payload.status === 'pending') {
                            throw new Error('Truecaller verification is taking longer than expected. Please try again.');
                        }

                        throw new Error(payload.message || 'Unable to complete Truecaller verification.');
                    }).catch(function (error) {
                        setBusy(false, 'Continue with Truecaller');
                        setMessage(error.message || 'Unable to complete Truecaller verification.');
                    });
                };

                trigger.addEventListener('click', function () {
                    setBusy(true, 'Opening Truecaller...');
                    setMessage('');

                    fetch(root.dataset.initiateUrl, {
                        method: 'POST',
                        headers: {
                            'Accept': 'application/json',
                            'Content-Type': 'application/json',
                            'X-CSRF-TOKEN': root.dataset.csrfToken,
                        },
                        credentials: 'same-origin',
                        body: JSON.stringify({
                            context: root.dataset.context,
                            remember: currentRememberValue(),
                            refercode: root.dataset.referralCode || '',
                        }),
                    }).then(async function (response) {
                        const payload = await response.json().catch(function () {
                            return {};
                        });

                        if (!response.ok) {
                            throw new Error(payload.message || 'Unable to start Truecaller verification.');
                        }

                        const data = payload.data || {};

                        if (!data.request_nonce || !data.deep_link) {
                            throw new Error('Unable to start Truecaller verification.');
                        }

                        window.location = data.deep_link;

                        window.setTimeout(function () {
                            if (document.hasFocus()) {
                                setMessage('Truecaller app is not available on this device. Please use another login method.');
                            } else {
                                setMessage('Waiting for Truecaller verification…', false);
                            }
                        }, 700);

                        window.setTimeout(function () {
                            pollStatus(data.request_nonce, 5);
                        }, 1500);
                    }).catch(function (error) {
                        setBusy(false, 'Continue with Truecaller');
                        setMessage(error.message || 'Unable to start Truecaller verification.');
                    });
                });
                });
            });

/* resources/views/components/merowish/create-order-modal.blade.php */
document.addEventListener('DOMContentLoaded', function() {
            const createOrderUrl = document.getElementById('createOrderFlowModal')?.dataset.createOrderUrl || '/create-order';
            const flowModal = document.getElementById('createOrderFlowModal');
            const formModal = document.getElementById('createOrderFormModal');
            const frame = document.getElementById('createOrderFormFrame');
            const backButton = document.getElementById('createOrderBackToFlow');
            const selectedFlowTitle = document.getElementById('createOrderSelectedFlowTitle');
            const hasBootstrapModal = window.jQuery && typeof window.jQuery.fn.modal === 'function';
            let createOrderPath = '';

            try {
                createOrderPath = new URL(createOrderUrl, window.location.origin).pathname;
            } catch (error) {
                createOrderPath = '/create-order';
            }

            if (!flowModal || !formModal || !frame) {
                return;
            }

            function showModal(modalElement) {
                if (!hasBootstrapModal) {
                    modalElement.classList.add('show');
                    modalElement.style.display = 'block';

                    return;
                }

                window.jQuery(modalElement).modal({
                    backdrop: 'static',
                    keyboard: false,
                    show: true,
                });
            }

            function hideModal(modalElement, onHidden) {
                if (!hasBootstrapModal) {
                    modalElement.classList.remove('show');
                    modalElement.style.display = 'none';

                    if (modalElement === formModal) {
                        frame.setAttribute('src', 'about:blank');
                    }

                    if (typeof onHidden === 'function') {
                        onHidden();
                    }

                    return;
                }

                if (typeof onHidden === 'function') {
                    window.jQuery(modalElement).one('hidden.bs.modal', onHidden);
                }

                window.jQuery(modalElement).modal('hide');
            }

            function openFlowModal() {
                showModal(flowModal);
            }

            function openFormModal(flow) {
                const normalizedFlow = String(flow || 'MEROWISH').toUpperCase();
                const flowTitleMap = {
                    MEROWISH: 'BUY FOR ME',
                    QUICK: 'QUICK ORDER',
                    SELF: 'SELF ORDER',
                };
                const query = new URLSearchParams({
                    embedded: '1',
                    flow: normalizedFlow,
                });

                if (selectedFlowTitle) {
                    selectedFlowTitle.textContent = flowTitleMap[normalizedFlow] || 'BUY FOR ME';
                }

                frame.setAttribute('src', createOrderUrl + '?' + query.toString());
                hideModal(flowModal, function() {
                    showModal(formModal);
                });
            }

            function isCreateOrderTrigger(element) {
                if (!element || !element.href || element.target === '_blank' || element.hasAttribute('download')) {
                    return false;
                }

                const url = new URL(element.href, window.location.origin);

                if (url.origin !== window.location.origin) {
                    return false;
                }

                return element.hasAttribute('data-create-order-trigger') || url.pathname === createOrderPath;
            }

            document.addEventListener('click', function(event) {
                const explicitTrigger = event.target.closest('[data-create-order-trigger]');

                if (explicitTrigger) {
                    event.preventDefault();
                    event.stopPropagation();
                    openFlowModal();

                    return;
                }

                const trigger = event.target.closest('a[href]');

                if (isCreateOrderTrigger(trigger)) {
                    event.preventDefault();
                    openFlowModal();

                    return;
                }

                const flowButton = event.target.closest('[data-create-order-flow]');

                if (flowButton) {
                    event.preventDefault();
                    openFormModal(flowButton.getAttribute('data-create-order-flow'));
                }
            }, true);

            if (backButton) {
                backButton.addEventListener('click', function() {
                    hideModal(formModal, function() {
                        showModal(flowModal);
                    });
                });
            }

            if (hasBootstrapModal) {
                window.jQuery(formModal).on('hidden.bs.modal', function() {
                    frame.setAttribute('src', 'about:blank');
                });
            }
        });
