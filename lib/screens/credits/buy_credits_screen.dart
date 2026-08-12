import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../core/app_colors.dart';
import '../../models/credit_pack.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../services/revenuecat_service.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/legal_links_text.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class BuyCreditsScreen extends ConsumerStatefulWidget {
  const BuyCreditsScreen({super.key});

  @override
  ConsumerState<BuyCreditsScreen> createState() => _BuyCreditsScreenState();
}

class _BuyCreditsScreenState extends ConsumerState<BuyCreditsScreen> {
  Offerings? _offerings;
  bool _loadingOfferings = true;
  String? _purchasingProductId;
  // Debug-only: lets you see what the real purchase-card layout looks
  // like without a live RevenueCat offering (e.g. testing on Android
  // right now, where isSupportedOnThisPlatform is false - see
  // RevenueCatService). Prices shown here are FAKE placeholders, not
  // pulled from any store - there's no store to pull them from outside
  // a real iOS/Android build. Purely for checking layout/design.
  bool _previewMode = false;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Future<void> _loadOfferings() async {
    if (!RevenueCatService.isSupportedOnThisPlatform) {
      setState(() => _loadingOfferings = false);
      return;
    }
    try {
      final offerings = await RevenueCatService.getOfferings();
      setState(() {
        _offerings = offerings;
        _loadingOfferings = false;
      });
    } catch (_) {
      setState(() => _loadingOfferings = false);
    }
  }

