import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gpt_image_studio/app.dart';
import 'package:gpt_image_studio/screens/edit_screen.dart';
import 'package:gpt_image_studio/screens/gallery_screen.dart';
import 'package:gpt_image_studio/screens/generate_screen.dart';
import 'package:gpt_image_studio/screens/settings_screen.dart';
import 'package:gpt_image_studio/state/app_state.dart';

void main() {
  testWidgets('四个页面可构建，底部导航可切换', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppState state = await AppState.create();

    await tester.binding.setSurfaceSize(const Size(1080, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(GptImageApp(state: state));
    await tester.pumpAndSettle();

    // 导航外壳与默认页（IndexedStack 会把非选中页标记为 offstage）。
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(GenerateScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('生成图像'),
      ),
      findsOneWidget,
    );
    expect(find.text('提示词'), findsOneWidget);
    expect(state.activeTab, 0);

    Future<void> tapTab(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    // 切换标签后，对应页面才会被完整构建（含 ListView 的滚动内容）。
    await tapTab('编辑');
    expect(state.activeTab, 1);
    expect(find.byType(EditScreen), findsOneWidget);

    await tapTab('画廊');
    expect(state.activeTab, 2);
    expect(find.byType(GalleryScreen), findsOneWidget);
    expect(find.text('还没有生成记录'), findsOneWidget);

    await tapTab('设置');
    expect(state.activeTab, 3);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('连接与鉴权'), findsOneWidget);

    await tapTab('生成');
    expect(state.activeTab, 0);
    expect(find.byType(GenerateScreen), findsOneWidget);
  });
}
