import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

/// Abstraction over platform share invocation (uses Android FileProvider `content://`
/// via `share_plus` in production, and is mockable in unit tests).
abstract interface class PdfShareAdapter {
  Future<ShareResultStatus> shareFile({
    required String filePath,
    required String fileName,
    required String subject,
    required String text,
  });
}

final class SharePlusPdfAdapter implements PdfShareAdapter {
  const SharePlusPdfAdapter();

  @override
  Future<ShareResultStatus> shareFile({
    required String filePath,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(filePath, mimeType: 'application/pdf', name: fileName),
        ],
        subject: subject,
        text: text,
      ),
    );
    return result.status;
  }
}

/// Writes generated PDF bytes to an application-private temporary file and
/// invokes the native share sheet without exposing raw `file://` URIs.
class StatementShareService {
  StatementShareService({
    PdfShareAdapter? adapter,
    Future<Directory> Function()? tempDirProvider,
  })  : _adapter = adapter ?? const SharePlusPdfAdapter(),
        _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  final PdfShareAdapter _adapter;
  final Future<Directory> Function() _tempDirProvider;
  bool _isSharing = false;

  bool get isSharing => _isSharing;

  Future<Result<void>> sharePdf({
    required Uint8List pdfBytes,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    if (_isSharing) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A share action is already in progress.',
          developerMessage: 'Duplicate sharePdf invocation blocked',
        ),
      );
    }

    if (pdfBytes.isEmpty) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Generated PDF is empty.',
          developerMessage: 'pdfBytes.isEmpty',
        ),
      );
    }

    _isSharing = true;
    try {
      final baseDir = await _tempDirProvider();
      final pdfDir = Directory(p.join(baseDir.path, 'flatmaates_pdfs'));
      if (!await pdfDir.exists()) {
        await pdfDir.create(recursive: true);
      } else {
        // Clean up stale cached PDFs older than 24 hours without deleting active share targets.
        final cutoff = DateTime.now().subtract(const Duration(hours: 24));
        await for (final entity in pdfDir.list()) {
          if (entity is File) {
            try {
              final stat = await entity.stat();
              if (stat.modified.isBefore(cutoff)) {
                await entity.delete();
              }
            } catch (_) {}
          }
        }
      }

      final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final tempFile = File(p.join(pdfDir.path, sanitized));
      await tempFile.writeAsBytes(pdfBytes, flush: true);

      if (!await tempFile.exists() || await tempFile.length() == 0) {
        return const Failure<void>(
          UnknownError(
            userMessage: 'Failed to create PDF file on device.',
            developerMessage: 'PDF tempFile missing or empty after write',
          ),
        );
      }

      final status = await _adapter.shareFile(
        filePath: tempFile.path,
        fileName: sanitized,
        subject: subject,
        text: text,
      );

      if (status == ShareResultStatus.unavailable) {
        return const Failure<void>(
          UnknownError(
            userMessage: 'No compatible app found to share this PDF.',
            developerMessage: 'ShareResultStatus.unavailable',
          ),
        );
      }

      return const Success<void>(null);
    } on MissingPluginException catch (e) {
      return Failure<void>(
        UnknownError(
          userMessage: 'Sharing is not available on this platform.',
          developerMessage: e.toString(),
        ),
      );
    } on PlatformException catch (e) {
      return Failure<void>(
        UnknownError(
          userMessage: 'Unable to open share sheet.',
          developerMessage: e.message ?? e.code,
        ),
      );
    } catch (e) {
      return Failure<void>(
        UnknownError(
          userMessage: 'Failed to prepare statement PDF for sharing.',
          developerMessage: e.toString(),
        ),
      );
    } finally {
      _isSharing = false;
    }
  }
}
