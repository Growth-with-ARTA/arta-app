/// The three prices of Beranda that have a history. [slug] is their address in
/// the app, and the name of the value is that of the API.
enum PriceAsset {
  usd('dolar', 'Dolar AS', '1 dolar AS'),
  gold('emas', 'Emas', '1 gram emas'),
  btc('bitcoin', 'Bitcoin', '1 bitcoin');

  const PriceAsset(this.slug, this.title, this.unit);

  final String slug;
  final String title;

  /// What the price is of.
  final String unit;

  static PriceAsset? of(String? slug) =>
      values.where((asset) => asset.slug == slug).firstOrNull;
}

/// How far back the chart goes; [code] is what the API calls it.
enum PriceRange {
  day('1d', 'Hari', '24 jam'),
  week('1w', 'Minggu', '7 hari'),
  month('1m', 'Bulan', '31 hari'),
  year('1y', '1 tahun', '1 tahun'),
  fiveYears('5y', '5 tahun', '5 tahun');

  const PriceRange(this.code, this.label, this.span);

  final String code;
  final String label;
  final String span;
}

typedef PricePoint = ({DateTime at, int price});

/// How a price moved, as the server worked it out.
class PriceHistory {
  PriceHistory.fromJson(Map<String, dynamic> json)
    : range = PriceRange.values.firstWhere((r) => r.code == json['range']),
      points = [
        for (final point in json['points'] as List)
          (
            at: DateTime.parse(point['at'] as String).toLocal(),
            price: point['price'] as int,
          ),
      ],
      change = json['change'] as int,
      changePercent = json['change_percent'] as num,
      low = json['low'] as int,
      high = json['high'] as int;

  final PriceRange range;

  /// At least two, the oldest first.
  final List<PricePoint> points;

  /// Of the newest price against the oldest.
  final int change;
  final num changePercent;
  final int low;
  final int high;
}
