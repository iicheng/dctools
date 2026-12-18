import 'package:flutter_test/flutter_test.dart';

import 'package:local_toolbox/main.dart';

void main() {
  testWidgets('首页显示工具箱标题', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalToolboxApp());
    expect(find.text('本地工具箱'), findsWidgets);
  });
}
