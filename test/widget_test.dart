// 基础冒烟测试：确认核心枚举映射正确。
import 'package:flutter_test/flutter_test.dart';
import 'package:tavern_app/shared/enums/app_enums.dart';

void main() {
  test('UserRole.isModeratorOrAbove 判断正确', () {
    expect(UserRole.classmate.isModeratorOrAbove, isFalse);
    expect(UserRole.moderator.isModeratorOrAbove, isTrue);
    expect(UserRole.superAdmin.isModeratorOrAbove, isTrue);
  });

  test('枚举 fromValue 兜底', () {
    expect(ReviewStatus.fromValue('approved'), ReviewStatus.approved);
    expect(ReviewStatus.fromValue('unknown_value'), ReviewStatus.pending);
    expect(DisplayMode.fromValue('nickname'), DisplayMode.nickname);
    expect(DisplayMode.fromValue(null), DisplayMode.realName);
  });
}
