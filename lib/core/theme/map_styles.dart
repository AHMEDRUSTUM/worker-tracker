class MapStyles {
  // أسلوب فاتح بسيط يقلل ازدحام POIs
  static const light = '''
  [
    {"featureType":"poi","stylers":[{"visibility":"off"}]},
    {"featureType":"transit","stylers":[{"visibility":"off"}]}
  ]
  ''';

  // أسلوب داكن مريح للعين
  static const dark = '''
  [
    {"elementType":"geometry","stylers":[{"color":"#1f1f1f"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#e0e0e0"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#1f1f1f"}]},
    {"featureType":"poi","stylers":[{"visibility":"off"}]},
    {"featureType":"transit","stylers":[{"visibility":"off"}]},
    {"featureType":"road","elementType":"geometry","stylers":[{"color":"#2b2b2b"}]},
    {"featureType":"water","stylers":[{"color":"#0f172a"}]}
  ]
  ''';
}
