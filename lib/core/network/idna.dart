/// Преобразование интернационализированных доменных имён (IDN, например `.рф`)
/// в ASCII-представление Punycode (RFC 3492 / RFC 5890).
///
/// Стандартный `Uri` и `HttpClient` в Dart не выполняют Punycode-кодирование
/// кириллических доменов, из-за чего DNS-серверы мобильных операторов и
/// публичные резолверы отклоняют сырой UTF-8 запрос (`Failed host lookup`),
/// а TLS SNI и заголовок `Host` формируются некорректно.
library;

const int _base = 36;
const int _tmin = 1;
const int _tmax = 26;
const int _skew = 38;
const int _damp = 700;
const int _initialBias = 72;
const int _initialN = 0x80;

int _adapt(int delta, int numPoints, bool firstTime) {
  var d = firstTime ? (delta ~/ _damp) : (delta >> 1);
  d += d ~/ numPoints;
  var k = 0;
  while (d > ((_base - _tmin) * _tmax) ~/ 2) {
    d ~/= _base - _tmin;
    k += _base;
  }
  return k + (((_base - _tmin + 1) * d) ~/ (d + _skew));
}

int _encodeDigit(int d) => d + 22 + (d < 26 ? 75 : 0);

String _punycodeEncode(String label) {
  final cps = label.runes.toList();
  final output = <int>[];
  for (final c in cps) {
    if (c < 0x80) output.add(c);
  }

  final b = output.length;
  var h = b;
  if (b > 0) {
    output.add(0x2D); // '-'
  }

  var n = _initialN;
  var delta = 0;
  var bias = _initialBias;

  while (h < cps.length) {
    var m = 0x10FFFF + 1;
    for (final c in cps) {
      if (c >= n && c < m) m = c;
    }

    delta += (m - n) * (h + 1);
    n = m;

    for (final c in cps) {
      if (c < n) {
        delta++;
      } else if (c == n) {
        var q = delta;
        var k = _base;
        while (true) {
          final t = k <= bias
              ? _tmin
              : (k >= bias + _tmax ? _tmax : k - bias);
          if (q < t) break;
          output.add(_encodeDigit(t + ((q - t) % (_base - t))));
          q = (q - t) ~/ (_base - t);
          k += _base;
        }
        output.add(_encodeDigit(q));
        bias = _adapt(delta, h + 1, h == b);
        delta = 0;
        h++;
      }
    }
    delta++;
    n++;
  }

  return String.fromCharCodes(output);
}

/// Конвертирует доменное имя (включая percent-encoded из `Uri.host`) в ASCII Punycode.
String domainToAscii(String rawHost) {
  if (rawHost.isEmpty || rawHost.contains(':')) return rawHost;

  var host = rawHost;
  if (host.contains('%')) {
    try {
      host = Uri.decodeComponent(host);
    } catch (_) {
      // Оставляем исходную строку, если последовательность некорректна.
    }
  }

  host = host
      .trim()
      .toLowerCase()
      .replaceAll('\u3002', '.')
      .replaceAll('\uFF0E', '.')
      .replaceAll('\uFF61', '.');

  final labels = host.split('.');
  var changed = host != rawHost;
  final encoded = <String>[];

  for (final label in labels) {
    if (label.isEmpty || label.startsWith('xn--')) {
      encoded.add(label);
      continue;
    }
    final isAscii = label.codeUnits.every((c) => c < 0x80);
    if (isAscii) {
      encoded.add(label);
    } else {
      changed = true;
      encoded.add('xn--${_punycodeEncode(label)}');
    }
  }

  return changed ? encoded.join('.') : host;
}

/// Возвращает `Uri`, в котором кириллический хост заменён на Punycode.
Uri normalizeUri(Uri uri) {
  if (!uri.hasAuthority || uri.host.isEmpty) return uri;
  final asciiHost = domainToAscii(uri.host);
  if (asciiHost == uri.host) return uri;
  return uri.replace(host: asciiHost);
}

/// Нормализует строковый URL (заменяет IDN-домен на Punycode).
String normalizeUrlString(String url) {
  final parsed = Uri.tryParse(url);
  if (parsed == null) return url;
  return normalizeUri(parsed).toString();
}
