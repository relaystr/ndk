import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

void main() {
  Future<void> wait(int milliseconds) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  late int expired;
  late PausableDeadline deadline;

  setUp(() {
    expired = 0;
    deadline = PausableDeadline(
      const Duration(milliseconds: 60),
      () => expired++,
    );
  });

  tearDown(() => deadline.cancel());

  test('expires once', () async {
    deadline
      ..start()
      ..start();
    await wait(200);
    expect(expired, 1);
  });

  test('a cancelled deadline never expires', () async {
    deadline
      ..start()
      ..cancel()
      ..pauseTimeout()
      ..resumeTimeout();
    await wait(150);
    expect(expired, 0);
  });

  test('stands still until every pause has resumed', () async {
    deadline
      ..start()
      ..pauseTimeout()
      ..pauseTimeout()
      ..resumeTimeout();
    await wait(150);
    expect(expired, 0);

    deadline.resumeTimeout();
    await wait(200);
    expect(expired, 1);
  });

  test('a pause before the start holds it back', () async {
    deadline
      ..pauseTimeout()
      ..start();
    await wait(150);
    expect(expired, 0);
    deadline.resumeTimeout();
    await wait(200);
    expect(expired, 1);
  });

  test('a resume without a pause changes nothing', () async {
    deadline.resumeTimeout();
    await wait(150);
    expect(expired, 0);
  });
}
