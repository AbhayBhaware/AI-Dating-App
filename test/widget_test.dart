import 'package:ai_dating_app/data/characters.dart';
import 'package:ai_dating_app/screens/home_screen.dart';
import 'package:ai_dating_app/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defines 6 AI characters with unique IDs', () {
    expect(characters, hasLength(6));
    expect(characters.map((c) => c.id).toSet(), hasLength(6));
  });

  testWidgets('LoginScreen shows AI disclosure and Google sign-in button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('AI Dating'), findsOneWidget);
    expect(
      find.text('Chat with AI characters. They are not real people.'),
      findsOneWidget,
    );
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('HomeScreen shows character carousel', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    expect(find.text('Choose your match'), findsOneWidget);
    expect(find.text('Aanya'), findsOneWidget);
    expect(find.text('Start chatting'), findsWidgets);
  });
}
