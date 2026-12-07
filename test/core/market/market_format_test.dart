import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/core/market/market.dart';
import 'package:sidequest/core/market/market_format.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/presentation/activity_format.dart';

/// A US-style market for checking the helpers in another unit. The launch
/// market is the UK; see [launchMarket].
const usMarket = Market(
  city: 'Testville',
  currency: 'USD',
  distanceUnit: DistanceUnit.miles,
  minDistance: 1,
  maxDistance: 10,
  distanceDivisions: 9,
  maxPrice: 100,
  priceDivisions: 10,
  pricePresets: [PricePreset('\$', 25)],
);

Activity _priced(ActivityPrice price, {double km = 1}) => Activity(
  id: 'p',
  title: 'Priced',
  category: 'Craft',
  neighbourhood: 'Soho',
  latitude: 51.5,
  longitude: -0.1,
  distanceKm: km,
  rating: 4.5,
  hostName: 'Host',
  hostUrl: 'https://example.com',
  description: 'A test activity.',
  price: price,
);

void main() {
  group('money', () {
    test('GBP, whole and non-whole amounts', () {
      expect(formatMoney(42, currency: 'GBP'), '£42');
      expect(formatMoney(12.5, currency: 'GBP'), '£12.50');
      expect(formatMoney(0.5, currency: 'GBP'), '£0.50');
    });

    test('USD uses a dollar sign', () {
      expect(formatMoney(42, currency: 'USD'), r'$42');
      expect(formatMoney(19.99, currency: 'USD'), r'$19.99');
    });

    test('EUR uses a euro sign', () {
      expect(formatMoney(30, currency: 'EUR'), '€30');
    });

    test('a currency with no symbol shows its code', () {
      expect(formatMoney(12, currency: 'CHF'), 'CHF 12');
    });

    test('defaults to the launch market currency', () {
      expect(formatMoney(25), '£25');
    });

    test('budget caps read as "Under" and free only for zero', () {
      expect(budgetLabel(0), 'Free only');
      expect(budgetLabel(25), 'Under £25');
      expect(budgetLabel(60, currency: 'USD'), r'Under $60');
    });
  });

  group('distance', () {
    test('kilometres for the launch market, one decimal at most', () {
      expect(formatDistance(1.94), '1.9 km');
      expect(formatDistance(4), '4 km');
      expect(formatDistanceValue(25), '25 km');
    });

    test('miles for a market that uses them', () {
      expect(formatDistance(1.609344 * 1.5, market: usMarket), '1.5 mi');
      expect(formatDistance(8.04672, market: usMarket), '5 mi');
      expect(formatDistanceValue(3, market: usMarket), '3 mi');
    });

    test('screen readers hear the same unit as the text', () {
      expect(spokenDistanceValue(25), '25 kilometres');
      expect(spokenDistanceValue(3, market: usMarket), '3 miles');
    });

    test('the launch market converts filter values to kilometres', () {
      expect(launchMarket.toKilometres(25), 25);
      expect(launchMarket.fromKilometres(5), 5);
      expect(usMarket.fromKilometres(1.609344), closeTo(1, 1e-9));
    });
  });

  group('activity prices', () {
    test('GBP and kilometres: the launch market', () {
      final a = _priced(const ActivityPrice(from: 42), km: 1.94);
      expect(formatPrice(a), '£42');
      expect(formatPriceLine(a), '£42 / person');
    });

    test('USD price line', () {
      final a = _priced(const ActivityPrice(from: 42, currency: 'USD'));
      expect(formatPriceLine(a), r'$42 / person');
    });

    test('EUR price range', () {
      final a = _priced(const ActivityPrice(from: 20, to: 60, currency: 'EUR'));
      expect(formatPrice(a), '€20-€60');
      expect(formatPriceLine(a), '€20-€60 / person');
    });

    test('non-whole prices keep their pence', () {
      final a = _priced(const ActivityPrice(from: 12.5));
      expect(formatPrice(a), '£12.50');
      expect(formatPriceLine(a), '£12.50 / person');
    });

    test('free shows "Free" with no "/ person"', () {
      final a = _priced(const ActivityPrice.free());
      expect(formatPrice(a), 'Free');
      expect(formatPriceLine(a), 'Free');
    });

    test('an unknown price shows nothing', () {
      final a = _priced(const ActivityPrice.unknown());
      expect(formatPrice(a), isNull);
      expect(formatPriceLine(a), isNull);
    });
  });

  group('budget and distance filters in market units', () {
    test('a price in another currency is not ruled out', () {
      const usd = ActivityPrice(from: 500, currency: 'USD');
      expect(usd.withinBudget(50, 'GBP'), isTrue);
      expect(usd.withinBudget(50, 'USD'), isFalse);
    });

    test('free and unknown fit any budget in any currency', () {
      expect(const ActivityPrice.free().withinBudget(0, 'EUR'), isTrue);
      expect(const ActivityPrice.unknown().withinBudget(0, 'EUR'), isTrue);
    });

    test('a distance limit is read in kilometres for the launch market', () {
      final near = _priced(const ActivityPrice(from: 10), km: 1.9);
      final far = _priced(const ActivityPrice(from: 10), km: 2.5);
      const limit = FilterState(maxDistance: 2);
      expect(limit.matches(near), isTrue);
      expect(limit.matches(far), isFalse);
      expect(limit.toQuery().radiusKm, 2);
    });

    test('price limit in the filter currency', () {
      final gbp = _priced(const ActivityPrice(from: 30));
      const under = FilterState(maxPrice: 25);
      expect(under.matches(gbp), isFalse);
      expect(under.toQuery().currency, 'GBP');
    });
  });
}
