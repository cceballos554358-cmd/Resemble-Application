import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/views/shared/widgets/smooth_tab_view.dart';

void main() {
  testWidgets('a distant tab tap opens its destination without stepping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: _NavigationHarness()));
    await tester.tap(find.text('Open destination 4'));
    await tester.pumpAndSettle();

    expect(find.text('Destination 4'), findsOneWidget);
    expect(find.text('Selected destination: 4'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('page-4'))).width, 800);
  });

  testWidgets('pages fill a narrow viewport without layout overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: _NavigationHarness()));
    await tester.tap(find.text('Open destination 4'));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byKey(const Key('page-4'))).width, 320);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab changes preserve the state of inactive pages', (
    tester,
  ) async {
    var changedIndex = 0;

    Widget buildApp(int index) {
      return MaterialApp(
        home: Scaffold(
          body: SmoothTabView(
            index: index,
            onPageChanged: (value) => changedIndex = value,
            children: const [
              _CounterTab(label: 'Home'),
              _CounterTab(label: 'Explore'),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(buildApp(0));
    await tester.tap(find.text('Increment Home'));
    await tester.pump();

    await tester.pumpWidget(buildApp(1));
    await tester.pumpAndSettle();
    expect(find.text('Explore: 0'), findsOneWidget);
    expect(changedIndex, 1);

    await tester.pumpWidget(buildApp(0));
    await tester.pumpAndSettle();
    expect(find.text('Home: 1'), findsOneWidget);
  });
}

class _NavigationHarness extends StatefulWidget {
  const _NavigationHarness();

  @override
  State<_NavigationHarness> createState() => _NavigationHarnessState();
}

class _NavigationHarnessState extends State<_NavigationHarness> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Selected destination: $_index'),
          Expanded(
            child: SmoothTabView(
              index: _index,
              onPageChanged: (index) {
                if (index != _index) setState(() => _index = index);
              },
              children: [
                for (var index = 0; index < 5; index++)
                  SizedBox.expand(
                    key: Key('page-$index'),
                    child: Center(child: Text('Destination $index')),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _index = 4),
            child: const Text('Open destination 4'),
          ),
        ],
      ),
    );
  }
}

class _CounterTab extends StatefulWidget {
  const _CounterTab({required this.label});

  final String label;

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${widget.label}: $_count'),
          ElevatedButton(
            onPressed: () => setState(() => _count++),
            child: Text('Increment ${widget.label}'),
          ),
        ],
      ),
    );
  }
}
