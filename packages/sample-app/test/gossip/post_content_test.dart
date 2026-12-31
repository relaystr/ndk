import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:material_ui/material_ui.dart';
import 'package:ndk_demo/gossip/post_content.dart';

void main() {
  test('finds links to images on public hosts', () {
    expect(
      imagesIn(
        'look (https://a.test/x.JPG?w=1) and https://a.test/y.png.\n'
        'https://a.test/y.png https://a.test/page https://a.test/z.mp4 '
        'http://a.test/plain.png https://192.168.1.1/x.png '
        'https://localhost/x.png https://[/x.png',
      ),
      ['https://a.test/x.JPG?w=1', 'https://a.test/y.png'],
    );
  });

  testWidgets('shows all of a long text only when asked to', (tester) async {
    final text = List.filled(20, 'line').join('\n');
    Future<double> heightOf({required bool isWhole}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: PostContent(text, isWhole: isWhole),
          ),
        ),
      );
      return tester.getSize(find.text(text)).height;
    }

    final short = await heightOf(isWhole: false);
    expect(await heightOf(isWhole: true), short * 4);
  });

  testWidgets('keeps images within the post', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        final response = request.response;
        final size = switch (request.uri.path) {
          '/wide.png' => (3000, 100),
          '/tall.png' => (100, 3000),
          _ => null,
        };
        if (size case (final width, final height)) {
          response.add(
            image.encodePng(image.Image(width: width, height: height)),
          );
        } else {
          response.statusCode = HttpStatus.notFound;
        }
        unawaited(response.close());
      });
      debugNetworkImageHttpClientProvider = () =>
          HttpOverrides.runWithHttpOverrides(HttpClient.new, _RealHttp())
            ..connectionFactory = (_, _, _) =>
                Socket.startConnect(server.address, server.port);

      Future<void> show(String text) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: PostContent(text)),
            ),
          ),
        );
      }

      Finder loaded() => find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.image != null,
      );

      Future<void> until(Finder finder, int count) async {
        for (var i = 0; i < 100 && finder.evaluate().length < count; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
        expect(finder, findsNWidgets(count));
      }

      for (final name in ['wide', 'tall']) {
        await show('hello\n\nhttps://a.test/$name.png\n\nbye');
        final before = tester.getSize(find.byType(PostContent));
        await until(loaded(), 1);
        expect(find.text('hello\n\nbye'), findsOneWidget);
        expect(tester.getSize(find.byType(PostContent)), before);
        final shown = tester.getSize(loaded());
        expect(shown.width, lessThanOrEqualTo(320));
        expect(shown.height, lessThanOrEqualTo(PostContent.imageHeight));
        final pixels = tester.widget<RawImage>(loaded()).image!;
        expect(pixels.width, lessThanOrEqualTo(1200));
        expect(pixels.height, lessThanOrEqualTo(1200));
      }

      await show(
        'https://a.test/wide.png https://a.test/tall.png '
        'https://a.test/gone.png https://a.test/1.png https://a.test/2.png',
      );
      await until(loaded(), 2);
      await until(find.byIcon(Icons.broken_image_outlined), 2);
      expect(find.text('https://a.test/2.png'), findsOneWidget);
      expect(tester.takeException(), isNull);

      debugNetworkImageHttpClientProvider = null;
      await server.close(force: true);
    });
  });
}

class _RealHttp extends HttpOverrides {}
