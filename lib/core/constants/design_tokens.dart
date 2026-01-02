import 'package:flutter/material.dart';

/// مقاسات/زوايا/مدد/ظلال معيارية عبر التطبيق
class Gaps {
  static const xxs = 4.0;
  static const xs  = 8.0;
  static const sm  = 12.0;
  static const md  = 16.0;
  static const lg  = 20.0;
  static const xl  = 24.0;
  static const xxl = 32.0;
}

class Radii {
  static const sm  = 10.0;
  static const md  = 16.0;
  static const lg  = 20.0;
  static const pill = 999.0;
}

class Times {
  static const fast  = Duration(milliseconds: 150);
  static const normal= Duration(milliseconds: 250);
  static const slow  = Duration(milliseconds: 400);
}

class Elev {
  static const card  = 1.0;
  static const raised= 2.0;
}

class AppShadows {
  static const subtle = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];
}
