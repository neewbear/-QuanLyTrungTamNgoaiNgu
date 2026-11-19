import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:saola_quan_ly_trung_tam_client/screens/login_screen.dart';

void main() {
  testWidgets('Man hinh dang nhap hien thi day du truong nhap', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('TRUNG TÂM NGOẠI NGỮ'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Tên đăng nhập'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
  });

  testWidgets('Form bao loi khi bo trong ten dang nhap', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();

    expect(find.text('Nhập tên đăng nhập'), findsOneWidget);
  });
}
