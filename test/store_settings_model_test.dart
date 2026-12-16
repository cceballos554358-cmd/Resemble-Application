import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/models/store_settings_model.dart';

void main() {
  test('starter settings use non-payable placeholders and starter zones', () {
    const settings = StoreSettingsModel();

    expect(settings.isGcashConfigured, isFalse);
    expect(settings.isMaribankConfigured, isFalse);
    expect(settings.matchZone('Davao City', 'Davao del Sur')?.fee, 100);
    expect(settings.matchZone('Panabo City', 'Davao del Norte')?.fee, 200);
    expect(settings.matchZone('Tagum City', 'Davao del Norte'), isNull);
    expect(settings.matchZone('Cebu City', 'Cebu'), isNull);
  });

  test('zone lookup ignores case, accents, and repeated whitespace', () {
    const settings = StoreSettingsModel();

    expect(
      settings.matchZone('  DÁvao   City ', ' DAVAO   DEL SUR ')?.city,
      'Davao City',
    );
  });

  test('province disambiguates duplicate city names', () {
    final settings = const StoreSettingsModel().copyWith(
      deliveryZones: const [
        DeliveryZone(
          id: 'north',
          city: 'San Jose',
          province: 'Davao del Norte',
          fee: 100,
        ),
        DeliveryZone(
          id: 'south',
          city: 'San Jose',
          province: 'Davao del Sur',
          fee: 200,
        ),
      ],
    );

    expect(settings.matchZone('San Jose', 'Davao del Sur')?.fee, 200);
    expect(settings.matchZone('San Jose', ''), isNull);
  });

  test('an explicitly empty delivery zone list stays empty after reading', () {
    final settings = StoreSettingsModel.fromMap({
      'deliveryZones': <Map<String, dynamic>>[],
    }, 'business-1');

    expect(settings.deliveryZones, isEmpty);
    expect(settings.matchZone('Davao City', 'Davao del Sur'), isNull);
  });
}
