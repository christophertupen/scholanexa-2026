import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/core/theme/app_colors.dart';
import 'package:projek/core/theme/app_theme.dart';
import 'package:projek/core/widgets/app_error_dialog.dart';

void main() {
  testWidgets('popup galat memakai palet warna aplikasi dan pesan tunggal',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showAppErrorDialog(
                  context,
                  title: 'Gagal Masuk',
                  message: 'Email atau password salah.',
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorDialog), findsOneWidget);
    expect(find.text('Gagal Masuk'), findsOneWidget);
    expect(find.text('Email atau password salah.'), findsOneWidget);

    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, AppColors.surface);

    final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline_rounded));
    expect(icon.color, AppColors.red);

    final iconContainer = tester.widget<Container>(
      find
          .ancestor(
            of: find.byIcon(Icons.error_outline_rounded),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = iconContainer.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.redSoft);

    final message = tester.widget<Text>(
      find.byKey(const Key('error-dialog-message')),
    );
    expect(message.textAlign, TextAlign.center);
    expect(message.style?.color, AppColors.textSecondary);

    await tester.tap(find.byKey(const Key('error-dialog-dismiss')));
    await tester.pumpAndSettle();
    expect(find.byType(AppErrorDialog), findsNothing);
  });

  testWidgets('popup galat menjalankan aksi sekunder setelah ditutup',
      (tester) async {
    var aksiDipanggil = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showAppErrorDialog(
                  context,
                  title: 'Gagal Masuk',
                  message: 'Akun belum terverifikasi.',
                  actionLabel: 'Verifikasi email',
                  onAction: () => aksiDipanggil = true,
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('error-dialog-action')));
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorDialog), findsNothing);
    expect(aksiDipanggil, isTrue);
  });
}
