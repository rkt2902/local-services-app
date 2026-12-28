import 'package:flutter_test/flutter_test.dart';
import 'package:servicesapp/core/utils/error_utils.dart';
import 'package:servicesapp/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('classifyAuthFlowError (código do email)', () {
    test('código errado, expirado ou já usado', () {
      final r = classifyAuthFlowError(const AuthApiException(
        'Token has expired or is invalid',
        statusCode: '403',
        code: 'otp_expired',
      ));
      expect(r.code, PasswordResetErrorCode.invalidCode);
    });

    test('sem código estruturado, reconhece pelo texto', () {
      final r = classifyAuthFlowError(
          const AuthException('Token has expired or is invalid'));
      expect(r.code, PasswordResetErrorCode.invalidCode);
    });

    test('limite de pedidos só com o estado 429', () {
      final r = classifyAuthFlowError(
          const AuthApiException('Too many', statusCode: '429'));
      expect(r.message, contains('Demasiadas tentativas'));
    });

    test('erro 5xx do servidor não é "Ocorreu um erro"', () {
      final r = classifyAuthFlowError(AuthRetryableFetchException(
        message: '{"msg":"upstream"}',
        statusCode: '502',
      ));
      expect(r.code, PasswordResetErrorCode.unexpected);
      expect(r.message, contains('não respondeu'));
    });

    test('falha a enviar o email', () {
      final r = classifyAuthFlowError(AuthRetryableFetchException(
        message: 'Error sending recovery email',
        statusCode: '500',
      ));
      expect(r.message, contains('enviar o email'));
    });

    test('sessão de recuperação terminada', () {
      final r = classifyAuthFlowError(const AuthApiException(
        'Session from session_id claim in JWT does not exist',
        statusCode: '403',
        code: 'session_not_found',
      ));
      expect(r.message, contains('Peça um novo código'));
    });

    test('conta bloqueada', () {
      final r = classifyAuthFlowError(const AuthApiException(
        'User is banned',
        statusCode: '403',
        code: 'user_banned',
      ));
      expect(r.message, contains('bloqueada'));
    });

    test('sem rede', () {
      final r = classifyAuthFlowError(AuthRetryableFetchException(
          message: 'ClientException: Failed host lookup'));
      expect(r.code, PasswordResetErrorCode.network);
    });

    test('o resto continua genérico', () {
      final r = classifyAuthFlowError(const AuthApiException(
        'Something new',
        statusCode: '400',
        code: 'something_new',
      ));
      expect(r.code, PasswordResetErrorCode.unexpected);
      expect(r.message, 'Ocorreu um erro. Tente novamente.');
    });
  });

  test('friendlyError: falha a enviar o email de confirmação', () {
    expect(
      friendlyError(AuthRetryableFetchException(
        message: 'Error sending confirmation email',
        statusCode: '500',
      )),
      contains('enviar o email'),
    );
  });
}
