import 'package:arta/app/theme.dart';
import 'package:arta/core/api/api_exception.dart';
import 'package:arta/core/format.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

Color _glass(Color below) =>
    Color.alphaBlend(Colors.white.withValues(alpha: glassFill), below);

Color _lit(Color surface) =>
    Color.alphaBlend(artaColors.primary.withValues(alpha: 0.16), surface);

DioException _error(DioExceptionType type, {int? status, Object? data}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('formats rupiah and dates the Indonesian way', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(1250000), 'Rp1.250.000');
    expect(formatRupiah(-15000), '-Rp15.000');
    expect(formatDate(DateTime(2026, 12, 23)), '23 Des 2026');
    expect(formatDate(DateTime(2027, 8, 1)), '1 Agu 2027');
  });

  test('reads the API error format, including fields', () {
    final error = ApiException.from(
      _error(
        DioExceptionType.badResponse,
        status: 422,
        data: {
          'error': {
            'code': 'validation_failed',
            'message': 'Periksa isian.',
            'fields': {'amount': 'Harus lebih dari nol.'},
          },
        },
      ),
    );
    expect(error.code, 'validation_failed');
    expect(error.message, 'Periksa isian.');
    expect(error.fields, {'amount': 'Harus lebih dari nol.'});
  });

  test('explains failures that carry no API error', () {
    for (final (error, code) in [
      (_error(DioExceptionType.connectionError), 'network'),
      (_error(DioExceptionType.receiveTimeout), 'timeout'),
      (
        _error(DioExceptionType.badResponse, status: 502, data: '<html>'),
        'server',
      ),
      (_error(DioExceptionType.badResponse, status: 418), 'unknown'),
    ]) {
      expect(ApiException.from(error).code, code);
    }
  });

  test('every text colour pair has a contrast of at least 4.5:1', () {
    const c = artaColors;
    for (final (name, foreground, background) in [
      ('primary', c.onPrimary, c.primary),
      ('primaryContainer', c.onPrimaryContainer, c.primaryContainer),
      ('secondary', c.onSecondary, c.secondary),
      ('secondaryContainer', c.onSecondaryContainer, c.secondaryContainer),
      ('error', c.onError, c.error),
      ('errorContainer', c.onErrorContainer, c.errorContainer),
      ('surface', c.onSurface, c.surface),
      ('variant on surface', c.onSurfaceVariant, c.surface),
      ('variant on highest', c.onSurfaceVariant, c.surfaceContainerHighest),
      ('primary on surface', c.primary, c.surface),
      ('secondary on surface', c.secondary, c.surface),
      ('error on surface', c.error, c.surface),
      ('tertiary', c.onTertiary, c.tertiary),
      ('tertiaryContainer', c.onTertiaryContainer, c.tertiaryContainer),
      // Glass: the white film over the surface and over the brightest glow.
      ('variant on glass', c.onSurfaceVariant, _glass(c.surface)),
      ('variant on lit glass', c.onSurfaceVariant, _glass(_lit(c.surface))),
      ('error on lit glass', c.error, _glass(_lit(c.surface))),
      // Sheet over the dimmed white button behind it, the worst case.
      (
        'variant on sheet',
        c.onSurfaceVariant,
        Color.alphaBlend(
          c.surfaceContainer.withValues(alpha: 0.72),
          Color.alphaBlend(Colors.black.withValues(alpha: 0.6), c.onSurface),
        ),
      ),
    ]) {
      expect(
        _contrast(foreground, background),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
    }
  });
}
