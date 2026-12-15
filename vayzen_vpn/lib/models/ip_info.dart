class IpInfo {
  final String ip;
  final String country;
  final String countryCode;
  final String city;
  final String isp;

  const IpInfo({
    required this.ip,
    required this.country,
    required this.countryCode,
    required this.city,
    required this.isp,
  });

  factory IpInfo.unknown() => const IpInfo(
        ip: 'Checking...',
        country: 'Detecting location',
        countryCode: '',
        city: '',
        isp: '',
      );

  String get flagEmoji {
    final code = countryCode.trim().toUpperCase();
    if (code.length != 2) return '🌐';
    final first = code.codeUnitAt(0);
    final second = code.codeUnitAt(1);
    if (first < 65 || first > 90 || second < 65 || second > 90) {
      return '🌐';
    }
    return String.fromCharCodes([
      0x1F1E6 + (first - 65),
      0x1F1E6 + (second - 65),
    ]);
  }

  String get locationLabel {
    if (city.isNotEmpty && country.isNotEmpty) {
      return '$city, $country';
    }
    return country.isNotEmpty ? country : 'Unknown Location';
  }
}