  Future<void> _buy(Package package) async {
    setState(() => _purchasingProductId = package.storeProduct.identifier);
    try {
      await RevenueCatService.purchasePackage(package);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
            'Purchase successful! Your AI Credits will update shortly.',
          ),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _purchasingProductId = null);
    }
  }

  Future<void> _devTopUp(int amount, {bool asPurchase = false}) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    await ref.read(creditsRepositoryProvider).grantDevCredits(
          amount,
          asPurchase: asPurchase,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            asPurchase
                ? 'Upgrade unlocked (dev) - free-trial result is now fully visible'
                : '+$amount AI Credits added (dev only)',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(creditsBalanceProvider);
    final creditPacksAsync = ref.watch(creditPacksProvider);

    return Scaffold(
      appBar: const SafeAppBar(title: Text('AI Credits')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ResponsiveCenter(
              maxWidth: 480,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.auto_awesome, color: AppColors.primary, size: 32),
                        const SizedBox(height: 8),
                        Text(
                          balance.when(
                            data: (v) => '$v AI Credits',
                            loading: () => '...',
                            error: (_, __) => '-',
                          ),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Each Baby Translator analysis uses 1 AI Credit.',
                          style: TextStyle(color: AppColors.mist, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Get more credits', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 12),
                  if (_previewMode)
                    creditPacksAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text('Failed to load credit packs: $e'),
                      data: (creditPacks) => _MockPackList(creditPacks: creditPacks),
                    )
                  else if (!RevenueCatService.isSupportedOnThisPlatform)
                    _WebNoticeCard(onDevTopUp: kDebugMode ? _devTopUp : null)
                  else if (_loadingOfferings)
                    const Center(child: CircularProgressIndicator())
                  else if (_offerings == null ||
                      RevenueCatService.creditsOffering(_offerings!) == null ||
                      RevenueCatService.creditsOffering(_offerings!)!
                          .availablePackages
                          .isEmpty)
                    const Text('No credit packs available right now.')
                  else
                    creditPacksAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text('Failed to load credit packs: $e'),
                      data: (creditPacks) {
                        final offering =
                            RevenueCatService.creditsOffering(_offerings!)!;
                        // Only show packages that have a matching row in
                        // credit_packs - otherwise we'd be selling a
                        // product the webhook has no credit amount for.
                        final packages = offering.availablePackages
                            .where((p) => creditPacks.containsKey(p.storeProduct.identifier))
                            .toList()
                          ..sort((a, b) => creditPacks[a.storeProduct.identifier]!.sortOrder
                              .compareTo(creditPacks[b.storeProduct.identifier]!.sortOrder));

                        if (packages.isEmpty) {
                          return const Text('No credit packs available right now.');
                        }

                        return Column(
                          children: packages.map((package) {
                            final pack =
                                creditPacks[package.storeProduct.identifier]!;
                            final credits = pack.credits;
                            final isBuying = _purchasingProductId ==
                                package.storeProduct.identifier;
                            // Name/description come from Supabase first -
                            // that's what lets these be edited without a
                            // store resubmission. Falls back to whatever
                            // the store has, then to a generic label, so
                            // nothing ever shows blank.
                            final title = (pack.name?.isNotEmpty ?? false)
                                ? pack.name!
                                : package.storeProduct.title.isNotEmpty
                                    ? package.storeProduct.title
                                    : '$credits AI Credits';
                            final subtitle = (pack.description?.isNotEmpty ?? false)
                                ? pack.description!
                                : package.storeProduct.description.isNotEmpty
                                    ? package.storeProduct.description
                                    : '$credits AI Credits';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: const Icon(Icons.auto_awesome, color: AppColors.primary),
                                title: Text(title),
                                subtitle: Text(subtitle),
                                trailing: isBuying
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Text(
                                        package.storeProduct.priceString,
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                onTap: isBuying ? null : () => _buy(package),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  const SizedBox(height: 16),
                  // Legal notice: purchasing implies agreeing to these -
                  // kept right at the point of payment, not just tucked
                  // away in Settings.
                  const LegalLinksText(
                    prefix: 'By purchasing AI Credits, you agree to our',
                  ),
                  // Dev top-up is also available on mobile in debug builds, so
                  // you're not blocked waiting on real store sandbox purchases
                  // while iterating.
                  if (kDebugMode && RevenueCatService.isSupportedOnThisPlatform) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => _devTopUp(5),
                          child: const Text('+5 dev credits (debug only)'),
                        ),
                        OutlinedButton(
                          onPressed: () => _devTopUp(5, asPurchase: true),
                          child: const Text('Unlock upgrade (dev)'),
                        ),
                      ],
                    ),
                  ],
                  if (kDebugMode) ...[
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => setState(() => _previewMode = !_previewMode),
                      icon: Icon(_previewMode ? Icons.visibility_off : Icons.visibility),
                      label: Text(
                        _previewMode
                            ? 'Exit UI preview'
                            : 'Preview purchase card UI (debug only, fake prices)',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// DEBUG ONLY - renders the same card layout real store packages would
/// use, but with made-up prices (there's no store price to show outside
/// a real iOS/Android build). Toggled from the "Preview purchase card
/// UI" button above. Never shown in a release build (gated by
/// kDebugMode at the call site) and taps don't actually purchase
/// anything - they just show a snackbar saying so, so it's obvious this
/// isn't the real flow.
class _MockPackList extends StatelessWidget {
  final Map<String, CreditPack> creditPacks;
  const _MockPackList({required this.creditPacks});

  // Rp ~150/credit as a rough placeholder ratio, just so bigger packs
  // look proportionally pricier than smaller ones in the preview - not
  // real pricing.
  String _fakePrice(int credits) {
    final rupiah = credits * 150 * 10; // e.g. 5 credits -> Rp7.500
    return 'Rp${rupiah.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }

  @override
  Widget build(BuildContext context) {
    final packs = creditPacks.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    if (packs.isEmpty) {
      return const Text(
        'No rows in credit_packs yet - add some to preview the cards.',
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Preview only - prices below are fake, taps don\'t purchase '
            'anything.',
            style: TextStyle(fontSize: 12, color: AppColors.primaryDark),
          ),
        ),
        ...packs.map((pack) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.auto_awesome, color: AppColors.primary),
                title: Text('${pack.credits} AI Credits'),
                // No real store connection in preview mode, so there's no
                // actual name/description to show here - just a generic,
                // human-readable placeholder instead of the raw product id
                // (which isn't meant to be user-facing).
                subtitle: const Text('One-time AI Credits top-up'),
                trailing: Text(
                  _fakePrice(pack.credits),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Preview only - not a real purchase.')),
                ),
              ),
            )),
      ],
    );
  }
}

class _WebNoticeCard extends StatelessWidget {
  final Future<void> Function(int amount, {bool asPurchase})? onDevTopUp;
  const _WebNoticeCard({this.onDevTopUp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Purchasing isn't available on this platform yet - RevenueCat "
            'IAP only works on a real iOS/Android build. Test the full '
            'purchase flow closer to release.',
            style: TextStyle(fontSize: 13),
          ),
          if (onDevTopUp != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => onDevTopUp!(5),
                  child: const Text('+5 (dev)'),
                ),
                OutlinedButton(
                  onPressed: () => onDevTopUp!(20),
                  child: const Text('+20 (dev)'),
                ),
                OutlinedButton(
                  onPressed: () => onDevTopUp!(5, asPurchase: true),
                  child: const Text('Unlock upgrade (dev)'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}