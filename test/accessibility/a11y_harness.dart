import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

const Size referenceScreen = Size(360, 640);

void loadTestEnv() {
  dotenv.loadFromString(envString: '''
VERSION=1.0.0
RECIPIENTS_CALL_EMERGENCY=+56900000000
CONTACT_PHONE=+56(2)32362906
CONTACT_WHATSAPP=+56999800342
LIST_RECIPIENTS_SMS_EMERGENCY=+56900000000
URL_CHECK_PHONE=https://example.invalid/check
''');
}

void configureScreen(
  WidgetTester tester, {
  double scale = 1.0,
  Size size = referenceScreen,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> expectAccessibleGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

List<SemanticsData> semanticsInReadingOrder(WidgetTester tester) {
  final result = <SemanticsData>[];
  void visit(SemanticsNode node) {
    result.add(node.getSemanticsData());
    if (node.mergeAllDescendantsIntoThisNode) return;
    for (final child in node.debugListChildrenInOrder(
        DebugSemanticsDumpOrder.traversalOrder)) {
      visit(child);
    }
  }

  void visitOwner(PipelineOwner owner) {
    final rootNode = owner.semanticsOwner?.rootSemanticsNode;
    if (rootNode != null) visit(rootNode);
    owner.visitChildren(visitOwner);
  }

  visitOwner(tester.binding.rootPipelineOwner);
  return result;
}

List<String> readingOrder(WidgetTester tester) {
  final labels = <String>[];
  for (final data in semanticsInReadingOrder(tester)) {
    if (data.label.isNotEmpty) labels.add(data.label);
    if (data.tooltip.isNotEmpty) labels.add(data.tooltip);
  }
  return labels;
}

int indexOfLabel(List<String> order, Pattern pattern) =>
    order.indexWhere((label) => label.contains(pattern));

Future<void> expectScreenAccessible(
  WidgetTester tester,
  Widget Function() build, {
  Future<void> Function(WidgetTester tester)? prepare,
  List<double> scales = const [1.0, 2.0],
}) async {
  final handle = tester.ensureSemantics();
  for (final scale in scales) {
    configureScreen(tester, scale: scale);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(build());
    await tester.pump();
    if (prepare != null) await prepare(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'overflow a escala $scale');
    if (scale == 1.0) await expectAccessibleGuidelines(tester);
  }
  handle.dispose();
}
